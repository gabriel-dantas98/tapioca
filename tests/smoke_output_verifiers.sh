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

expect_fail() {
  local script="$1" fixture="$2"
  if bash "$script" "$fixture"; then
    echo "FAIL: esperava fail em $(basename "$fixture")" >&2
    exit 1
  fi
}

expect_pass "$ROOT/scripts/check-output.sh" "$FIX/humanizer-br-pass.txt"
expect_fail "$ROOT/scripts/check-output.sh" "$FIX/humanizer-br-fail.txt"

expect_pass "$ROOT/scripts/check-aws-secrets-output.sh" "$FIX/aws-secrets-pass.txt"
expect_fail "$ROOT/scripts/check-aws-secrets-output.sh" "$FIX/aws-secrets-fail.txt"

TMP_FORBIDDEN="$(mktemp)"
trap 'rm -f "$TMP_FORBIDDEN"' EXIT
cat "$FIX/aws-secrets-pass.txt" >"$TMP_FORBIDDEN"
printf '\ntapioca secrets delete foo\n' >>"$TMP_FORBIDDEN"
expect_fail "$ROOT/scripts/check-aws-secrets-output.sh" "$TMP_FORBIDDEN"

echo "smoke_output_verifiers ok"