#!/usr/bin/env bash
# scanning helpers shared by bin/keyaudit

HIGH_VALUE_PATTERNS=()
MEDIUM_NAME_PATTERNS=()
ALLOWLIST=()

scan_default_files() {
  local home=${HOME:-}
  local candidate
  [ -n "$home" ] || return 0
  for candidate in "$home/.bashrc" "$home/.bash_profile" "$home/.profile" "$home/.zshrc"; do
    [ -f "$candidate" ] && printf '%s\n' "$candidate"
  done
  return 0
}

scan_rules_section() {
  # print the quoted strings of one top level JSON array
  local file=$1
  local key=$2
  awk -v key="\"$key\"" '
    {
      line = $0
      if (!inside && index(line, key)) {
        inside = 1
        line = substr(line, index(line, key) + length(key))
      }
      if (inside) {
        closed = index(line, "]")
        if (closed) {
          line = substr(line, 1, closed - 1)
        }
        while (match(line, /"[^"]*"/)) {
          print substr(line, RSTART + 1, RLENGTH - 2)
          line = substr(line, RSTART + RLENGTH)
        }
        if (closed) {
          inside = 0
        }
      }
    }
  ' "$file"
}

scan_load_rules() {
  local file=$1
  mapfile -t HIGH_VALUE_PATTERNS < <(scan_rules_section "$file" high_value_patterns)
  mapfile -t MEDIUM_NAME_PATTERNS < <(scan_rules_section "$file" medium_name_patterns)
  mapfile -t ALLOWLIST < <(scan_rules_section "$file" allowlist)
}

scan_export_lines() {
  # emit "line|name|value" for every export assignment in a file
  local file=$1
  local lineno=0
  local line token name value
  while IFS= read -r line || [ -n "$line" ]; do
    lineno=$((lineno + 1))
    case $line in
      *export\ *) ;;
      *) continue ;;
    esac
    line=${line#*export }
    # shellcheck disable=SC2086
    for token in $line; do
      case $token in
        *=*) ;;
        *) continue ;;
      esac
      name=${token%%=*}
      value=${token#*=}
      case $name in
        [A-Za-z_]*) ;;
        *) continue ;;
      esac
      case $name in
        *[!A-Za-z0-9_]*) continue ;;
      esac
      value=${value#\"}
      value=${value%\"}
      value=${value#\'}
      value=${value%\'}
      printf '%s|%s|%s\n' "$lineno" "$name" "$value"
    done
  done < "$file"
}

scan_in_list() {
  local needle=$1
  shift
  local item
  for item in "$@"; do
    case $needle in
      *"$item"*) return 0 ;;
    esac
  done
  return 1
}

scan_severity() {
  local name=$1
  local value=$2
  if [ "${#HIGH_VALUE_PATTERNS[@]}" -gt 0 ] &&
    scan_in_list "$value" "${HIGH_VALUE_PATTERNS[@]}"; then
    printf 'high\n'
    return 0
  fi
  if [ "${#ALLOWLIST[@]}" -gt 0 ] &&
    scan_in_list "$name" "${ALLOWLIST[@]}"; then
    printf 'low\n'
    return 0
  fi
  if [ "${#MEDIUM_NAME_PATTERNS[@]}" -gt 0 ] &&
    scan_in_list "$name" "${MEDIUM_NAME_PATTERNS[@]}"; then
    printf 'medium\n'
    return 0
  fi
  case $value in
    *'$'*)
      printf 'none\n'
      return 0
      ;;
  esac
  if [ "${#value}" -ge 12 ]; then
    printf 'low\n'
    return 0
  fi
  printf 'none\n'
}

scan_preview() {
  local value=$1
  local len=${#value}
  if [ "$len" -eq 0 ]; then
    printf '(empty)'
  elif [ "$len" -le 4 ]; then
    printf '****'
  else
    printf '%s...(%d chars)' "${value:0:3}" "$len"
  fi
}
