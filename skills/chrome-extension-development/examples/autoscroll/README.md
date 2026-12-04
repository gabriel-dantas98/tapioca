# Autoscroll smoke example

From this directory, run `npm ci`, `npx playwright install chromium`, then `npm test`. The test builds the extension, serves a local HTML fixture on a random loopback port, loads the extension in a temporary Chromium profile and opens its popup by URL. It checks start, speed changes, pause, and runtime errors. Set `CHROMIUM_PATH` only if you have a compatible Chromium build that supports extension loading.

For development, point `CHROMIUM_PATH` to a Chrome for Testing or Chromium executable that permits unpacked extensions, then run `npm run dev` and use the browser launched by WXT. Stop the process when done. The extension deliberately operates only on `http://127.0.0.1/fixture`; the test provisions that route. For a manual check, serve a tall HTML page at that route, open exactly one fixture tab, then open the extension popup. The example asks for access to loopback only and needs no personal profile or Web Store account.

Run `npm run build` to generate the unpacked MV3 directory and `npm run zip` to create a local archive.
