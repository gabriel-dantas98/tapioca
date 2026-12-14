import { createHash, timingSafeEqual } from "node:crypto";

import type { FastifyInstance } from "fastify";

const LOOPBACK_HOST = /^127\.0\.0\.1(?::\d+)?$/;
const LOOPBACK_ORIGIN = /^http:\/\/127\.0\.0\.1(?::\d+)?$/;

/** Comparação em tempo constante (digest fixo) — evita vazamento de comprimento no token. */
export function compareSessionToken(actual: string | undefined, expected: string): boolean {
  if (!actual) return false;
  const actualDigest = createHash("sha256").update(actual, "utf8").digest();
  const expectedDigest = createHash("sha256").update(expected, "utf8").digest();
  return timingSafeEqual(actualDigest, expectedDigest);
}

export function isLoopbackHostHeader(value: string | undefined): boolean {
  return value !== undefined && LOOPBACK_HOST.test(value);
}

export function isLoopbackOriginHeader(value: string | undefined): boolean {
  return value === undefined || LOOPBACK_ORIGIN.test(value);
}

export function registerSecurity(app: FastifyInstance, sessionToken: string): void {
  app.addHook("onRequest", async (request, reply) => {
    if (!request.url.startsWith("/api/")) return;
    if (!compareSessionToken(request.headers["x-tapioca-session"] as string | undefined, sessionToken)) {
      await reply.code(401).send({ error: "Sessão local inválida." });
      return;
    }
    if (!isLoopbackHostHeader(request.headers.host)) {
      await reply.code(403).send({ error: "Host local inválido." });
      return;
    }
    if (!isLoopbackOriginHeader(request.headers.origin)) {
      await reply.code(403).send({ error: "Origem local inválida." });
      return;
    }
    const fetchSite = request.headers["sec-fetch-site"];
    if (fetchSite && fetchSite !== "same-origin") {
      await reply.code(403).send({ error: "Contexto de navegação inválido." });
    }
  });

  app.addHook("onSend", async (request, reply, payload) => {
    reply.header(
      "Content-Security-Policy",
      "default-src 'self'; script-src 'self'; style-src 'self'; img-src 'self' data:; connect-src 'self'; frame-ancestors 'none'; base-uri 'none'",
    );
    reply.header("X-Content-Type-Options", "nosniff");
    reply.header("Referrer-Policy", "no-referrer");
    if (request.url.startsWith("/api/")) reply.header("Cache-Control", "no-store");
    return payload;
  });
}
