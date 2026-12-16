# Notices and sources

The adapter, startup shell, workloads and guest server are adapted from the browser Pluto starter pages assembled on 2026-12-16. Their source inputs are under `frontend/` and `recipe/` in [JuliaPluto/plutow](https://github.com/JuliaPluto/plutow). The browser kit comes from [JuliaWASM/ts](https://github.com/JuliaWASM/ts) under the MIT licence. Keep the WASI host licence included in the copied kit.

The descriptor pins the matching assembled frontend by file, including the following components.

| Files | Upstream | Licence |
| --- | --- | --- |
| Editor JavaScript, styles and icons | [Pluto.jl 1.1.0](https://github.com/JuliaPluto/Pluto.jl/tree/v1.1.0), copyright 2020–2026 the Pluto.jl authors | MIT |
| Plotting module | [Plotly.js 2.34.0](https://github.com/plotly/plotly.js/tree/v2.34.0) | MIT |
| Plotting utility module | [Lodash 4.17.21](https://github.com/lodash/lodash/tree/4.17.21) | MIT |
| Math typesetting | [MathJax 3.2.2](https://github.com/mathjax/MathJax/tree/3.2.2) | Apache-2.0 |
| Fonts | [JuliaMono 0.062](https://github.com/cormullion/juliamono/tree/0.062), [Vollkorn](https://github.com/fonsp/Vollkorn-Typeface/tree/1) | OFL-1.1 |
| Audio module | [vmsg 0.4.0](https://www.npmjs.com/package/vmsg/v/0.4.0) | CC0-1.0 |

Keep each distribution's `THIRD-PARTY-NOTICES.html` with its files. Open **Notebooks → Licence notices** for the complete assembled notices, including transitive dependencies, bundled fonts, Julia and Julia packages. The mirrored frontend bundles and image are separate from the npm package. Source adaptations in `recipe/patches/` retain the corresponding packages' licences.
