# Set up a local Chrome extension workflow

On macOS, install Node.js 22 LTS (or a newer supported LTS), npm, and Chrome before using WXT or Chrome DevTools MCP. Use the Node version supported by both packages. On Linux, Playwright may need OS libraries. Install them with the distro package manager or run `npx playwright install --with-deps chromium` where package installation is authorized. On Windows, use the project's normal dev shell and supply native absolute paths to Chrome tools.

| Tool | Use it when | Tradeoff | License |
| --- | --- | --- | --- |
| [WXT](https://github.com/wxt-dev/wxt) | Starting a TypeScript MV3 project | File-based entrypoints, generated manifest, dev browser and packaging. Existing hand-written manifests may take migration work. | MIT |
| [Extension.js](https://github.com/extension-js/extension.js) | Starting from an existing extension manifest or preferring a zero-config dev workflow | Starts a browser and supports hot updates. Verify framework and browser-specific behavior before migrating. | MIT |
| [CRXJS](https://github.com/crxjs/chrome-extension-tools) | Adding an extension to an existing Vite project | Works with a Vite config and explicit manifest. Own the browser launch and smoke-test setup. | MIT |
| [ext-reload](https://github.com/dominic-lam/ext-reload) | Evaluating reload in a dedicated existing dev profile | Optional experiment. Prefer WXT or MCP for routine work. Never attach it to a personal profile by default. | Review the upstream license before adopting |

[web-ext](https://github.com/mozilla/web-ext), the optional WXT browser runner, uses MPL-2.0. [Chrome DevTools MCP](https://github.com/ChromeDevTools/chrome-devtools-mcp) uses Apache-2.0. [Playwright](https://github.com/microsoft/playwright) uses Apache-2.0. Use the published open-source packages and keep their notices if redistributing them.

## Configure Chrome DevTools MCP in Cursor

With user approval, add this server in Cursor's project MCP configuration (`.cursor/mcp.json`). Preserve existing entries. Restart the server after changing its flags.

```json
{
  "mcpServers": {
    "chrome-devtools": {
      "command": "npx",
      "args": ["-y", "chrome-devtools-mcp@latest", "--isolated", "--categoryExtensions=true", "--no-usage-statistics"]
    }
  }
}
```

Check the tools the server actually exposes. If `install_extension`, `list_extensions`, or `reload_extension` are missing, verify the flag and avoid slim mode. If still absent, use WXT's browser for development and disposable Playwright Chromium for tests. Use the [tool reference](https://github.com/ChromeDevTools/chrome-devtools-mcp/blob/main/docs/tool-reference.md) for the current parameters. Install only the expected unpacked build directory, record its extension ID, and use that ID for reload and uninstall. If the MCP filesystem policy blocks a build path, use an approved directory or the documented file-access roots. Do not relax it for unrelated directories.

WXT and MCP may launch separate browsers. For WXT automatic loading on recent Chrome versions, use Chrome for Testing or Chromium and set `webExt.binaries.chrome` to the executable path. Leave the personal profile out of the configuration. Use the WXT session for HMR. For MCP, install the unpacked build in its own isolated session and rerun the build before an explicit reload. Verify the popup again and reload the fixture tab so the new content script is injected. Inspect the service worker and extension views using DevTools; use the browser console and Playwright events when MCP cannot inspect the target.

## Troubleshooting

- If the browser sees an old build, confirm the path contains the generated manifest. Production Chrome builds typically live under `.output/chrome-mv3`, while WXT dev builds may have a `-dev` suffix.
- A popup can be opened by its extension URL for repeatable UI tests. Also check the toolbar interaction when the feature depends on a real action gesture such as `activeTab`.
- If the content script does not load, compare the exact fixture URL against the built match pattern, reload the fixture after extension reload, and inspect the tab console.
- If a worker is idle, trigger the event under test before checking its behavior. Test state transitions across reloads and avoid assuming the MV3 worker remains alive.
- Use a separate dedicated profile for optional persistent installation. Ask first, then guide the user through loading the production build from `chrome://extensions`. Automatic dev loading and Playwright sessions use disposable profiles.
