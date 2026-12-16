# This file is a part of Julia. License is MIT: https://julialang.org/license

using Pkg, TOML
using Base: UUID, SHA1

const PLUTO = UUID("c3e4b0f8-55cb-11ea-2926-15256bba5781")
const PROJECT_CELL = "00000000-0000-0000-0000-000000000001"
const MANIFEST_CELL = "00000000-0000-0000-0000-000000000002"

function extract_cell(text, id, name)
    cells = split(text, r"^# ╔═╡ "m)
    matches = filter(cell -> startswith(cell, id * "\n"), cells)
    length(matches) == 1 || error("expected exactly one Pluto cell ", id, " for ", name)
    body = only(matches)[length(id) + 2:end]
    assignment = match(Regex("^\\s*" * string(name) * "\\s*=\\s*\"\"\"\\n(.*?)\"\"\"\\s*\$", "s"), body)
    assignment === nothing && error("expected a triple-quoted TOML cell assigned to ", name)
    return String(only(assignment.captures))
end

function write_project(path, project)
    open(io -> TOML.print(io, project; sorted = true), path, "w")
end

function update_manifest(path, manifest)
    env = Pkg.Types.EnvCache(path)
    delete!(manifest.other, "project_hash")
    manifest.project_hash = SHA1(Pkg.Types.project_resolve_hash(env, manifest.julia_version))
    return Pkg.Types.write_manifest(manifest, joinpath(dirname(path), "Manifest.toml"))
end

function require_root(manifest, name, uuid)
    entry = get(manifest, uuid, nothing)
    entry !== nothing && entry.name == name || error("missing manifest entry for ", name, " ", uuid)
end

function same_pin(a, b)
    fields = (:name, :version, :tree_hash, :path, :deps, :weakdeps, :exts)
    return all(field -> getproperty(a, field) == getproperty(b, field), fields)
end

function add_pluto!(manifest, overlay)
    overlay.julia_version == manifest.julia_version ||
        error("Pluto and the notebook must be pinned for the same Julia version")
    require_root(overlay, "Pluto", PLUTO)
    keep = Set([PLUTO])
    Pkg.Operations.prune_manifest(overlay, keep)
    for (uuid, entry) in overlay
        if haskey(manifest, uuid)
            same_pin(manifest[uuid], entry) ||
                error("incompatible pin for ", entry.name, " ", uuid, " in notebook and Pluto manifests")
        else
            manifest[uuid] = entry
        end
    end
    for (id, info) in overlay.registries
        get(manifest.registries, id, info) == info || error("conflicting registry identity ", id)
        manifest.registries[id] = info
    end
    manifest.manifest_format = max(manifest.manifest_format, overlay.manifest_format)
end

function prepare(notebook, overlay_dir, output)
    text = replace(read(notebook, String), "\r\n" => "\n")
    startswith(text, "### A Pluto.jl notebook ###\n") || error("expected a Pluto notebook")
    raw_project = extract_cell(text, PROJECT_CELL, :PLUTO_PROJECT_TOML_CONTENTS)
    raw_manifest = extract_cell(text, MANIFEST_CELL, :PLUTO_MANIFEST_TOML_CONTENTS)
    project = TOML.parse(raw_project)
    manifest = Pkg.Types.read_manifest(IOBuffer(raw_manifest))
    manifest.manifest_format.major == 2 || error("expected a v2 notebook manifest")
    manifest.julia_version === nothing && error("notebook manifest must pin julia_version")
    deps = get!(project, "deps", Dict{String,Any}())
    for (name, uuid) in deps
        require_root(manifest, name, UUID(uuid))
    end
    mkpath(output)
    path = joinpath(output, "Project.toml")
    manifest_path = joinpath(output, "Manifest.toml")
    if haskey(deps, "Pluto")
        UUID(deps["Pluto"]) == PLUTO || error("unexpected Pluto UUID")
        write(path, raw_project)
        write(manifest_path, raw_manifest)
    else
        overlay = Pkg.Types.read_manifest(joinpath(overlay_dir, "Manifest.toml"))
        add_pluto!(manifest, overlay)
        entry = manifest[PLUTO]
        compat = get(get(project, "compat", Dict()), "Pluto", nothing)
        if compat !== nothing
            entry.version in Pkg.Types.semver_spec(compat) || error("the Pluto pin does not satisfy [compat]")
        end
        deps["Pluto"] = string(PLUTO)
        write_project(path, project)
        update_manifest(path, manifest)
        Pkg.Types.read_manifest(manifest_path)
    end
    println("Notebook image roots: ", join(sort!(collect(keys(deps))), ", "))
end

if abspath(PROGRAM_FILE) == @__FILE__
    prepare(ARGS...)
end
