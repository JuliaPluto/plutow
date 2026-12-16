import Pkg, RegistryInstances, Tar

let path = joinpath(@__DIR__, "registry.tar.gz")
    engines = Pkg.PlatformEngines
    files = Pkg.Registry.uncompress_registry(path)
    @assert files == RegistryInstances.uncompress_registry(path)
    @assert only(engines.open_archive(Tar.list, path)).path == "Registry.toml"
    for reader in (Pkg.Registry, RegistryInstances)
        registry = reader.parsefile(files, path, "Registry.toml")
        @assert registry["name"] == "Local"
    end
    hash = mktempdir(isdir(tempdir()) ? tempdir() : "/") do dir
        write(joinpath(dir, "Registry.toml"), files["Registry.toml"])
        tar = Tar.create(dir, IOBuffer())
        Base.SHA1(Tar.tree_hash(seekstart(tar)))
    end
    @assert engines.verify_archive_tree_hash(path, hash)
end
