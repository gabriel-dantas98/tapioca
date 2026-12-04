import { defineConfig } from "wxt";

export default defineConfig({
  manifestVersion: 3,
  webExt: { disabled: false },
  manifest: {
    name: "Tapioca autoscroll fixture",
    host_permissions: ["http://127.0.0.1/*"],
  },
});
