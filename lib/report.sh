#!/usr/bin/env bash
# output helpers for keyaudit

report_csv_escape() {
  local field=$1
  case $field in
    *[\",]*)
      field=${field//\"/\"\"}
      printf '"%s"' "$field"
      ;;
    *)
      printf '%s' "$field"
      ;;
  esac
}

report_csv_header() {
  printf 'file,line,name,severity,preview\n'
}

report_csv_row() {
  local file=$1
  local lineno=$2
  local name=$3
  local severity=$4
  local preview=$5
  printf '%s,%s,%s,%s,%s\n' \
    "$(report_csv_escape "$file")" "$lineno" "$(report_csv_escape "$name")" \
    "$severity" "$(report_csv_escape "$preview")"
}

report_table_header() {
  printf '%-30s %5s %-24s %-6s %s\n' FILE LINE NAME LEVEL PREVIEW
}

report_table_row() {
  local file=$1
  local lineno=$2
  local name=$3
  local severity=$4
  local preview=$5
  printf '%-30s %5s %-24s %-6s %s\n' "$file" "$lineno" "$name" "$severity" "$preview"
}

report_summary() {
  local total=$1
  local high=$2
  local missing=$3
  printf '%d findings, %d high severity, %d unreadable files\n' "$total" "$high" "$missing"
}
