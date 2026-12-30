#!/usr/bin/env bash
# Star15 Numeric Universe v1. One pair per line, never enumerate the range.
set -euo pipefail
export LC_ALL=C
shopt -u nocasematch

usage() {
    echo 'Usage: bash numeric-id.sh ID | --endpoints'
    echo 'ID must be exactly 15 ASCII digits, including any leading zeros.'
}
pair() {
    local result
    [[ $1 =~ ^[0-9]{15}$ ]] || { usage >&2; exit 2; }
    result=$(printf '%s' "$1" | sha256sum) || { echo 'SHA-256 failed' >&2; exit 1; }
    [[ $result =~ ^([0-9a-f]{64})"  -"$ ]] || { echo 'Invalid SHA-256 output' >&2; exit 1; }
    printf '%s.%s\n' "$1" "${BASH_REMATCH[1]}"
}

if (( $# != 1 )); then usage >&2; exit 2; fi
case $1 in
    --help) usage ;;
    --endpoints)
        pair 000000000000000
        pair 999999999999999 ;;
    *) pair "$1" ;;
esac
