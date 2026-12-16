# This file is a part of Julia. License is MIT: https://julialang.org/license

Sys.KERNEL === :WASI || error("This server requires an isolated WASI worker")

const T0 = time_ns()
secs() = round((time_ns() - T0) / 1e9; digits = 3)
println("PLUTO_STAGE loading seconds=", secs()); flush(stdout)
using Pluto
using SHA: sha256
include("registry-archives.jl")

const notebook = ENV["PLUTO_NOTEBOOK"]
const bundled_project = Base.active_project()
const bundled_deps = Pluto.TOML.parsefile(bundled_project)["deps"]
function startup_project()
    project = ""
    depot = ""
    for image in ("f4b2b705d7bc138f091563dfe1f0e6bc35ea7b0db390f0cda616434aae57fceb",
                  "e7ab9973f9c814231c6dcd95f4bb7e4031c6b67ccd82947cdd8976b0d0ad0e51")
        seed = joinpath(homedir(), ".image-" * image)
        file = joinpath(seed, "environments", "image", "Project.toml")
        if isfile(file) && bytes2hex(sha256(read(file))) != "3458e00ebccc23a3e88e05f10fb64bdbac525067e99be281ae4d2c61ba7d5caf"
            project = file
            depot = seed
            break
        end
    end
    if isempty(project)
        previous = joinpath(homedir(), ".image-cae017686606dcda1d2841c1f31d8a6e835e2deb6f25d13ec8dc886377664832")
        project = joinpath(previous, "env", "Project.toml")
        isfile(project) || return bundled_project
        read(project) == read("/srv/previous-project.toml") && return bundled_project
        depot = joinpath(previous, "depot")
    end
    push!(DEPOT_PATH, depot)
    ENV["JULIA_DEPOT_PATH"] = join(DEPOT_PATH, ':')
    ENV["JULIA_PROJECT"] = dirname(project)
    Base.set_active_project(project)
    return project
end

const manual_project = startup_project()
manual_project == bundled_project || push!(LOAD_PATH, bundled_project)
const startup_path = copy(LOAD_PATH)
const llvm = ccall(:jl_get_LLVM_VERSION, UInt32, ())
llvm > 0 || error("Notebook image requires the compiler")
println("PLUTO_IMAGE_RESIDENT llvm=", llvm)
flush(stdout)

# This worker serves exactly one notebook, so its project can be process-wide.
function Pluto.WorkspaceManager.use_nbpkg_environment((session, nb)::Pluto.WorkspaceManager.SN,
                                                      workspace::Pluto.WorkspaceManager.Workspace)
    (workspace.discarded || workspace.is_offline_renderer) && return
    enabled = nb.nbpkg_ctx !== nothing
    if enabled
        copy!(LOAD_PATH, ["/opt/plots/environments/plots", "@", "@stdlib", bundled_project])
        project = Pluto.PkgCompat.project_file(nb)
        Base.active_project() == project || Base.set_active_project(project)
    elseif workspace.nbpkg_was_active
        copy!(LOAD_PATH, startup_path)
        Base.set_active_project(manual_project)
    end
    workspace.nbpkg_was_active = enabled
end

# Explicit precompilation starts a subprocess even when automatic precompilation is off.
Pluto._precompile(::Pluto.ServerSession, ::Pluto.Notebook, ::Pluto.IOListener) = nothing

# A registered GR upgrade cannot change the archives linked into the image.
Pluto.PkgCompat.package_exists(name::String) =
    name != "Plots" && invoke(Pluto.PkgCompat.package_exists, Tuple{AbstractString}, name)

