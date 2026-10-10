#!/usr/bin/env bash
# regression tests for keyaudit; run with bash tests/run_tests.sh
set -u

ROOT_DIR=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
AUDIT="$ROOT_DIR/bin/keyaudit"
WORK=$(mktemp -d)
trap 'rm -rf "$WORK"' EXIT

PASS=0
FAIL=0

check() {
  local label=$1
  local expected=$2
  local actual=$3
  if [ "$expected" = "$actual" ]; then
    PASS=$((PASS + 1))
    printf 'ok   %s\n' "$label"
  else
    FAIL=$((FAIL + 1))
    printf 'FAIL %s\n  expected: %s\n  actual:   %s\n' "$label" "$expected" "$actual"
  fi
}

PROFILE="$WORK/profile.sh"
cat > "$PROFILE" <<'PROFILE_EOF'
export PATH="$HOME/bin:$PATH"
export GITHUB_TOKEN=ghp_test_only_0000
export SSH_AUTH_SOCK=/tmp/agent.sock
export DB_PASSWORD=short
PROFILE_EOF

csv=$("$AUDIT" --format csv "$PROFILE")
check "header" "file,line,name,severity,preview" "$(printf '%s\n' "$csv" | head -n 1)"
check "high finding" "high" "$(printf '%s\n' "$csv" | awk -F, '$3 == "GITHUB_TOKEN" { print $4 }')"
check "allowlist downgrade" "low" "$(printf '%s\n' "$csv" | awk -F, '$3 == "SSH_AUTH_SOCK" { print $4 }')"
check "name based finding" "medium" "$(printf '%s\n' "$csv" | awk -F, '$3 == "DB_PASSWORD" { print $4 }')"
check "interpolated path ignored" "" "$(printf '%s\n' "$csv" | awk -F, '$3 == "PATH" { print $4 }')"

"$AUDIT" --format csv --strict "$PROFILE" > /dev/null 2>&1
check "strict exit code" "1" "$?"

"$AUDIT" --format csv "$PROFILE" > /dev/null 2>&1
check "plain exit code" "0" "$?"

"$AUDIT" --format csv "$WORK/absent.sh" > /dev/null 2>&1
check "missing file exit code" "0" "$?"

summary=$("$AUDIT" --format csv "$PROFILE" | tail -n 1)
check "summary line" "3 findings, 1 high severity, 0 unreadable files" "$summary"

printf '%d passed, %d failed\n' "$PASS" "$FAIL"
[ "$FAIL" -eq 0 ]
