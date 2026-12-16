include(joinpath(@__DIR__, "..", "notebook-project.jl"))

function embed_cell(id, name, content)
    return "# ╔═╡ " * id * "\n" * string(name) * " = \"\"\"\n" * content * "\"\"\"\n\n"
end

function embed_notebook(notebook, project, manifest, output)
    text = read(notebook, String)
    cells = match(r"^# ╔═╡ Cell order:"m, text)
    cells === nothing && error("expected Pluto cell order")
    any(id -> occursin("# ╔═╡ " * id, text), (PROJECT_CELL, MANIFEST_CELL)) &&
        error("notebook already contains environment cells")
    write(output, SubString(text, firstindex(text), prevind(text, cells.offset)),
        embed_cell(PROJECT_CELL, :PLUTO_PROJECT_TOML_CONTENTS, read(project, String)),
        embed_cell(MANIFEST_CELL, :PLUTO_MANIFEST_TOML_CONTENTS, read(manifest, String)),
        rstrip(SubString(text, cells.offset)), "\n# ╟─", PROJECT_CELL, "\n# ╟─", MANIFEST_CELL, "\n")
end

function project_fixture(source, output, roots)
    manifest = Pkg.Types.read_manifest(joinpath(source, "Manifest.toml"))
    shipped = Pkg.Types.read_project(joinpath(source, "Project.toml")).deps
    deps = Dict{String,UUID}()
    for name in roots
        deps[name] = get(shipped, name) do
            only(uuid for (uuid, entry) in manifest if entry.name == name)
        end
    end
    Pkg.Operations.prune_manifest(manifest, Set(values(deps)))
    for (name, uuid) in deps
        require_root(manifest, name, uuid)
    end
    manifest.environment_id = nothing
    manifest.environment_name = nothing
    path = joinpath(mkpath(output), "Project.toml")
    project = Dict(
        "deps" => Dict(name => string(uuid) for (name, uuid) in deps),
        "extras" => Dict("PrecompileTools" => string(shipped["PrecompileTools"])),
    )
    write_project(path, project)
    return update_manifest(path, manifest)
end

if first(ARGS) == "embed"
    embed_notebook(ARGS[2:end]...)
else
    project_fixture(ARGS[2], ARGS[3], ARGS[4:end])
end
