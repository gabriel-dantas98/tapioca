import { defineConfig } from "wxt";

export default defineConfig({
  manifestVersion: 3,
  webExt: {
    disabled: false,
    binaries: process.env.CHROMIUM_PATH ? { chrome: process.env.CHROMIUM_PATH } : undefined,
  },
  manifest: {
    name: "Tapioca autoscroll fixture",
    host_permissions: ["http://127.0.0.1/*"],
  },
});