function installed_notebook(ctx)
    env = ctx.env
    project = env.project
    try
        isempty(env.workspace) || return false
        all(k -> k in ("deps", "compat", "sources"), keys(project.other)) || return false
        all(name -> haskey(project.deps, name), keys(project.compat)) || return false
        all(name -> haskey(project.deps, name), keys(project.sources)) || return false
        if isempty(project.deps) && isempty(env.manifest)
            return Pluto.Pkg.Operations.is_instantiated(env)
        end
        version = env.manifest.julia_version
        version === nothing && return false
        (version.major, version.minor) == (VERSION.major, VERSION.minor) || return false
        Pluto.Pkg.Operations.is_manifest_current(env) === true || return false
        dirname(env.project_file) == dirname(env.manifest_file) || return false
        for (name, uuid) in project.deps
            entry = get(env.manifest, uuid, nothing)
            entry !== nothing && entry.name == name || return false
            entry.repo == Pluto.Pkg.Types.GitRepo() || return false
            if haskey(project.sources, name)
                entry.path !== nothing && entry.tree_hash === nothing || return false
                project.sources[name] == Dict("path" => entry.path) || return false
            elseif entry.path !== nothing
                return false
            end
        end
        Pluto.Pkg.Operations.is_instantiated(env)
    catch err
        err isa InterruptException && rethrow()
        @debug "Could not verify the notebook environment" exception=(err, catch_backtrace())
        false
    end
end

function imports_unchanged(ctx, imports)
    deps = ctx.env.project.deps
    all(name -> name == "Plots" || Pluto.PkgCompat.is_stdlib(name) ||
        haskey(bundled_deps, name) || haskey(deps, name), imports) &&
        all(name -> name in imports, keys(deps))
end

# The first evaluation in each worker restores a file, even if its imports and project disagree.
const opening = Ref(true)
function Pluto.sync_nbpkg(session::Pluto.ServerSession, nb::Pluto.Notebook,
                          old::Pluto.NotebookTopology, new::Pluto.NotebookTopology; kwargs...)
    restore = opening[]
    opening[] = false
    ctx = nb.nbpkg_ctx
    if ctx !== nothing && Pluto.use_plutopkg(new)
        installed = installed_notebook(ctx)
        unchanged = imports_unchanged(ctx, String.(Pluto.external_package_names(new)))
        nb.nbpkg_ctx_instantiated = installed
        if (unchanged && installed) || (restore && !unchanged)
            println("PLUTO_STAGE ", installed ? "installed" : "incomplete", " seconds=", secs())
            return
        end
        if isempty(ctx.registries)
            try
                println("PLUTO_STAGE registry_install seconds=", secs())
                Pluto.Pkg.Registry.download_default_registries(stderr)
                println("PLUTO_STAGE registry_read seconds=", secs())
                ctx.registries = Pluto.Pkg.Registry.reachable_registries()
                println("PLUTO_STAGE registries_loaded seconds=", secs())
            catch err
                err isa InterruptException && rethrow()
                @warn "Could not install the package registry" exception=(err, catch_backtrace())
                for name in Pluto.external_package_names(new)
                    nb.nbpkg_terminal_outputs[name] = sprint(showerror, err)
                end
                return
            end
        end
    end
    invoke(Pluto.sync_nbpkg, Tuple{Any,Any,Pluto.NotebookTopology,Pluto.NotebookTopology},
           session, nb, old, new; kwargs...)
end

function Pluto.scoped_router(base_url::String, router::Pluto.HTTP.Router)
    base_url == "/" || error("Expected the loopback server at /")
    allowed = ("/ping", "/auth-check", "/possible_binder_token_please", "/notebooklist",
               "/notebookfile", "/statefile", "/notebookexport")
    return function (request)
        if request.method == "GET" && Pluto.HTTP.URI(request.target).path in allowed
            return router(request)
        end
        Pluto.HTTP.Response(403, "Open another notebook in a new worker.")
    end
end

port = parse(Int, get(ENV, "PLUTO_PORT", "1234"))
options = Pluto.Configuration.from_flat_kwargs(;
    host = "127.0.0.1", port, launch_browser = false, dismiss_update_notification = true,
    show_file_system = false, auto_reload_from_file = false, workspace_use_distributed = false,
    require_secret_for_access = false, require_secret_for_open_links = false, notebook)
session = Pluto.ServerSession(; options)
println("PLUTO_STAGE starting seconds=", secs()); flush(stdout)
server = Pluto.run!(session)
nb = only(values(session.notebooks))
println("PLUTO_READY port=", port, " notebook=", nb.notebook_id, " seconds=", secs()); flush(stdout)
wait(server)
