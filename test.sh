#!/usr/bin/env bash
# Runs `tsc --project ./tsconfig.json` in every workspace under packages/
# and prints a summarised pass/fail table.
set -u

cd "$(dirname "$0")"

fail=0
results=()

for dir in packages/*/; do
  [ -f "${dir}package.json" ] || continue
  name=$(node -p "require('./${dir}package.json').name")
  tsver=$(yarn workspace "$name" tsc --version 2>/dev/null | awk '{print $2}')

  output=$(yarn workspace "$name" tsc --project ./tsconfig.json 2>&1)
  code=$?

  if [ "$code" -eq 0 ]; then
    results+=("PASS|$name|$tsver|-")
  else
    errs=$(printf '%s\n' "$output" | grep -c 'error TS')
    results+=("FAIL|$name|$tsver|${errs} error(s)")
    fail=1
    # show the errors for the failing package
    printf '\n--- %s (typescript %s) ---\n' "$name" "$tsver"
    printf '%s\n' "$output"
  fi
done

printf '\n========== SUMMARY ==========\n'
printf '%-6s  %-12s  %-12s  %s\n' "RESULT" "PACKAGE" "TYPESCRIPT" "DETAIL"
for r in "${results[@]}"; do
  IFS='|' read -r status name tsver detail <<<"$r"
  printf '%-6s  %-12s  %-12s  %s\n' "$status" "$name" "$tsver" "$detail"
done
printf '=============================\n'

if [ "$fail" -ne 0 ]; then
  echo "Result: FAIL (at least one package did not compile)"
  exit 1
fi
echo "Result: PASS (all packages compiled)"
exit 0
