#!/bin/bash
set -euo pipefail
site=${1:?Pass the assembled frontend and image directory}
stage=${2:?Pass a new staging directory}
mkdir "$stage"
assets=$(mktemp -d)
trap 'rm -rf "$assets"' EXIT
cp -R frontend/. "$assets/"
node tools/frontend.mjs "$site" "$assets"
for slug in welcome plants; do
    image=$site
    if [[ $slug == plants ]]; then image=$site/notebooks/plants; fi
    node node_modules/@julialang/juliaw/bin/julia-distribution.mjs build "distributions/pluto-$slug/source.json" \
        --image "$image" --frontend "$assets" --out "$stage/pluto-$slug"
done
