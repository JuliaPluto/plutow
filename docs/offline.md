# Save a notebook for offline use

1. Open the notebook at its directory URL while online. Let the cells finish.
2. Select **Notebooks → Save for offline use** for each notebook you need. Wait for **Ready offline**. To inspect the saved files, run `await (await window.pluto).assets.offlineStatus()` in the browser console and check for `complete: true`.
3. Choose **Download home (.tar)** to back up work you care about. If you see a storage warning, download the home before leaving.
4. Disconnect and reload normally. Check that the notebook opens and runs. An edited Welcome cell should retain its new code when the home is writable.

To save from code, use `await (await window.pluto).assets.saveOffline()` while connected. Check `missing` in the status result if the browser runs out of storage. Set `data-assets="cache-only"` to prevent mirror fallback.

The two distributions share identical objects by hash. The service worker saves the page shell and the selected distribution. The default shell includes the directory URL, `pluto.js` and the Julia kit files. Add any extra public page files to `shell` in `juliaw-site.js` and change `shellRevision` when they change. Save again after [updates](hosting.md). Browser storage can be evicted.

Julia starts a fresh session on reload. Pluto requests a shared IndexedDB home named `pluto-home` for notebook files and installed packages. The loader requests manual commits and asks the worker to flush a writable home before delivering each WebSocket message. At idle, use `await (await window.pluto).session.fs.flush()` to request a commit. If writing fails, keep the page open and export your home.

Only one tab can write the home at a time. Use `await (await window.pluto).session.fs.exportHome()` for tar bytes. Confirming **Clear home…** terminates the session, deletes that store and reloads the page. Back up first. [API](api.md) · [Security](security.md)
