# Host a Pluto notebook

For a checkout use the [Welcome setup](../README.md#open-welcome). Once the package and both 0.2.0 dependencies are published, use Node 24 in an empty project with a mirror serving the notebook pins.

```sh
npm install @plutojl/pluto
mkdir -p public
node_modules/.bin/pluto-site public/demo
cat > public/demo/index.html <<'HTML'
<!doctype html>
<html lang="en">
<meta charset="utf-8">
<title>Pluto</title>
<script type="module" src="./pluto.js" data-distribution="pluto-welcome"></script>
</html>
HTML
python3 -m http.server 8000 --bind 127.0.0.1 --directory public
```

The `pluto-site` command (for example `npx pluto-site lab` after installation) creates a new directory, copies the Julia browser kit and Pluto loader, then installs the notebook catalogue as `src/catalogue.mjs`. Keep `LICENSE.md`, `NOTICE.md`, `KIT-LICENSE.md`, `KIT-NOTICE.md`, `licenses/` and `host/` in the site. Supply your own `index.html` or copy [Welcome](../examples/welcome.html) or [Plant growth](../examples/plants.html) under that name.

Serve the directory URL with JavaScript MIME types for `.js` and `.mjs`. Keep the kit, both workers and page on the same origin. Use one Pluto tag per page. For two independent entry pages, generate separate directories and put one example at each directory URL. [Security](security.md) · [Offline setup](offline.md)

## Start a mirror on loopback

For a preview before upload, use a [verified stage](distributions.md#package-the-notebooks) and the [matching kit checkout](contributing.md). Run this in the notebook repository with `TS` and `STAGE` set to absolute paths. Leave it running while you serve the page in another terminal. Copy the printed URL into `defaultMirror` in the generated `juliaw-site.js`.

```sh
node --input-type=module - "$TS" "$STAGE" <<'JS'
import { pathToFileURL } from 'node:url'
const [, , ts, stage] = process.argv
const tools = pathToFileURL(ts + '/tools/')
const { planRelease } = await import(new URL('edge/plan.mjs', tools))
const { serveMirror } = await import(new URL('serve.mjs', tools))
const plan = await planRelease({
  stage, base: 'http://127.0.0.1/',
  catalogue: 'distributions/catalogue.json',
  approved: 'distributions/release-candidates.json'
})
console.log((await serveMirror(plan)).url)
JS
```

## Choose a mirror

A `julia-distribution/1` descriptor lists the files in each release. The catalogue pins its version, URL, size and SHA-256. Changes to a starter or editor asset change the descriptor hash. The service worker checks downloads and cached bytes and discards corrupt entries. Changing the optional `v1/channels/<name>/stable.json` pointer leaves installed pins unchanged.

The configured default is `https://wasm-dist.julialang.workers.dev/`. Use it only after the [release checks](contributing.md#package-and-mirror) confirm both pins. To change the mirror for the whole site, set `defaultMirror` in the generated `juliaw-site.js` to your mirror directory URL including the trailing slash. The default `mirrors` list follows this value. To use a verified replica, add its HTTPS directory URL to `mirrors` in your generated `juliaw-site.js` and set `data-mirror` to that URL. Keep the pin unchanged.

A mirror serves descriptor bytes under `v1/releases/<name>/<version>/<descriptor-sha256>/distribution.json` and immutable files under `v1/sha256/<sha256>.<ext>` with anonymous cross-origin access. Include the editor assets, fonts, notices and notebooks. Use the [mirror runbook](https://github.com/JuliaWASM/ts/blob/main/docs/R2.md) with the [Pluto catalogue and approval inputs](contributing.md). Verify the mirror before deployment.

## Upgrade or roll back a site

Serve unversioned scripts with `Cache-Control: no-cache` for revalidation. Close tabs that use an older worker before opening a page that needs the new revision. To upgrade, regenerate the site with the reviewed release’s catalogue. Bump `shellRevision` in `juliaw-site.js`. Deploy the site as a unit and keep the previous version and its mirror objects for rollback.

To override a single pin, review the version, descriptor URL, byte length and SHA-256 in the maintainer’s `pin.json`. Copy its contents into a module named `pin.mjs` beside `juliaw-site.js`, prefixed by `export default `. Add `'pin.mjs'` to the existing `shell` list. Remove the existing `export { catalogue } from './src/catalogue.mjs';` in `juliaw-site.js` and use this code, keeping the other exports and changing `shellRevision` to a new value.

```js
import { catalogue as bundled } from './src/catalogue.mjs'
import pin from './pin.mjs'

export const catalogue = {
  ...bundled,
  [defaultDistribution]: { status: 'available', pin }
}
```

Place the declaration **after** the existing `defaultDistribution` declaration. To pin a different name, replace the computed key with that exact release name. A custom distribution also needs a compatible launcher.
