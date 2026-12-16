#!/bin/bash
set -euo pipefail
prefix=${1:?Pass a compiler-enabled image tools prefix}
tree=${2:?Pass the matching Julia checkout}
out=${3:?Pass a new output directory}
here=$(cd "$(dirname "$0")" && pwd)
scratch=$(mktemp -d)
trap 'rm -rf "$scratch"' EXIT
cp -R "$here/inputs" "$scratch/page"
patch -d "$scratch/page" --batch -p1 --fuzz=0 < "$here/image-parsers.patch"
JULIA_LOAD_PATH=@stdlib "${JULIA:-julia}" --startup-file=no --compiled-modules=existing \
    "$here/add-revise.jl" "$scratch/page" "$here/revise"
python3 -B "$here/startup-image.py" "$prefix" "$tree" "$here" "$here/revise"
cat "$here/fixtures/startup.jl" "$here/revise/precompile.jl" > "$scratch/precompile.jl"
"$prefix/bin/julia-wasm-pluto-image" "$scratch/page" "$out" --compiler=yes --browser \
    --allow-adapted --precompile "$scratch/precompile.jl"
