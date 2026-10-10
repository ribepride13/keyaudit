# keyaudit

A small audit pass over shell startup files. Each profile line that looks
like `export NAME=value` is scored against the rule list in
`conf/rules.json`: value prefixes mark vendor key shapes, variable names
mark secret-suggesting words, and allowlisted names stay at low severity.

    bin/keyaudit --format csv ~/.bashrc ~/.profile

Output is CSV with file, line, name, severity and a masked preview of the
value; `--format table` is the default. Findings never print the full
value. `--strict` returns 1 when anything scores high.

Tests: `bash tests/run_tests.sh`.
