# Run Pluto notebooks in the browser

`@plutojl/pluto` opens a reactive Julia notebook in a web page. The editor runs in the page and Pluto’s Julia server runs as WebAssembly in a browser worker. Edit a cell and the cells that depend on it run again.

**Preview** · Both notebooks run against a local mirror. Both entries are marked `available` in the notebook kit. A hosted site needs a mirror serving the [reviewed pins](https://github.com/JuliaPluto/plutow/blob/main/distributions/catalogue.json). [Security before deployment](https://github.com/JuliaPluto/plutow/blob/main/docs/security.md)

## Open Welcome

Use desktop Chromium or Firefox with WebAssembly JSPI, Memory64 and Table64. We recommend at least 8 GB of RAM. On a first Chromium visit, expect about **987 MB** from the mirror for Welcome or **990 MB** for Plant growth. Audio recording is unavailable. Use a dedicated origin for trusted notebooks. Cell output can run JavaScript on that origin.

Use Node 24 and Python 3. From this checkout with [the two dependencies installed](https://github.com/JuliaPluto/plutow/blob/main/docs/contributing.md), create a new directory and copy the example.

```sh
mkdir -p public
node tools/site.mjs public/demo
cp examples/welcome.html public/demo/index.html
```

Use a [local mirror](https://github.com/JuliaPluto/plutow/blob/main/docs/hosting.md#start-a-mirror-on-loopback) or a [verified hosted mirror](https://github.com/JuliaPluto/plutow/blob/main/docs/hosting.md#choose-a-mirror). Set `defaultMirror` in `public/demo/juliaw-site.js` to its URL, then serve the page.

```sh
python3 -m http.server 8000 --bind 127.0.0.1 --directory public
```

Open [http://127.0.0.1:8000/demo/](http://127.0.0.1:8000/demo/). Find `1 + 1`, change it to `6 * 7` and press **Shift+Enter**. Expect **42**.

## Choose a notebook

Use one tag per page. The loader replaces the page body. Welcome starts with this tag.

```html
<script type="module" src="./pluto.js" data-distribution="pluto-welcome"></script>
```

| `data-distribution` | What to try |
| --- | --- |
| `pluto-welcome` (default) | Try the 17-cell tutorial with linear algebra. Edit the arithmetic cell or move the slider to change a row of Pascal’s triangle. |
| `pluto-plants` | In this 10-cell example, move **Last day** from 4 to 6. The table and two plot traces update. |

In the **Notebooks** menu, choose **Open Plant growth** to switch and reload. To start there directly, replace the script tag with this one.

```html
<script type="module" src="./pluto.js" data-distribution="pluto-plants"></script>
```

The two images use Julia 1.14.0-beta2 and Pluto 1.1.0. Both include DataFrames 1.8.3, PlutoUI 0.7.84, PlutoPlotly 0.6.6 and Revise 3.18.0. [Package versions](https://github.com/JuliaPluto/plutow/blob/main/docs/packages.md) · [Recipes and sizes](https://github.com/JuliaPluto/plutow/blob/main/docs/distributions.md)

## How the notebooks run

The build pairs the `juliaw-1.14` Julia port (`9eceee8f8f`) with the JavaScript WASI host (`96ed334`). The image tool builds a seed, lowered methods, kernel, compiler, Base, standard libraries and project packages. Each notebook recipe selects a starting file, server settings and the matching editor files. The loader connects the editor to the server inside the tab.

## Use Pluto on your site

- [Put the notebook on a site or change mirrors](https://github.com/JuliaPluto/plutow/blob/main/docs/hosting.md) · [Loader API](https://github.com/JuliaPluto/plutow/blob/main/docs/api.md)
- [Save offline and back up your files](https://github.com/JuliaPluto/plutow/blob/main/docs/offline.md) · [Contribute and test](https://github.com/JuliaPluto/plutow/blob/main/docs/contributing.md)
- For a terminal instead, use [JuliaWASM/ts](https://github.com/JuliaWASM/ts) with `julia-repl`. Allow about 720 MB to the first prompt.

The package uses the MIT licence. Use **Notebooks → Licence notices**. Keep the [licences and third-party notices](https://github.com/JuliaPluto/plutow/blob/main/NOTICE.md) that accompany the frontend, notebooks and Julia distribution.
