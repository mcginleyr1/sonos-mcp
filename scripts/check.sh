#!/bin/bash
cd "$(dirname "$0")/.."

failed=()
run() {
  echo "== $*"
  "$@" < /dev/null || failed+=("$*")
}

mix local.hex --force --if-missing > /dev/null
mix local.rebar --force --if-missing > /dev/null
run mix deps.get
run mix compile --warnings-as-errors
run mix test

if [ ${#failed[@]} -gt 0 ]; then
  echo "FAILED:"
  printf '  %s\n' "${failed[@]}"
  exit 1
fi
echo "all checks passed"
