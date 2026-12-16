# Notices and sources

The [browser adapter, starter pages, server and recipes](https://github.com/JuliaPluto/plutow) ship as part of the 0.1.0 preview. Copyright © 2026 Panagiotis Georgakopoulos and contributors. See [LICENSE.md](LICENSE.md). The notebook examples and server use the 2026-12-16 starter sources. Keep the following files with copies of this package and the site it generates.

## Copied source and artwork

The [source licence file](licenses/sources.txt) includes the copyright and permission texts from the trees pinned in the image manifest.

| Material | Source | Licence |
| --- | --- | --- |
| Editor HTML, inline Pluto logos, favicons, editor bundles and patch | [Pluto.jl 1.1.0](https://github.com/JuliaPluto/Pluto.jl/tree/v1.1.0) | MIT |
| Loopback adaptation | [MbedTLS.jl 1.2.0](https://github.com/JuliaLang/MbedTLS.jl/tree/v1.2.0) | MIT |
| Registry archive adaptation | [RegistryInstances.jl 0.1.0](https://github.com/JuliaRegistries/RegistryInstances.jl/tree/v0.1.0) | MIT |
| Local plotting imports | [PlutoPlotly.jl 0.6.6](https://github.com/JuliaPluto/PlutoPlotly.jl/tree/v0.6.6) | Unlicense |
| Julia code in the server and notebook project recipe | [Julia 1.14.0-beta2 at 9eceee8f8f](https://github.com/pankgeorg/julia/tree/9eceee8f8fdeb61f3dc6cb905e7703e265bc8022) | MIT |

## Distribution files

The [asset inventory](licenses/assets.json) maps each external file to its SHA-256 and primary component. The distribution descriptors also pin the three local shell files and the assembled notice page. The npm package carries the notices and inventory. The mirror supplies the editor, plotting modules and Julia image.

- [Editor notices](licenses/editor.txt) cover Pluto’s offline editor dependencies, including CodeMirror, MathJax, Firebase, Ionicons, BinderHub artwork, JuliaMono, Vollkorn, Alegreya Sans, Lato and Roboto Mono. The font entries include the copyright and licence data embedded in each font file. The editor uses local fonts and a modified output renderer. The bundled vmsg 0.4.0 JavaScript is under CC0. The optional encoder binary is excluded. Audio recording is unavailable.
- [Plotting notices](licenses/plots.txt) cover Plotly.js 2.34.0, the guest artifacts, Lodash and the associated dependency notices. Module references identify specific webpack modules. The supplementary production dependency list includes packages that may be absent from the bundle. Where the source identifies only a project and licence, the notice credits that project’s authors collectively.
- Open **Notebooks → Licence notices** for the distribution’s `THIRD-PARTY-NOTICES.html`. Preserve this file with both images, including its runtime, Julia package and graphics notices.

The site generator includes the installed [Julia browser kit](https://github.com/JuliaWASM/ts) licence and notice as `KIT-LICENSE.md` and `KIT-NOTICE.md`. The 0.2.0 kit uses the [WASI host at 96ed334](https://github.com/pankgeorg/julia-wasi-host/tree/96ed33484389f603e2a3dc02f9bd06860627a6d0). Keep `host/LICENSE.md` and `host/HOST.json` in the generated site.
