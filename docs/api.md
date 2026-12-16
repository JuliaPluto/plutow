# Pluto loader API

Use [one module tag](../README.md#open-welcome) loading `./pluto.js`. The loader prepares a Julia distribution, installs its page, starts Julia and waits for Pluto’s server and editor. It owns the page’s base URL, body and request routing. Omit the separate `juliaw.js` tag.

| Attribute | Effect |
| --- | --- |
| `data-distribution` | Select `pluto-welcome` (default) or `pluto-plants` from the notebook catalogue. |
| `data-mirror` | Choose a configured [mirror](hosting.md#choose-a-mirror). |
| `data-scope` | The worker defaults to the directory containing the loader. Explicitly use `/` for an origin-root worker. |
| `data-assets` | `online` permits runtime downloads. `cache-only` fails on missing assets. |
| `data-package-server` | Resolve a package proxy URL relative to the page and enable package requests. For example, set `data-package-server="/julia-pkg/"` with a compatible trusted proxy. Without it, Julia starts in offline package mode. |

The loader calls `prepareDistribution` to check the pin and browser capabilities. The service worker exposes verified files under `_juliaw/assets/`. The page uses this directory as its base and loads static assets from it. The Julia worker also checks its image inputs. The adapter routes selected editor requests and WebSockets to the virtual listener using [server protocol 1](https://github.com/JuliaWASM/ts/blob/main/packages/juliaw/PROTOCOL.md#server-protocol-1). The guest listener never binds a machine port.

In a later module, await `window.pluto` for `{ session, assets }`. The URL fragments `#pluto-welcome` and `#pluto-plants` override the tag on load. The Notebooks menu sets the fragment and reloads. The loader waits for a server readiness line with the expected port and then for an editor cell. Waiting for the editor alone does not guarantee every cell has finished.

```js
const { session, assets } = await window.pluto
console.log(await session.fs.status())
console.log(await assets.offlineStatus())
```

See [loader source](../browser/pluto.js), the [Julia session API](https://github.com/JuliaWASM/ts/blob/main/docs/api.md) and [offline instructions](offline.md). Package availability depends on your proxy and saved depot. Native libraries and external programs require compatible builds or alternatives.

The Welcome notebook’s package installation example requires a Julia package service. The worker allows GET and HEAD under the configured prefix. The distribution mirror supplies runtime files separately. The browser build has no general-purpose native binaries, external processes or arbitrary network sockets. [Security and deployment](security.md)
