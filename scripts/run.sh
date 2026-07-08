#!/usr/bin/env bash
# Runner for the Secably Security Check action. Maps action inputs to secably
# CLI calls, writes a job summary, emits GitHub error annotations, and exits
# non-zero if any enabled gate fails.
set -uo pipefail

URL="${INPUT_URL:?url input is required}"
FAIL_IF_EXPIRES="${INPUT_FAIL_IF_EXPIRES:-}"
MIN_GRADE="${INPUT_HEADERS_MIN_GRADE:-}"
CHECKS="${INPUT_CHECKS:-ssl,headers}"

summary="${GITHUB_STEP_SUMMARY:-/dev/stdout}"
fail=0

{
  echo "## 🛡️ Secably security check"
  echo ""
  echo "Target: \`${URL}\`"
  echo ""
} >> "$summary"

run_ssl() {
  echo "::group::TLS certificate — ${URL}"
  local args=(ssl "$URL" --no-upsell)
  if [ -n "$FAIL_IF_EXPIRES" ] && [ "$FAIL_IF_EXPIRES" != "0" ]; then
    args+=(--fail-if-expires "$FAIL_IF_EXPIRES")
  fi
  if secably "${args[@]}"; then
    echo "- ✅ **TLS** — certificate valid"$([ -n "$FAIL_IF_EXPIRES" ] && [ "$FAIL_IF_EXPIRES" != "0" ] && echo " and not expiring within ${FAIL_IF_EXPIRES} day(s)") >> "$summary"
  else
    echo "::error title=Secably: TLS check failed::Certificate for ${URL} is invalid or expiring within ${FAIL_IF_EXPIRES} day(s)."
    echo "- ❌ **TLS** — certificate invalid or expiring within ${FAIL_IF_EXPIRES} day(s)" >> "$summary"
    fail=1
  fi
  echo "::endgroup::"
}

run_headers() {
  echo "::group::Security headers — ${URL}"
  local args=(headers "$URL" --no-upsell)
  if [ -n "$MIN_GRADE" ]; then
    args+=(--fail-below "$MIN_GRADE")
  fi
  if secably "${args[@]}"; then
    echo "- ✅ **Headers** — grade meets the minimum${MIN_GRADE:+ (≥ ${MIN_GRADE})}" >> "$summary"
  else
    echo "::error title=Secably: security-header check failed::HTTP security-header grade for ${URL} is below ${MIN_GRADE}."
    echo "- ❌ **Headers** — grade below ${MIN_GRADE}" >> "$summary"
    fail=1
  fi
  echo "::endgroup::"
}

run_info() {  # informational check, never fails the build
  local kind="$1"
  echo "::group::${kind} — ${URL}"
  secably "$kind" "$URL" --no-upsell || echo "(${kind} check could not complete)"
  echo "- ℹ️ **${kind}** — informational (see log)" >> "$summary"
  echo "::endgroup::"
}

IFS=',' read -ra requested <<< "$CHECKS"
for raw in "${requested[@]}"; do
  check="$(echo "$raw" | tr -d '[:space:]' | tr '[:upper:]' '[:lower:]')"
  case "$check" in
    ssl)        run_ssl ;;
    headers)    run_headers ;;
    dns)        run_info dns ;;
    subdomains) run_info subdomains ;;
    "")         : ;;
    *)          echo "::warning::Unknown check '${check}' — skipping." ;;
  esac
done

{
  echo ""
  if [ "$fail" -eq 0 ]; then
    echo "**Result: passed** ✅"
  else
    echo "**Result: failed** ❌"
  fi
  echo ""
  echo "_Continuous monitoring of certificate expiry, new subdomains and open ports between deploys: [secably.com](https://secably.com/?utm_source=github-action&utm_medium=github&utm_campaign=secably-security-check)_"
} >> "$summary"

exit "$fail"
