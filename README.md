# Pluto in a browser tab

`@plutojl/pluto` starts Julia and Pluto's notebook server in a dedicated worker. Visitors can edit cells, press **Shift+Enter** and see dependent outputs update. The editor connects to the worker in the same tab.

## Choose a distribution

Install the notebook kit with Node 24 and create a fresh directory in your site.

```sh
npm install @plutojl/pluto
npx pluto-site lab
```

Save one of these tags as `lab/index.html`. Use a standalone page. The loader owns the body, document base, fetch and WebSocket routing. Serve the directory at `/lab/` over HTTPS or loopback HTTP, with JavaScript MIME types for `.js` and `.mjs`. On a cold Chromium visit, Welcome downloads about 987 MB from the mirror and Plant growth about 990 MB.

**Welcome** opens a 17-cell Julia tutorial with a slider and linear algebra. This is the default.

```html
<script type="module" src="./pluto.js" data-distribution="pluto-welcome"></script>
```

**Plant growth** opens a 10-cell DataFrames notebook. Move the slider to update two Plotly traces.

```html
<script type="module" src="./pluto.js" data-distribution="pluto-plants"></script>
```

For the **Julia REPL**, use the separate [Julia browser kit](https://github.com/JuliaWASM/ts#choose-a-distribution) and its terminal adapter. The default `julia-repl` session takes about 720 MB to the first prompt.

```html
<script type="module" src="./juliaw.js" data-distribution="julia-repl"></script>
```

## Using the notebook

Use a recent desktop Chromium or Firefox with at least 8 GB of RAM. Use an isolated site origin for trusted notebooks. Cell output can execute JavaScript with access to that origin. The terminal kit's restrictive example script policy can block the editor's import map, dynamic scripts and inline styles.

The **Notebooks** menu switches examples, exports the shared browser home, clears it with confirmation and opens licence notices. Use **Save for offline use** on each notebook you need. Wait for **Ready offline** before disconnecting. A new worker starts on reload. Saved edits persist in IndexedDB when the tab has write access. Back up files before clearing browser data.

The site uses the `wasm-dist` mirror by default. To pin your own release, edit the catalogue exported by `juliaw-site.js` and bump `shellRevision`. See [the distribution guide](https://github.com/JuliaPluto/plutow/blob/main/docs/distributions.md) for the pins, package versions, recipe, mirror requirements, package proxy, tests and offline behavior. The [example pages](https://github.com/JuliaPluto/plutow/tree/main/examples) are ready to copy as `index.html`.

MIT. Keep [third-party notices](NOTICE.md) with the distributed files.
