#!/bin/bash

set -euo pipefail

repo_dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
evaluator=${XDG_CACHE_HOME:-$HOME/.cache}/omarchy-exprtk-calculator/evaluator

"$repo_dir/scripts/build-evaluator"

assert_result() {
  local expression=$1
  local expected=$2
  local actual
  actual=$($evaluator "$expression")
  [[ $actual == "$expected" ]] || {
    printf 'Expected %q => %q, got %q\n' "$expression" "$expected" "$actual" >&2
    exit 1
  }
}

assert_invalid() {
  local expression=$1
  if "$evaluator" "$expression" >/dev/null 2>&1; then
    printf 'Expected invalid expression: %q\n' "$expression" >&2
    exit 1
  fi
}

assert_result "1 + 2" "3"
assert_result "sin(pi / 2)" "1"
assert_result "10% * 1" "0.1"
assert_result "10 % 2" "0"
assert_result "(5 + 5)%" "0.1"
assert_result "2 ^ 10%" "1.07177346253629"
assert_result "max(2, 5)" "5"
assert_result "3 > 2" "1"

assert_invalid ""
assert_invalid "1 / 0"
assert_invalid "sqrt(-1)"
assert_invalid "2pi"
assert_invalid "2(3 + 4)"
assert_invalid "x := 1"
assert_invalid "while (1) { 1 }"

printf 'Evaluator tests passed\n'
