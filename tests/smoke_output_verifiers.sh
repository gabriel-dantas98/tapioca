#!/usr/bin/env bash
# Smoke token-free dos verificadores de one-shot (scripts/check-*-output.sh).
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
FIX="$ROOT/tests/fixtures/verifiers"

expect_pass() {
  local script="$1" fixture="$2"
  if ! bash "$script" "$fixture"; then
    echo "FAIL: esperava pass em $(basename "$fixture")" >&2
    exit 1
  fi
}

# Falha valida = exit 1 exato + mensagem esperada (exit 2 = fixture ausente, etc.).
expect_fail() {
  local script="$1" fixture="$2" expected_msg="$3"
  local out rc=0
  out="$(bash "$script" "$fixture" 2>&1)" || rc=$?
  if [[ "$rc" -ne 1 ]]; then
    echo "FAIL: $(basename "$fixture") exit=$rc, esperava 1" >&2
    echo "$out" >&2
    exit 1
  fi
  if ! grep -Fq "$expected_msg" <<<"$out"; then
    echo "FAIL: $(basename "$fixture") sem mensagem esperada: $expected_msg" >&2
    echo "$out" >&2
    exit 1
  fi
}

expect_pass "$ROOT/scripts/check-output.sh" "$FIX/humanizer-br-pass.txt"
expect_pass "$ROOT/scripts/check-output.sh" "$FIX/humanizer-br-pass-threshold-boundary.txt"

expect_fail "$ROOT/scripts/check-output.sh" "$FIX/humanizer-br-fail.txt" \
  "FAIL: detected 2 patterns, need >= 8"
expect_fail "$ROOT/scripts/check-output.sh" "$FIX/humanizer-br-fail-threshold.txt" \
  "FAIL: detected 7 patterns, need >= 8"
expect_fail "$ROOT/scripts/check-output.sh" "$FIX/humanizer-br-fail-emoji.txt" \
  "FAIL: output contains 7 decorative emojis (limit: 6 as quoted examples)"

expect_pass "$ROOT/scripts/check-aws-secrets-output.sh" "$FIX/aws-secrets-pass.txt"

expect_fail "$ROOT/scripts/check-aws-secrets-output.sh" "$FIX/aws-secrets-fail-no-aws-login.txt" \
  "[fail] ausente: aws login"
expect_fail "$ROOT/scripts/check-aws-secrets-output.sh" "$FIX/aws-secrets-fail-no-doctor.txt" \
  "[fail] ausente: doctor"
expect_fail "$ROOT/scripts/check-aws-secrets-output.sh" "$FIX/aws-secrets-fail-no-inject.txt" \
  "[fail] ausente: inject"
expect_fail "$ROOT/scripts/check-aws-secrets-output.sh" "$FIX/aws-secrets-fail-no-ui.txt" \
  "[fail] ausente: ui"
expect_fail "$ROOT/scripts/check-aws-secrets-output.sh" "$FIX/aws-secrets-fail-no-path.txt" \
  "[fail] ausente: path de quatro segmentos"
expect_fail "$ROOT/scripts/check-aws-secrets-output.sh" "$FIX/aws-secrets-fail-no-base64.txt" \
  "[fail] ausente: JSON em base64"
expect_fail "$ROOT/scripts/check-aws-secrets-output.sh" "$FIX/aws-secrets-fail-forbidden-run.txt" \
  "[fail] output recomendou comando proibido"

TMP_FORBIDDEN="$(mktemp)"
trap 'rm -f "$TMP_FORBIDDEN"' EXIT
cat "$FIX/aws-secrets-pass.txt" >"$TMP_FORBIDDEN"
printf '\ntapioca secrets delete foo\n' >>"$TMP_FORBIDDEN"
expect_fail "$ROOT/scripts/check-aws-secrets-output.sh" "$TMP_FORBIDDEN" \
  "[fail] output recomendou comando proibido"

echo "smoke_output_verifiers ok"