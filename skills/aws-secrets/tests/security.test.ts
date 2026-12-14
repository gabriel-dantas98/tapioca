import { describe, expect, it } from "vitest";

import {
  compareSessionToken,
  isLoopbackHostHeader,
  isLoopbackOriginHeader,
} from "../src/server/security.js";

describe("compareSessionToken", () => {
  const expected = "a".repeat(64);

  it("accepts an exact match", () => {
    expect(compareSessionToken(expected, expected)).toBe(true);
  });

  it("rejects missing or wrong tokens without throwing", () => {
    expect(compareSessionToken(undefined, expected)).toBe(false);
    expect(compareSessionToken("", expected)).toBe(false);
    expect(compareSessionToken("b".repeat(64), expected)).toBe(false);
    expect(compareSessionToken(expected.slice(0, -1), expected)).toBe(false);
    expect(compareSessionToken(`${expected}x`, expected)).toBe(false);
  });

  it("rejects empty actual even when expected is empty", () => {
    expect(compareSessionToken("", "")).toBe(false);
    expect(compareSessionToken("x", "")).toBe(false);
  });
});

describe("loopback header guards", () => {
  it("accepts only 127.0.0.1 host values", () => {
    expect(isLoopbackHostHeader("127.0.0.1:54321")).toBe(true);
    expect(isLoopbackHostHeader("127.0.0.1")).toBe(true);
    expect(isLoopbackHostHeader(undefined)).toBe(false);
    expect(isLoopbackHostHeader("localhost:54321")).toBe(false);
    expect(isLoopbackHostHeader("localhost")).toBe(false);
    expect(isLoopbackHostHeader("evil.localhost")).toBe(false);
    expect(isLoopbackHostHeader("evil.localhost:54321")).toBe(false);
    expect(isLoopbackHostHeader("localhost.evil.com")).toBe(false);
    expect(isLoopbackHostHeader("[::1]:54321")).toBe(false);
    expect(isLoopbackHostHeader("attacker.example")).toBe(false);
  });

  it("allows missing origin or 127.0.0.1 only", () => {
    expect(isLoopbackOriginHeader(undefined)).toBe(true);
    expect(isLoopbackOriginHeader("http://127.0.0.1:54321")).toBe(true);
    expect(isLoopbackOriginHeader("")).toBe(false);
    expect(isLoopbackOriginHeader("http://localhost:54321")).toBe(false);
    expect(isLoopbackOriginHeader("https://127.0.0.1:54321")).toBe(false);
    expect(isLoopbackOriginHeader("https://evil.example")).toBe(false);
  });
});
