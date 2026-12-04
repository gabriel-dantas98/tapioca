import { browser } from "wxt/browser";

const speed = document.querySelector<HTMLInputElement>("#speed")!;
const status = document.querySelector<HTMLElement>("[role=status]")!;

async function send(action: "start" | "pause" | "speed") {
  try {
    const response = await browser.runtime.sendMessage({ action, speed: speed.valueAsNumber });
    if (!response?.ok) throw new Error("No response from the extension.");
    status.textContent = { start: "Scrolling", pause: "Paused", speed: "Speed updated" }[action];
  } catch (error) {
    status.textContent = error instanceof Error ? error.message : String(error);
  }
}

document.querySelector("#start")!.addEventListener("click", () => void send("start"));
document.querySelector("#pause")!.addEventListener("click", () => void send("pause"));
speed.addEventListener("change", () => void send("speed"));
