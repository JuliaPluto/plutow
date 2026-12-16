include("notebook-project.jl")

function add_revise(project_dir, revise_dir)
    project_path = joinpath(project_dir, "Project.toml")
    manifest_path = joinpath(project_dir, "Manifest.toml")
    project = TOML.parsefile(project_path)
    manifest = Pkg.Types.read_manifest(manifest_path)
    revise = TOML.parsefile(joinpath(revise_dir, "Project.toml"))["deps"]["Revise"]
    overlay = Pkg.Types.read_manifest(joinpath(revise_dir, "Manifest.toml"))
    overlay.julia_version == manifest.julia_version || error("Revise and Pluto image Julia versions differ")
    require_root(overlay, "Revise", UUID(revise))
    for (uuid, entry) in overlay
        if haskey(manifest, uuid)
            require_root(manifest, entry.name, uuid)
        else
            manifest[uuid] = entry
        end
    end
    for (uuid, registry) in overlay.registries
        get(manifest.registries, uuid, registry) == registry || error("Conflicting registry ", uuid)
        manifest.registries[uuid] = registry
    end
    project["deps"]["Revise"] = revise
    write_project(project_path, project)
    update_manifest(project_path, manifest)
    Pkg.Types.read_manifest(manifest_path)
end

add_revise(ARGS...)
