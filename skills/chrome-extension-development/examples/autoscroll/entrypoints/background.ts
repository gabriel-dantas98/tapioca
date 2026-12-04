import { browser } from "wxt/browser";

export default defineBackground(() => {
  browser.runtime.onMessage.addListener((message, sender) => {
    if (sender.url !== browser.runtime.getURL("/popup.html")) return;
    if (!["start", "pause", "speed"].includes(message?.action)) return;
    if (!Number.isInteger(message.speed) || message.speed < 1 || message.speed > 10) return;

    return (async () => {
      const tabs = await browser.tabs.query({ url: "http://127.0.0.1/fixture" });
      if (tabs.length !== 1 || tabs[0].id === undefined) {
        throw new Error("Open exactly one local autoscroll fixture.");
      }
      await browser.tabs.sendMessage(tabs[0].id, message);
      return { ok: true };
    })();
  });
});
