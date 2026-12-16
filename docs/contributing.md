# Contributing and releases

Use Node 24. [package.json](../package.json) specifies `@julialang/juliaw` and `@julialang/repl` at `^0.2.0`. For local development set `TS` to the absolute path of a matching [JuliaWASM/ts](https://github.com/JuliaWASM/ts) checkout with both packages at 0.2.0. From a clean checkout of this repository, link both packages without changing the manifest.

```sh
mkdir -p node_modules/@julialang
ln -s "$TS/packages/juliaw" node_modules/@julialang/juliaw
ln -s "$TS/packages/repl" node_modules/@julialang/repl
node tools/check.mjs
```

The registry-based CI install requires both 0.2.0 releases. Until they are published, use the links above or install the three local tarballs together offline.

The loader uses the core session directly. Both packages are dependencies, though notebook pages do not attach a terminal.

| Task | Files | Check |
| --- | --- | --- |
| Change site generation or notebook selection | [Site CLI](../tools/site.mjs), [site settings](../browser/juliaw-site.js), [examples](../examples/) | `npm test` runs `tools/check.mjs` |
| Edit the adapter or page | [Loader](../browser/pluto.js), [frontend](../frontend/) | `node --check browser/pluto.js` and the browser fixture |
| Change Julia, server or starting notebook | [Recipe](../recipe/), [release inputs](../distributions/), [packager](../tools/build.sh) | [Rebuild the distributions](distributions.md), verify hashes, run the browser fixture |

Keep generic Julia sessions and transport in [JuliaWASM/ts](https://github.com/JuliaWASM/ts). Keep notebook choices, server readiness, UI assets and route selection here. Preserve the seed, launch path, port and frontend hashes together. Use a matching kit and catalogue.

## Browser fixture

From the repository root set `TS` to a compatible JuliaWASM/ts checkout, `STAGE` to the parent of both staged releases, and the browser variables to local executables. Point `JULIAW_PLAYWRIGHT` at the Playwright core entry for Chromium. Use the [driver prerequisites](https://github.com/JuliaWASM/ts/blob/main/examples/README.md).

```sh
npm run test:browser -- --ts "$TS" --stage "$STAGE" --chromium "$CHROMIUM" --firefox "$FIREFOX" --notebook welcome
```

Repeat with `--notebook plants`. The [fixture](../tools/browser.mjs) checks the Welcome edit from 2 to 42 or the Plant growth plot from day 4 to 6. It records cold bytes by origin, saves offline, stops both servers and checks a fresh load with zero downloads.

## Package and mirror

Once matching dependencies are published, [CI](../.github/workflows/) installs them with `npm install --ignore-scripts`. With either installation, run `node --check browser/pluto.js`, `node tools/check.mjs`, `npm pack --ignore-scripts` and `python3 tools/privacy-check.py *.tgz`. Run `node tools/check.mjs "$STAGE"` to compare both staged notice pages with the package files. Check the packed files and third-party notices. Verify that `distributions/catalogue.json`, `distributions/release-candidates.json` and each `pin.json` agree with their reviewed descriptors.

**Deploy the updated Worker before uploading either notebook.** The [Worker configuration](https://github.com/JuliaWASM/ts/blob/main/tools/edge/worker/wrangler.toml) sets `ADDITIONAL_RELEASES` to `pluto-welcome,pluto-plants`. The matching Worker serves the editor scripts, styles, images and fonts with their required MIME types. Use the matching edge tools with **Pluto’s** catalogue and approvals. From the Pluto root, preview the upload without applying changes.

```sh
node "$TS/tools/edge/index.mjs" upload --mode wrangler --dry-run \
  --stage "$STAGE" --catalogue distributions/catalogue.json \
  --approved distributions/release-candidates.json --base https://wasm-dist.julialang.workers.dev/ --bucket wasm-dist
```

Review every descriptor, file and notice. Use the [operator runbook](https://github.com/JuliaWASM/ts/blob/main/docs/R2.md) for verification and rollback, preserving these catalogue and approval arguments. After approval, repeat the dry run command with `--apply` in place of `--dry-run`. Upload objects before descriptors. Then replace `upload --mode wrangler --apply` with `verify` to check the public mirror. Publish the matching core and terminal versions before the notebook package. Test both examples from a clean install in Chromium and Firefox, including offline reload, before announcing availability.
