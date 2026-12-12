#!/usr/bin/env bash
# allowlist behaviour check; run with bash tests/test_allowlist.sh
set -u

ROOT_DIR=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
AUDIT="$ROOT_DIR/bin/keyaudit"
WORK=$(mktemp -d)
trap 'rm -rf "$WORK"' EXIT

cat > "$WORK/rules.json" <<'RULES_EOF'
{
  "version": 1,
  "high_value_patterns": ["ghp_"],
  "medium_name_patterns": ["TOKEN"],
  "allowlist": ["API_TOKEN"]
}
RULES_EOF

cat > "$WORK/profile.sh" <<'PROFILE_EOF'
export API_TOKEN=plainvalue
export BUILD_TOKEN=plainvalue
PROFILE_EOF

out=$("$AUDIT" --rules "$WORK/rules.json" --format csv "$WORK/profile.sh")
allow=$(printf '%s\n' "$out" | awk -F, '$3 == "API_TOKEN" { print $4 }')
other=$(printf '%s\n' "$out" | awk -F, '$3 == "BUILD_TOKEN" { print $4 }')

if [ "$allow" = "low" ] && [ "$other" = "medium" ]; then
  printf 'ok   allowlist overrides name patterns\n'
  exit 0
fi
printf 'FAIL allowlist: API_TOKEN=%s BUILD_TOKEN=%s\n' "$allow" "$other"
exit 1
