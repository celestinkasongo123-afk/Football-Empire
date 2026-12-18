#!/bin/bash
set -eu
cd "$(dirname "$0")/.."
export FE_TEST=1
for suite in career_test match_test inputs flow; do
  export XDG_DATA_HOME="$(mktemp -d)"
  log="$XDG_DATA_HOME/$suite.log"
  timeout 60 godot --headless --script "tests/$suite.gd" >"$log" 2>&1 || { cat "$log"; exit 1; }
  cat "$log"
  if grep -q 'ERROR:' "$log"; then exit 1; fi
done
