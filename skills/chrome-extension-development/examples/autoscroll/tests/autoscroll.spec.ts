import { chromium, expect, test } from "@playwright/test";
import { once } from "node:events";
import { mkdtemp, rm } from "node:fs/promises";
import { createServer } from "node:http";
import { tmpdir } from "node:os";
import { join, resolve } from "node:path";

test("popup starts and pauses scrolling and changes the speed", async () => {
  const server = createServer((req, res) => {
    if (req.url !== "/fixture") {
      res.writeHead(404).end();
      return;
    }
    res.writeHead(200, { "content-type": "text/html" });
    res.end('<!doctype html><title>Autoscroll fixture</title><link rel="icon" href="data:,"><main style="height: 30000px">Tall local page</main>');
  });
  const profile = await mkdtemp(join(tmpdir(), "tapioca-extension-"));
  try {
    server.listen(0, "127.0.0.1");
    await once(server, "listening");
    const address = server.address();
    if (!address || typeof address === "string") throw new Error("Missing fixture port");

    const extension = resolve(".output/chrome-mv3");
    const context = await chromium.launchPersistentContext(profile, {
      channel: "chromium",
      ignoreDefaultArgs: ["--disable-extensions"],
      ...(process.env.CHROMIUM_PATH ? { executablePath: process.env.CHROMIUM_PATH } : {}),
      args: [`--disable-extensions-except=${extension}`, `--load-extension=${extension}`],
    });
    try {
      const errors: string[] = [];
      context.on("weberror", (event) => errors.push(event.error().message));
      context.on("console", (message) => {
        if (message.type() === "error") errors.push(message.text());
      });
      const worker = context.serviceWorkers()[0] ?? await context.waitForEvent("serviceworker", { timeout: 5000 });
      const workerErrors = await worker.evaluateHandle(() => {
        const messages: string[] = [];
        globalThis.addEventListener("error", (error) => messages.push(error.message));
        globalThis.addEventListener("unhandledrejection", (error) => messages.push(String(error.reason)));
        return messages;
      });
      const fixture = await context.newPage();
      await fixture.goto(`http://127.0.0.1:${address.port}/fixture`);
      const popup = await context.newPage();
      await popup.goto(new URL("/popup.html", worker.url()).href);

      const position = () => fixture.evaluate(() => window.scrollY);
      async function speed(value: string) {
        await popup.getByRole("slider", { name: "Speed" }).fill(value);
        await expect(popup.getByRole("status")).toHaveText("Speed updated");
      }
      async function measure() {
        return fixture.evaluate(async () => {
          const start = window.scrollY;
          await new Promise((done) => setTimeout(done, 500));
          return window.scrollY - start;
        });
      }

      await speed("1");
      await popup.getByRole("button", { name: "Start" }).click();
      await expect(popup.getByRole("status")).toHaveText("Scrolling");
      await expect.poll(position).toBeGreaterThan(0);
      const slow = await measure();
      expect(slow).toBeGreaterThan(0);

      await speed("10");
      expect(await measure()).toBeGreaterThan(slow * 3);
      await popup.getByRole("button", { name: "Pause" }).click();
      await expect(popup.getByRole("status")).toHaveText("Paused");
      expect(await measure()).toBe(0);
      expect(await workerErrors.jsonValue()).toEqual([]);
      expect(errors).toEqual([]);
    } finally {
      await context.close();
    }
  } finally {
    server.close();
    await rm(profile, { recursive: true, force: true });
  }
});
