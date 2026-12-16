# Notebook distributions

[Welcome](../distributions/pluto-welcome/) and [Plant growth](../distributions/pluto-plants/) each have a launch recipe, generated descriptor and pin. The [examples](../examples) show the one-tag choice. For a terminal instead, use [the Julia REPL kit](https://github.com/JuliaWASM/ts#choose-a-distribution).

## What the visitor downloads

A distribution consists of a `julia-distribution/1` descriptor and its content-addressed objects. The [catalogue](../distributions/catalogue.json) pins each descriptor's version, byte count and SHA-256. The page and service worker share this catalogue. A change to a starter notebook or editor asset changes the descriptor digest even if Julia's executable code stays the same.

The default mirror is `https://wasm-dist.julialang.workers.dev/`. The kit requests `v1/releases/<name>/<version>/<descriptor-sha256>/distribution.json` and maps each file to `v1/sha256/<sha256>.<ext>`. The optional mutable `v1/channels/<name>/stable.json` pointer cannot change an installed pin. The service worker checks sizes and SHA-256 on downloads and Cache Storage hits and discards corrupt entries. Local URLs under `_juliaw/assets/` serve the checked bytes. The Julia worker also verifies its image inputs. The editor loads from the verified file set, including scripts, styles, fonts and plot modules. Treat the reviewed pin as executable code.

## How a notebook starts

The `pluto-site` command copies the installed `@julialang/juliaw` browser kit, overlays the loader and site configuration and installs only this package's catalogue. In a standalone page, select `data-distribution="pluto-welcome"` (default) or `data-distribution="pluto-plants"`. The Notebooks menu switches via the corresponding URL fragment and reloads. The shell caches the directory URL. Use that URL for offline reloads.

1. `prepareDistribution` checks the pin and probes browser capabilities. The loader installs the pinned page template and uses the verified asset directory as the document base.
2. `createJulia` mounts the shared `pluto-home` store at `/home/web`. It seeds `/depot` under `.image-<code-sha256>` using a temporary mount. The images share a code identity and locked environment. The two starter files have distinct paths. An existing user file takes precedence.
3. Julia executes [serve-page.jl](../recipe/server/serve-page.jl) with `PLUTO_PORT=1234` and `PLUTO_NOTEBOOK` set to `/home/web/Welcome.jl` or `/home/web/Plant growth.jl`. The loader waits for the server to report its notebook ID on stdout.
4. The adapter uses [server protocol 1](https://github.com/JuliaWASM/ts/blob/main/packages/juliaw/PROTOCOL.md#server-protocol-1) to route the editor's HTTP endpoints and WebSocket to a virtual guest listener. The listener never binds a machine port. Static files still use the service worker. Socket messages wait for writable home changes to flush. `await window.pluto` returns `{ session, assets }` once the editor opens. Cells may still be evaluating.

Use **Notebooks → Save for offline use** or `await (await window.pluto).assets.saveOffline()` while connected. Check `await (await window.pluto).assets.offlineStatus()` for missing files. Save each starter separately. They share identical objects by digest. Browser eviction and quota limits can invalidate a save. To prohibit fallback requests for distribution objects, set `data-assets="cache-only"`. IndexedDB stores user files separately.

The default guest uses offline packages. The starter's installation example requires a Julia package service. With a compatible proxy configured, set `data-package-server="/julia-pkg/"` on the script. Only enable a trusted endpoint. The worker allows GET and HEAD under the configured prefix. Site administrators should review notebook code and host it on a dedicated origin because cell output can run page JavaScript.

## Where the image comes from

The target is Julia 1.14.0-beta2 for `wasm64-wasip1`. The image reports [Julia commit 9eceee8f8f](https://github.com/pankgeorg/julia/commit/9eceee8f8fdeb61f3dc6cb905e7703e265bc8022), available on [juliaw-1.14](https://github.com/pankgeorg/julia/tree/juliaw-1.14). Its upstream is [JuliaLang/julia release-1.14](https://github.com/JuliaLang/julia/tree/release-1.14) at [1eaa2a1bb5](https://github.com/JuliaLang/julia/commit/1eaa2a1bb5a304a54f0d28704fe9af6eadc8cbf9). Use the commit for identity. The branch string in the image records the build checkout.

The browser runs the [WASI host at 96ed334](https://github.com/pankgeorg/julia-wasi-host/tree/96ed33484389f603e2a3dc02f9bd06860627a6d0). [HOST.json](https://github.com/JuliaWASM/ts/blob/main/packages/juliaw/browser/host/HOST.json) lists the exact JavaScript files, digests and Julia ABI contract. The Julia checkout pins these target dependencies on the respective `juliaw-1.14` branches.

| Fork | WASI revision |
| --- | --- |
| [LLVM](https://github.com/pankgeorg/llvm-project/tree/juliaw-1.14) | [8990a1c271](https://github.com/pankgeorg/llvm-project/commit/8990a1c271e718af201e266f831151fe16be0df9) |
| [Pkg.jl](https://github.com/pankgeorg/Pkg.jl/tree/juliaw-1.14) | [81a509acda](https://github.com/pankgeorg/Pkg.jl/commit/81a509acdabacad7aeff3f80120fcbd199dd30bb) |
| [LinearAlgebra.jl](https://github.com/pankgeorg/LinearAlgebra.jl/tree/juliaw-1.14) | [c35f1720f7](https://github.com/pankgeorg/LinearAlgebra.jl/commit/c35f1720f7a3f10f2cfe3a99324572da43d5c7b6) |

The [image tool guide](https://github.com/pankgeorg/julia/blob/9eceee8f8fdeb61f3dc6cb905e7703e265bc8022/contrib/julia-image.md) covers the host emitter, WASI toolchain and build goals. A guest produces the target heap and bitcode together. The host tool `julia-image` checks their identity and target layout, emits objects and verifies the link inputs. Each linked producer builds the next stage.

| Stage | What it adds |
| --- | --- |
| 0 · Seed | Initial Compiler and partial Base |
| 1 · Lowered | Boxed entries from lowered methods |
| 2 · Kernel | Inferred code reachable from selected kernel methods |
| 3 · Compiler | Broader compiled method specializations |
| 4 · Base | Full Base and frontend entry points |
| 5 · Standard libraries | Selected resident stdlibs |
| Application | Locked project, trusted workload and precompile requests, linked with the compiler enabled |

The browser build splits code from initial memory data. Site assembly packs these and the guest filesystem into WebAssembly carrier files. `packaging.json` indexes the byte ranges and the image manifest describes memory initialization. The distribution CLI checks these finished inputs and records what to fetch and how to launch it.

## Two recipes, one compiled image

[recipe/inputs](../recipe/inputs) contains the starter notebooks, original project, preferences and manifest. The build adjusts Parsers with `image-parsers.patch`, overlays the Revise dependency closure from [recipe/revise](../recipe/revise) and runs trusted notebook and package workloads. [recipe/locked](../recipe/locked) contains the resulting image project and manifest extracted from the packaged filesystem. [The plots environment](https://github.com/JuliaWASM/ts/tree/main/distributions/julia-repl/plots) is also on the load path.

Prepare a disposable image tools prefix with compiler linking and graphics support, the matching Julia checkout, a native Julia of the same version and an offline depot with the locked sources. Apply [the package patches](../recipe/patches) with `patch -p1 --fuzz=0` in copies of the matching trees. The MbedTLS adaptation is for loopback only. The build changes the prefix's application launcher. Use a memory64 producer and a 32 MiB producer stack.

```sh
bash recipe/image.sh "$PREFIX" "$JULIA_SOURCE" "$OUTPUT"
```

Site assembly supplies the split code, data, Julia share tree, plotting depot and adapted libraries. Pack [the server files](../recipe/server) under `/srv`, `inputs/Project.toml` as `/srv/previous-project.toml` and the selected notebook under `/home/web`. The two packaged filesystem sets differ by notebook. The assembler, toolchains and vendor trees are external inputs. The repository records the build recipe and exact distribution identities. For repackaging, start from assembled images and the matching [frontend assets and notices](../NOTICE.md).

```sh
bash tools/build.sh "$ASSEMBLED" "$STAGE"
node node_modules/@julialang/juliaw/bin/julia-distribution.mjs verify "$STAGE/pluto-welcome"
node node_modules/@julialang/juliaw/bin/julia-distribution.mjs verify "$STAGE/pluto-plants"
```

Use Node 24 and `@julialang/juliaw` 0.2.0 to match the recorded producer. `$ASSEMBLED` contains Welcome's `packaging.json`, `img/`, `fs/`, the corresponding Plant growth files under `notebooks/plants/`, and shared `pluto/`, `plotly-2.34.0.mjs`, `plotly-lodash.mjs` and `THIRD-PARTY-NOTICES.html`. The script adds [the page sources](../frontend) and creates a new stage. Compare each generated descriptor against its committed counterpart. Review any change, record a new pin, and update the catalogue and approval map separately.

## Mirror and browser checks

To serve your own copy, set `defaultMirror` in the installed `juliaw-site.js` or add an allowed base to `mirrors` and select it with `data-mirror`. Follow [the mirror runbook](https://github.com/JuliaWASM/ts/blob/main/docs/R2.md). Use the matching version of the Julia browser kit repository at `$TS`. The Worker needs its frontend MIME table and the `ADDITIONAL_RELEASES` binding set to `pluto-welcome,pluto-plants`. The following local plan checks all staged bytes and prints the Wrangler operations. Upload and verify are separate release steps.

```sh
node "$TS/tools/edge/index.mjs" upload --mode wrangler --dry-run --stage "$STAGE" \
  --catalogue distributions/catalogue.json --approved distributions/release-candidates.json \
  --base "$BASE" --bucket wasm-dist
```

Run `node tools/check.mjs` for the installed shell and pin checks. For the full browser fixture provide a Playwright core module in `JULIAW_PLAYWRIGHT`, Chromium and Firefox executables and the matching stage. Each case uses a new profile and two loopback origins. The fixture edits a Welcome cell, moves the Plant growth slider, counts response body bytes by origin, saves offline, stops both servers and reloads.

```sh
node tools/browser.mjs --ts "$TS" --stage "$STAGE" --chromium "$CHROME" --firefox "$FIREFOX"
```

## Upgrade or roll back a site

Review a published `pin.json` from the distribution maintainer. Copy its contents into a module named `pin.mjs` beside `juliaw-site.js`, prefixed by `export default `. Add `'pin.mjs'` to the existing `shell` list. Remove the old catalogue import and re-export in `juliaw-site.js` and use this code, keeping the other exports and changing `shellRevision` to a new value.

```js
import { catalogue as bundled } from './src/catalogue.mjs'
import pin from './pin.mjs'

export const catalogue = {
  ...bundled,
  [defaultDistribution]: { status: 'available', pin }
}
```

Place the declaration **after** the existing `defaultDistribution` declaration. To pin a different name, replace the computed key with that exact release name. A custom distribution also needs a compatible launcher. Install the matching kit, page and pin together, with revalidation for the unversioned scripts. Close old tabs so the new service worker can take control. Keep the previous kit, pin and immutable objects for rollback. Changing a channel pointer alone leaves installed pins unchanged.

## Storage, sessions and limits

Serve one complete kit under its own HTTPS directory with no other controlling service worker. Loopback HTTP works during development. Open the directory URL. Use `data-scope="/"` only for an intentional origin-wide installation. Chromium 153 and Firefox 161 on aarch64 Linux support these images. Safari and mobile devices are unverified. The browser needs JSPI, memory64, table64, exception references, tail calls, SIMD, bulk memory, reference types, workers and Web Crypto. Cross-origin isolation is unnecessary for these unshared images. Allow several GB of free RAM and storage. Use a desktop with at least 8 GB of RAM. Initial linear memory excludes compilation, caches and application growth.

Every reload starts a fresh Julia worker. A persistent IndexedDB home keeps files, independently of the verified object cache. One tab at a time can write it. Await `session.fs.flush()` after writes and back up with `session.fs.exportHome()`. Packages in the image work offline subject to target support. New packages need locally available dependencies or an explicitly configured compatible package proxy for registries, packages and artifacts. The distribution mirror serves a different purpose. Native binaries, external processes and arbitrary network sockets are unavailable. A cached distribution does not guarantee availability of later package downloads.

## Release inventory

Cold visits on aarch64 Linux used two HTTP loopback origins with fresh profiles. These counts sum response body bytes up to the settled notebook, including repeated site requests for the service worker shell. They exclude headers and the subsequent offline save. Browser asset selection can change these numbers.

| Browser | Notebook | Site bytes | Mirror bytes | Mirror GETs |
| --- | --- | ---: | ---: | ---: |
| Chromium 153 | Welcome | 725,297 | 986,974,230 | 62 |
| Chromium 153 | Plant growth | 725,295 | 989,771,926 | 63 |
| Firefox 161 | Welcome | 725,297 | 986,978,261 | 64 |
| Firefox 161 | Plant growth | 725,295 | 990,857,373 | 65 |

Sizes in bytes for version `2026.12.16-rc1`. File totals exclude the descriptor. The complete offline size includes it and excludes the site shell and user data.

| Name | Files | Total | Descriptor | Complete offline | Largest file | Initial memory | Guest files |
| --- | ---: | ---: | ---: | ---: | --- | ---: | ---: |
| [pluto-welcome](../distributions/pluto-welcome/distribution.json) | 145 | 995,203,790 | 75,679 | 995,279,469 | `img/code-00.wasm` (33,554,395) | 693,436,416 | 7,023 |
| [pluto-plants](../distributions/pluto-plants/distribution.json) | 145 | 995,202,224 | 75,688 | 995,277,912 | `img/code-00.wasm` (33,554,395) | 693,436,416 | 7,023 |

The linear memory limit is 262,144 pages (16 GiB). Actual RAM use varies. The release includes `THIRD-PARTY-NOTICES.html`. Preserve the notices with all mirrored files. The JavaScript kit and Julia use MIT terms. Each dependency retains its own licence.

### Standard libraries

The guest filesystem contains 63 top-level standard library projects, including bundled library wrappers. Versions below come from their Project.toml files. Inclusion describes files on disk and does not guarantee every platform-specific method works.

ArgTools 1.2.0, Artifacts 1.11.0, Base64 1.11.0, CRC32c 1.11.0, CompilerSupportLibraries_jll 1.5.8+0, Dates 1.11.0, DelimitedFiles 1.9.1, Distributed 1.11.0, Downloads 1.7.0, FileWatching 1.11.0, Future 1.11.0, GMP_jll 6.3.0+5, InteractiveUtils 1.11.0, JuliaSyntaxHighlighting 1.13.0, LLD_jll 23.1.4+3, LLVMLibUnwind_jll 19.1.4+1, LazyArtifacts 1.11.0, LibCURL 1.0.0, LibCURL_jll 8.24.0+0, LibGit2 1.11.0, LibGit2_jll 1.9.7+0, LibSSH2_jll 1.11.104+0, LibUV_jll 2.0.1+24, LibUnwind_jll 1.8.3+1, Libdl 1.11.0, LinearAlgebra 1.14.0, Logging 1.11.0, MPFR_jll 4.2.2+2, Markdown 1.11.0, Mmap 1.11.0, MozillaCACerts_jll 2026.12.03, NetworkOptions 1.3.0, OpenBLAS_jll 0.3.34+1, OpenLibm_jll 0.8.8+0, OpenSSL_jll 3.5.10+0, PCRE2_jll 10.49.1+0, Pkg 1.14.0, Printf 1.11.0, Profile 1.11.0, REPL 1.11.0, Random 1.11.0, SHA 1.13.0, Serialization 1.11.0, SharedArrays 1.11.0, Sockets 1.11.0, SparseArrays 1.14.0, Statistics 1.11.5, StyledStrings 1.13.0, SuiteSparse bundled, SuiteSparse_jll 7.14.0+1, TOML 1.0.3, Tar 1.10.0, Test 1.11.0, UUIDs 1.11.0, Unicode 1.11.0, Zlib_jll 1.3.2+0, Zstd_jll 1.6.0+1, dSFMT_jll 2.2.5+2, libLLVM_jll 23.1.4+3, libblastrampoline_jll 5.16.0+0, libpicosat_jll 965.0.3+0, nghttp2_jll 1.70.0+0, p7zip_jll 17.8.5+0.

### Packages by environment

Each column lists versions from the packaged Manifest.toml for that environment. A dash means the package is absent from that manifest. The descriptor also records UUIDs, tree identities or local paths and the hashes of both project files.

Both notebooks use these same manifests.

| Package | `/depot/environments/image` | `/opt/plots/environments/plots` |
| --- | --- | --- |
| AbstractPlutoDingetjes | 1.4.1 | — |
| AliasTables | — | 1.1.3 |
| ArgTools | 1.2.0 | 1.2.0 |
| Artifacts | 1.11.0 | 1.11.0 |
| Base64 | 1.11.0 | 1.11.0 |
| BitFlags | 0.1.12 | — |
| Bzip2_jll | — | 1.0.9+0 |
| CRC32c | 1.11.0 | — |
| Cairo_jll | — | 1.18.8+1 |
| CodeTracking | 3.0.2 | — |
| CodecZlib | 0.7.9 | — |
| ColorSchemes | 3.32.0 | 3.32.0 |
| ColorTypes | 0.12.5 | 0.12.5 |
| ColorVectorSpace | 0.11.3 | 0.11.3 |
| Colors | 0.13.4 | 0.13.4 |
| Compat | 4.18.1 | — |
| Compiler | 0.1.1 | — |
| CompilerSupportLibraries_jll | 1.5.8+0 | 1.5.8+0 |
| ConcurrentUtilities | 2.8.0 | — |
| Configurations | 0.17.8 | — |
| Contour | — | 0.6.3 |
| Crayons | 4.2.0 | — |
| DataAPI | 1.16.0 | 1.16.0 |
| DataFrames | 1.8.3 | — |
| DataStructures | 0.19.7 | 0.19.7 |
| DataValueInterfaces | 1.0.0 | — |
| Dates | 1.11.0 | 1.11.0 |
| Dbus_jll | — | 1.16.2+0 |
| DelimitedFiles | 1.9.1 | 1.9.1 |
| Distributed | 1.11.0 | — |
| DocStringExtensions | 0.9.5 | 0.9.5 |
| Downloads | 1.7.0 | 1.7.0 |
| EpollShim_jll | — | 0.0.20230411+1 |
| ExceptionUnwrapping | 0.1.12 | — |
| Expat_jll | — | 2.10.0+0 |
| ExpressionExplorer | 1.1.6 | — |
| ExproniconLite | 0.10.16 | — |
| FFMPEG | — | 0.4.6 |
| FFMPEG_jll | — | 9.0.2+0 |
| FileWatching | 1.11.0 | 1.11.0 |
| FixedPointNumbers | 0.8.6 | 0.8.6 |
| Fontconfig_jll | — | 2.18.4+0 |
| Format | — | 1.3.7 |
| FreeType2_jll | — | 2.15.0+0 |
| FriBidi_jll | — | 1.0.19+0 |
| Future | 1.11.0 | — |
| GLFW_jll | — | 3.5.1+0 |
| GR | — | 0.73.27 |
| GR_jll | — | 0.73.27+0 |
| GettextRuntime_jll | — | 0.22.4+0 |
| Ghostscript_jll | — | 9.55.1+0 |
| Glib_jll | — | 2.90.1+0 |
| GracefulPkg | 2.4.3 | — |
| Graphite2_jll | — | 1.3.16+0 |
| HTTP | 1.11.1 | — |
| HarfBuzz_jll | — | 100.15001.0+0 |
| HashArrayMappedTries | 0.2.0 | — |
| Hyperscript | 0.0.5 | — |
| HypertextLiteral | 1.0.0 | — |
| IOCapture | 1.0.0 | — |
| InlineStrings | 2.0.1 | — |
| InteractiveUtils | 1.11.0 | 1.11.0 |
| InvertedIndices | 1.3.1 | — |
| IrrationalConstants | — | 0.2.7 |
| IteratorInterfaceExtensions | 1.0.0 | — |
| JLFzf | — | 0.1.11 |
| JLLWrappers | 1.8.0 | 1.8.0 |
| JSON | 1.13.4 | 1.13.4 |
| JpegTurbo_jll | — | 3.2.1+0 |
| JuliaInterpreter | 0.12.4 | — |
| JuliaSyntaxHighlighting | 1.13.0 | 1.13.0 |
| LAME_jll | — | 3.100.3+0 |
| LERC_jll | — | 4.3.0+0 |
| LLVMOpenMP_jll | — | 23.1.1+0 |
| LRUCache | 1.6.2 | — |
| LaTeXStrings | 1.4.1 | 1.4.1 |
| Latexify | — | 0.16.12 |
| LazilyInitializedFields | 1.3.0 | — |
| LazyJLLWrappers | — | 1.2.7 |
| LibCURL | 1.0.0 | 1.0.0 |
| LibCURL_jll | 8.24.0+0 | 8.24.0+0 |
| LibGit2 | 1.11.0 | 1.11.0 |
| LibGit2_jll | 1.9.7+0 | 1.9.7+0 |
| LibSSH2_jll | 1.11.104+0 | 1.11.104+0 |
| Libdl | 1.11.0 | 1.11.0 |
| Libffi_jll | — | 3.4.7+0 |
| Libglvnd_jll | — | 1.7.1+1 |
| Libiconv_jll | — | 1.18.1 |
| Libmount_jll | — | 2.42.4+0 |
| Libtiff_jll | — | 4.7.3+0 |
| Libuuid_jll | — | 2.42.4+0 |
| LinearAlgebra | 1.14.0 | 1.14.0 |
| LogExpFunctions | — | 0.3.29 |
| Logging | 1.11.0 | 1.11.0 |
| LoggingExtras | 1.3.0 | — |
| LoweredCodeUtils | 3.10.3 | — |
| MIMEs | 1.1.0 | — |
| MacroTools | — | 0.5.16 |
| Malt | 1.5.0 | — |
| Markdown | 1.11.0 | 1.11.0 |
| MbedTLS | 1.2.0 | — |
| MbedTLS_jll | 2.28.1010+0 | — |
| Measures | — | 0.3.3 |
| Missings | 1.2.1 | 1.2.1 |
| Mmap | 1.11.0 | 1.11.0 |
| MozillaCACerts_jll | 2026.12.3 | 2026.12.03 |
| MsgPack | 1.3.1 | — |
| NaNMath | — | 1.1.5 |
| NetworkOptions | 1.3.0 | 1.3.0 |
| Ogg_jll | — | 1.3.6+0 |
| OpenBLAS_jll | 0.3.34+1 | 0.3.34+1 |
| OpenLibm_jll | — | 0.8.8+0 |
| OpenSSL | 1.12.0 | — |
| OpenSSL_jll | 3.5.10+0 | 3.5.10+0 |
| Opus_jll | — | 1.6.1+0 |
| OrderedCollections | 1.8.2 | 1.8.2 |
| PCRE2_jll | 10.49.1+0 | 10.49.1+0 |
| Pango_jll | — | 1.58.2+0 |
| Parameters | 0.12.3 | — |
| Parsers | 2.8.11 | 2.8.11 |
| Pixman_jll | — | 0.46.4+0 |
| Pkg | 1.14.0 | 1.14.0 |
| PlotThemes | — | 3.3.0 |
| PlotUtils | — | 1.5.1 |
| PlotlyBase | 0.8.23 | — |
| Plots | — | 1.41.10 |
| Pluto | 1.1.0 | — |
| PlutoDependencyExplorer | 1.2.2 | — |
| PlutoPlotly | 0.6.6 | — |
| PlutoUI | 0.7.84 | — |
| PooledArrays | 1.4.3 | — |
| PrecompileSignatures | 3.0.3 | — |
| PrecompileTools | 1.3.4 | 1.4.0 |
| Preferences | 1.6.1 | 1.6.1 |
| PrettyTables | 3.5.1 | — |
| Printf | 1.11.0 | 1.11.0 |
| PtrArrays | — | 1.4.0 |
| Qt6Base_jll | — | 6.10.2+2 |
| Qt6Declarative_jll | — | 6.10.2+2 |
| Qt6ShaderTools_jll | — | 6.10.2+1 |
| Qt6Svg_jll | — | 6.10.2+0 |
| Qt6Wayland_jll | — | 6.10.2+1 |
| REPL | 1.11.0 | 1.11.0 |
| Random | 1.11.0 | 1.11.0 |
| RecipesBase | — | 1.4.0 |
| RecipesPipeline | — | 0.6.12 |
| Reexport | 1.2.2 | 1.2.2 |
| RegistryInstances | 0.1.0 | — |
| RelocatableFolders | 1.0.1 | 1.0.1 |
| Requires | 1.3.1 | 1.3.1 |
| Revise | 3.18.0 | — |
| SHA | 1.13.0 | 1.13.0 |
| ScopedValues | 1.6.2 | — |
| Scratch | 1.3.0 | 1.3.0 |
| SentinelArrays | 1.4.11 | — |
| Serialization | 1.11.0 | 1.11.0 |
| Showoff | — | 1.1.1 |
| SimpleBufferStream | 1.2.0 | — |
| Sockets | 1.11.0 | 1.11.0 |
| SortingAlgorithms | 1.2.3 | 1.2.3 |
| SparseArrays | — | 1.14.0 |
| Statistics | 1.11.5 | 1.11.5 |
| StatsAPI | — | 1.8.0 |
| StatsBase | — | 0.34.13 |
| StringManipulation | 0.6.1 | — |
| StructUtils | 2.12.1 | 2.12.1 |
| StyledStrings | 1.13.0 | 1.13.0 |
| SuiteSparse_jll | — | 7.14.0+1 |
| TOML | 1.0.3 | 1.0.3 |
| TableTraits | 1.0.1 | — |
| Tables | 1.14.0 | — |
| Tar | 1.10.0 | 1.10.0 |
| TensorCore | 0.1.1 | 0.1.1 |
| Test | 1.11.0 | 1.11.0 |
| TranscodingStreams | 0.11.3 | — |
| Tricks | 0.1.13 | — |
| URIs | 1.7.3 | — |
| UUIDs | 1.11.0 | 1.11.0 |
| UnPack | 1.0.2 | — |
| Unicode | 1.11.0 | 1.11.0 |
| UnicodeFun | — | 0.4.1 |
| Unzip | — | 0.2.0 |
| Vulkan_Loader_jll | — | 1.3.243+0 |
| Wayland_jll | — | 1.24.0+0 |
| XZ_jll | — | 5.8.4+0 |
| Xorg_libICE_jll | — | 1.1.2+0 |
| Xorg_libSM_jll | — | 1.2.6+0 |
| Xorg_libX11_jll | — | 1.8.14+0 |
| Xorg_libXau_jll | — | 1.0.13+0 |
| Xorg_libXcursor_jll | — | 1.2.4+0 |
| Xorg_libXdmcp_jll | — | 1.1.6+0 |
| Xorg_libXext_jll | — | 1.3.8+0 |
| Xorg_libXfixes_jll | — | 6.0.2+0 |
| Xorg_libXi_jll | — | 1.8.5+0 |
| Xorg_libXinerama_jll | — | 1.1.7+0 |
| Xorg_libXrandr_jll | — | 1.5.6+0 |
| Xorg_libXrender_jll | — | 0.9.13+0 |
| Xorg_libpciaccess_jll | — | 0.19.0+0 |
| Xorg_libxcb_jll | — | 1.17.1+0 |
| Xorg_libxkbfile_jll | — | 1.2.0+0 |
| Xorg_xcb_util_cursor_jll | — | 0.1.6+0 |
| Xorg_xcb_util_image_jll | — | 0.4.1+0 |
| Xorg_xcb_util_jll | — | 0.4.1+0 |
| Xorg_xcb_util_keysyms_jll | — | 0.4.1+0 |
| Xorg_xcb_util_renderutil_jll | — | 0.3.10+0 |
| Xorg_xcb_util_wm_jll | — | 0.4.2+0 |
| Xorg_xkbcomp_jll | — | 1.5.0+0 |
| Xorg_xkeyboard_config_jll | — | 2.48.0+0 |
| Xorg_xtrans_jll | — | 1.6.0+0 |
| Zlib_jll | 1.3.2+0 | 1.3.2+0 |
| Zstd_jll | 1.6.0+1 | 1.6.0+1 |
| eudev_jll | — | 3.2.14+0 |
| fzf_jll | — | 0.61.1+0 |
| libaom_jll | — | 3.15.3+0 |
| libass_jll | — | 0.17.5+0 |
| libblastrampoline_jll | 5.16.0+0 | 5.16.0+0 |
| libdecor_jll | — | 0.2.2+0 |
| libdrm_jll | — | 2.4.134+0 |
| libevdev_jll | — | 1.13.4+0 |
| libfdk_aac_jll | — | 2.0.4+0 |
| libinput_jll | — | 1.28.1+0 |
| libpicosat_jll | 965.0.3+0 | 965.0.3+0 |
| libpng_jll | — | 1.6.59+1 |
| libva_jll | — | 2.24.1+0 |
| libvorbis_jll | — | 1.3.8+0 |
| mtdev_jll | — | 1.1.7+0 |
| nghttp2_jll | 1.70.0+0 | 1.70.0+0 |
| p7zip_jll | 17.8.5+0 | 17.8.5+0 |
| x264_jll | — | 10164.0.1+0 |
| x265_jll | — | 4.1.0+0 |
| xkbcommon_jll | — | 1.13.0+0 |
