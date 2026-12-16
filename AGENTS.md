# Working on browser notebooks

Start at the repository root with Node 24. [Install or link the matching kit](docs/contributing.md). Use a separate [JuliaWASM/ts](https://github.com/JuliaWASM/ts) checkout for generic sessions, transport, descriptor validation and mirror tooling.

## Find the change and its check

| Area | Entry points | Focused check |
| --- | --- | --- |
| Generated site and pin selection | `tools/site.mjs`, `browser/juliaw-site.js`, `distributions/catalogue.json` | `node tools/check.mjs` generates a temporary site and checks shell files, frontend hashes, pins and approvals. |
| Page, editor and routing | `browser/pluto.js`, `frontend/`, `examples/` | `node --check browser/pluto.js`, then the browser fixture |
| Julia image, notebook, server | `recipe/image.sh`, `recipe/inputs/`, `recipe/locked/`, `recipe/server/` | [Package the notebooks](docs/distributions.md#package-the-notebooks) with `tools/build.sh`, verify and compare both descriptors |
| Package contents | `package.json`, `NOTICE.md`, `tools/privacy-check.py` | `npm pack --ignore-scripts` then `python3 tools/privacy-check.py *.tgz` |

Set `TS` to the matching kit checkout, `STAGE` to the parent of both staged notebook directories, and `JULIAW_PLAYWRIGHT` to the Playwright module entry for Chromium. Use one [browser fixture](docs/contributing.md#browser-fixture) while editing.

```sh
node tools/browser.mjs --ts "$TS" --stage "$STAGE" --chromium "$CHROMIUM" --notebook welcome
```

Welcome must rerun an edit from 2 to 42 and retain it offline. Use `--notebook plants` for two plot traces changing from day 4 to 6. Before release, cover both notebooks in Chromium and Firefox, including cold bytes per origin and disconnected reload.

## Release invariants

- Keep the notebook paths, shared home, image-keyed depot seed, port 1234, server readiness line and editor routes aligned. A ready editor can still have running cells.
- Use producer 0.2.0 for the recorded pins. Review descriptor bytes, frontend assets, notices, pins, catalogue and approvals together. Keep image files, generated sites and archives out of Git.
- Preserve both kit dependencies. Retain source and frontend licences in the package, generated site and staged notice page. Check `licenses/assets.json` against both descriptors with `node tools/check.mjs "$STAGE"`. Update the shell list and revision with site changes. Keep README links usable outside the checkout.
- [Deploy the Worker before notebook upload](docs/contributing.md#package-and-mirror). Verify the hosted pins before announcing availability. Keep [security guidance](docs/security.md) linked from the README.
