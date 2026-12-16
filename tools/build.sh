#!/bin/bash
set -euo pipefail
site=${1:?Pass the assembled frontend and image directory}
stage=${2:?Pass a new staging directory}
mkdir "$stage"
assets=$(mktemp -d)
trap 'rm -rf "$assets"' EXIT
cp -R frontend/. "$assets/"
cp -R "$site"/{pluto,plotly-2.34.0.mjs,plotly-lodash.mjs,THIRD-PARTY-NOTICES.html} "$assets/"
for slug in welcome plants; do
    image=$site
    if [[ $slug == plants ]]; then image=$site/notebooks/plants; fi
    node node_modules/@julialang/juliaw/bin/julia-distribution.mjs build "distributions/pluto-$slug/source.json" \
        --image "$image" --frontend "$assets" --out "$stage/pluto-$slug"
done
