# Security for a Pluto page

Use a dedicated origin for trusted notebooks over HTTPS or loopback HTTP. Cell output can run JavaScript with access to that origin. Keep the generated kit together under a directory clear of existing service worker control. The loader installs a base URL, replaces the page body and routes the page’s fetch and WebSocket calls. Run only notebook code and frontend assets you trust.

Review the [distribution and pin](distributions.md) together. The terminal example’s Content Security Policy (CSP) can block Pluto’s import map, dynamic scripts and inline styles. The notebook distribution supplies executable editor assets as well as Julia. Keep personalised routes out of the public offline shell. Only enable `data-package-server` for a configured package proxy. Package downloads default to offline mode.

The [Julia kit’s header guide](https://github.com/JuliaWASM/ts/blob/main/docs/security.md) explains the worker and mirror requirements. Test your site’s policy against both examples, including cell edits, plot interactions and offline reload. No production CSP is specified here.

[Site setup](hosting.md) · [Storage and backups](offline.md)
