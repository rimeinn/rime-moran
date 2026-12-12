#!/bin/bash
set -eu

strict=${1:-no}
directory=${2:-dicts}
root=$(cd "$(dirname "$0")/.." && pwd)
for name in base tencent moe; do
    dict="$directory/moran.$name.dict.yaml"
    output=$(mktemp "$dict.XXXXXX")
    trap 'rm -f "$output"' EXIT
    uv run --project "$root" "$root/tools/schemagen.py" update-compact-dict --rime-dict="$dict" > "$output"
    if grep '^# BAD' "$output" && [[ "$strict" == yes ]]; then
        exit 1
    fi
    chmod 644 "$output"
    mv "$output" "$dict"
done
