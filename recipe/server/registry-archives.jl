module RegistryArchives
Sys.KERNEL === :WASI || error("Expected a WASI notebook worker")

import Pkg, Tar
import Pluto.PkgCompat.RegistryInstances
const PE = Pkg.PlatformEngines

# The image contains the complete tree walk for IOBuffer. Keep streaming available
# when the uncompressed size exceeds the notebook worker's staging budget.
function buffered_tree_hash(reader, limit=96 * 1024^2)
    buf = Vector{UInt8}(undef, 128 * 1024)
    io = IOBuffer(maxsize=limit)
    while !eof(reader)
        n = readbytes!(reader, buf)
        position(io) + n > limit && return nothing
        write(io, view(buf, 1:n))
    end
    return Tar.tree_hash(seekstart(io))
end

function PE.open_archive(f::typeof(Tar.tree_hash), path::String)
    if PE.detect_archive_format(path) == "gzip"
        hash = PE.open_decoded(buffered_tree_hash, path, PE.open_gzip)
        hash === nothing || return hash
    end
    invoke(PE.open_archive, Tuple{Function,AbstractString}, f, path)
end

# Both readers look up the same TOML files in the packed registry.
RegistryInstances.uncompress_registry(path::String) = Pkg.Registry.uncompress_registry(path)
end
