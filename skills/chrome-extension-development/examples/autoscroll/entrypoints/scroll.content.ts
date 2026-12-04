import { browser } from "wxt/browser";

export default defineContentScript({
  matches: ["http://127.0.0.1/fixture"],
  main(ctx) {
    let timer: ReturnType<typeof setInterval> | undefined;
    let speed = 3;

    function pause() {
      clearInterval(timer);
      timer = undefined;
    }

    browser.runtime.onMessage.addListener((message, sender) => {
      if (sender.id !== browser.runtime.id) return;
      if (message.action === "pause") pause();
      if (message.action === "start" || message.action === "speed") speed = message.speed;
      if (message.action === "start" && timer === undefined) {
        timer = setInterval(() => window.scrollBy(0, speed), 25);
      }
    });
    ctx.onInvalidated(pause);
  },
});
