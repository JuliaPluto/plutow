# What goes into a Pluto notebook

Both notebook distributions use Julia **1.14.0-beta2**, `wasm64-wasip1` and host contract 1. Each recipe picks a different notebook to open. Use the [Pluto loader](api.md) on a dedicated page.

| Example | Recipe | Starting file |
| --- | --- | --- |
| [Welcome](../examples/welcome.html) | [`pluto-welcome`](../distributions/pluto-welcome/source.json) | `/home/web/Welcome.jl` |
| [Plant growth](../examples/plants.html) | [`pluto-plants`](../distributions/pluto-plants/source.json) | `/home/web/Plant growth.jl` |

## Contents and sizes

The image project includes Pluto 1.1.0, DataFrames 1.8.3, PlutoUI 0.7.84, PlutoPlotly 0.6.6, PlotlyBase 0.8.23 and Revise 3.18.0. Both distributions also list Plots 1.41.10 and GR 0.73.27 in a separate environment. [All versions by manifest](packages.md) · [Full standard library profile](https://github.com/pankgeorg/julia/blob/9eceee8f8fdeb61f3dc6cb905e7703e265bc8022/contrib/wasm-image/stdlib-full.txt)

For `2026.12.16-rc1` the [catalogue](../distributions/catalogue.json) enables the following pins. Sizes are bytes. The offline total includes the descriptor and excludes the site shell and user files.

| Pin | Files | File bytes | Descriptor | Complete offline |
| --- | ---: | ---: | ---: | ---: |
| [Welcome](../distributions/pluto-welcome/pin.json) | 144 | 994,491,668 | 75,509 | 994,567,177 |
| [Plant growth](../distributions/pluto-plants/pin.json) | 144 | 994,490,102 | 75,518 | 994,565,620 |

Each includes 7,023 guest files. The largest object is `img/code-00.wasm` at 33,554,395 bytes. Both declare 10,581 initial memory pages (693,436,416 bytes) and a maximum of 262,144 pages (16 GiB). Actual RAM use also includes compilation and application growth. A first Chromium visit downloads about 987 MB from the mirror for Welcome or 990 MB for Plant growth. The [browser fixture](contributing.md#browser-fixture) measures response bodies through initial rendering, separately from a complete offline save.

These are cold response body bytes from one loopback run per browser with a fresh profile. Request counts can vary between visits.

| Browser | Notebook | Site bytes | Mirror bytes | Mirror GETs |
| --- | --- | ---: | ---: | ---: |
| Chromium 153 | Welcome | 728,001 | 986,974,079 | 62 |
| Chromium 153 | Plant growth | 727,999 | 989,771,775 | 63 |
| Firefox 161 | Welcome | 728,001 | 986,978,110 | 64 |
| Firefox 161 | Plant growth | 727,999 | 990,857,222 | 65 |

Chromium 153 and Firefox 161 on aarch64 Linux ran both notebooks without cross-origin isolation. Use a desktop with at least 8 GB of RAM and several GB of free memory and storage. The images require JSPI, Memory64, Table64, exception references, tail calls, SIMD, bulk memory, reference types, workers and Web Crypto. Safari and mobile support are unverified.

## Build the image

The [Julia build and exact source revisions](https://github.com/JuliaWASM/ts/blob/main/docs/distributions.md#source-revisions) apply to the shared runtime. Julia’s [`juliaw-1.14`](https://github.com/pankgeorg/julia/tree/juliaw-1.14) derives from [`release-1.14` at `1eaa2a1bb5`](https://github.com/JuliaLang/julia/commit/1eaa2a1bb5a304a54f0d28704fe9af6eadc8cbf9). The image records `9eceee8f8fdeb61f3dc6cb905e7703e265bc8022`. The [JavaScript WASI host](https://github.com/pankgeorg/julia-wasi-host/tree/96ed33484389f603e2a3dc02f9bd06860627a6d0) supplies the browser interface.

[HOST.json](https://github.com/JuliaWASM/ts/blob/main/packages/juliaw/browser/host/HOST.json) lists the exact JavaScript files, digests and Julia ABI contract. The Julia checkout pins these target dependencies on the respective `juliaw-1.14` branches.

| Fork | WASI revision |
| --- | --- |
| [LLVM](https://github.com/pankgeorg/llvm-project/tree/juliaw-1.14) | [8990a1c271](https://github.com/pankgeorg/llvm-project/commit/8990a1c271e718af201e266f831151fe16be0df9) |
| [Pkg.jl](https://github.com/pankgeorg/Pkg.jl/tree/juliaw-1.14) | [81a509acda](https://github.com/pankgeorg/Pkg.jl/commit/81a509acdabacad7aeff3f80120fcbd199dd30bb) |
| [LinearAlgebra.jl](https://github.com/pankgeorg/LinearAlgebra.jl/tree/juliaw-1.14) | [c35f1720f7](https://github.com/pankgeorg/LinearAlgebra.jl/commit/c35f1720f7a3f10f2cfe3a99324572da43d5c7b6) |

The build guest emits the target heap and bitcode together. The native `julia-image` tool checks their identity and target layout, emits objects and verifies the link inputs. Each linked image builds the next stage. The [Julia image tools](https://github.com/pankgeorg/julia/blob/9eceee8f8fdeb61f3dc6cb905e7703e265bc8022/contrib/julia-image.md) build the seed, lowered methods, kernel, compiler and Base before the standard libraries and project packages. The [locked project and manifest](../recipe/locked/) describe the resulting image. The [Pluto recipe](../recipe/image.sh) copies the [input project](../recipe/inputs/), applies the parser patch, adds [Revise and its dependencies](../recipe/revise/) and combines trusted notebook workloads and precompile inputs. The recipe prepares a compiler-enabled launcher in the supplied installation. The [Plots environment](https://github.com/JuliaWASM/ts/tree/main/distributions/julia-repl/plots) is also on the load path.

Use a disposable compiler-enabled prefix with graphics support, the matching Julia checkout and native Julia version, an offline depot of locked sources and a new output directory. Apply the [package patches](../recipe/patches/) with `patch -p1 --fuzz=0` in copies of the matching trees. Keep the MbedTLS adaptation limited to loopback. Use a Memory64 producer with a 32 MiB stack. Set `PREFIX`, `JULIA_TREE` and `OUT` accordingly. From this checkout run

```sh
bash recipe/image.sh "$PREFIX" "$JULIA_TREE" "$OUT"
```

The launcher uses `--compiler=yes --browser --allow-adapted` and a precompile file. Review the [adaptations](../recipe/patches/) and [notebook server](../recipe/server/). Site assembly must supply the split runtime, guest files, notebooks, server, Plots environment, editor assets and notices. Pack the server files under `/srv`, the input project as `/srv/previous-project.toml` and each starter under `/home/web`. The assembler, toolchains and vendor trees are external inputs. [Frontend sources and licences](../NOTICE.md)

The browser build splits code from initial memory data. The assembler packs them and the guest filesystem into WebAssembly carriers. `packaging.json` indexes the ranges. The image manifest describes memory initialization. Both recipes use the same compiled code and different notebook files.

## Package the notebooks

With matching dependencies installed, set `SITE` to the assembled image and frontend directory and `STAGE` to a new directory. Run `bash tools/build.sh "$SITE" "$STAGE"`. The [packaging script](../tools/build.sh) combines `frontend/` with the assembled `pluto/` editor, Plotly modules and notices. Supply `packaging.json`, `img/` and `fs/` in `$SITE` for Welcome and in `$SITE/notebooks/plants` for Plant growth. Put `pluto/`, `plotly-2.34.0.mjs`, `plotly-lodash.mjs` and `THIRD-PARTY-NOTICES.html` in `$SITE`. It passes each source recipe, image and frontend to `julia-distribution build`.

[Frontend assembly](../tools/frontend.mjs) copies only the 100 external files in the [reviewed inventory](../licenses/assets.json) and checks each digest. The Pluto 1.1.0 offline editor has local font URLs and a modified output renderer. The audio encoder is excluded. Keep the matching [editor](../licenses/editor.txt), [plotting](../licenses/plots.txt) and [source](../licenses/sources.txt) notices in the repository and package. Review changes to the component, version, upstream URL, copyright, licence and digest together.

The input notice page contains runtime notices, an editor and plotting section, then Julia package notices. The assembler checks the exact digest of the old middle section before replacing it with the reviewed files, including the asset inventory. A different assembly requires reviewing those boundaries and updating the expected digest. Preserve the runtime and package sections. Run `node tools/check.mjs "$STAGE"` to compare both outputs with the site and repository.

Use Node 24 and the exact `@julialang/juliaw` 0.2.0 CLI. The descriptor includes its producer version. A different CLI can change the digest without changing any image files. Verify and compare each result with its reviewed descriptor before publishing.

```sh
for name in pluto-welcome pluto-plants; do
  node node_modules/@julialang/juliaw/bin/julia-distribution.mjs verify "$STAGE/$name" || exit 1
  cmp "distributions/$name/distribution.json" "$STAGE/$name/distribution.json" || exit 1
done
```

If the bytes change, review the new descriptor, pin, catalogue and approval map separately. Keep the previous immutable release for rollback.

The recipes request a home seeded from `/depot` and the `server: 1` protocol on guest port 1234. With a temporary mount the Julia kit seeds `.image-<code-sha256>` in the shared home once per code hash. The notebooks share a home at `/home/web` and use different file paths. Existing user files take precedence. Julia runs [serve-page.jl](../recipe/server/serve-page.jl) with `PLUTO_PORT=1234` and `PLUTO_NOTEBOOK` set to the starting file. The [Pluto loader](../browser/pluto.js) waits for `PLUTO_READY` with the port and notebook ID on stdout, then connects the editor through in-worker HTTP and WebSocket routing. Visitors need no local Pluto installation.

[Check the descriptors and release](contributing.md) · [Host or update a pin](hosting.md) · [Save offline](offline.md)

## Use a terminal instead

With the separate [Julia browser kit](https://github.com/JuliaWASM/ts) and its own catalogue, this tag starts the default REPL. Add `@julialang/repl` to attach a terminal. The first prompt takes about 720 MB from the mirror.

```html
<script type="module" src="./juliaw.js" data-distribution="julia-repl"></script>
```
