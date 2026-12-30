#!/usr/bin/env bash
# Standalone, read-only Option C rehearsal for a static local edition.
set -euo pipefail
export LC_ALL=C
unset CDPATH
umask 077

usage() {
    echo 'Usage: epoch-hash.sh inventory EDITION'
    echo '       epoch-hash.sh epoch EDITION [EXPECTED_SHA256]'
    echo '       epoch-hash.sh archive FILE [EXPECTED_SHA256]'
}
fail() { printf 'ERROR: %s\n' "$*" >&2; exit 1; }

# Read bytes on stdin so sha256sum never escapes a filename in its output.
digest() {
    local result
    result=$(sha256sum) || fail 'SHA-256 failed.'
    [[ $result =~ ^([0-9a-f]{64})"  -"$ ]] || fail 'Unexpected SHA-256 output.'
    printf '%s\n' "${BASH_REMATCH[1]}"
}

inventory() {
    local tree=$1 root day path hash
    while [[ $tree == */ && $tree != / ]]; do tree=${tree%/}; done
    [[ -d $tree && ! -L $tree ]] || fail 'Expected a real edition directory.'
    cd -P -- "$tree" || fail 'Cannot open edition.'
    root=${PWD##*/}
    [[ $root =~ ^Star15\.Registry\.([0-9]{4}\.[0-9]{2}\.[0-9]{2})$ ]] ||
        fail 'Expected Star15.Registry.YYYY.MM.DD.'
    day=${BASH_REMATCH[1]}
    [[ $(date -u -d "${day//./-}" +%Y.%m.%d) == "$day" ]] || fail 'Invalid edition date.'

    printf 'Star15.Inventory.v1\tSHA256\nD\t%s\n' "$root"
    # Sort by path alone. Include empty directories and hidden entries.
    find . -mindepth 1 -printf '%P\0' | sort -z |
    while IFS= read -r -d '' path; do
        [[ $path != *[[:cntrl:]]* ]] || fail 'Control byte in path.'
        [[ ! -L $path ]] || fail "Symbolic link in edition: $path"
        if [[ -d $path ]]; then
            printf 'D\t%s/%s\n' "$root" "$path"
        elif [[ -f $path ]]; then
            hash=$(digest < "$path") || fail "Cannot hash $path"
            printf 'F\t%s\t%s/%s\n' "$hash" "$root" "$path"
        else
            fail "Missing or unsupported entry: $path"
        fi
    done || fail 'Inventory traversal failed.'
}

if [[ $# == 1 && $1 == --help ]]; then usage; exit 0; fi
if [[ $# != 2 && $# != 3 ]]; then usage >&2; exit 2; fi
if [[ $# == 3 && ! $3 =~ ^[0-9a-f]{64}$ ]]; then fail 'Expected 64 lowercase hex digits.'; fi
case $1 in
    inventory)
        [[ $# == 2 ]] || fail 'Inventory takes only the edition directory.'
        inventory "$2"
        exit 0 ;;
    epoch)
        # Withhold the digest until traversal and every hash have succeeded.
        actual=$(inventory "$2" | digest) ;;
    archive)
        [[ -f $2 && ! -L $2 ]] || fail 'Expected a regular archive file.'
        actual=$(digest < "$2") ;;
    *) usage >&2; exit 2 ;;
esac
if [[ $# == 3 && $actual != "$3" ]]; then fail "$1 hash mismatch. Computed $actual"; fi
printf '%s\n' "$actual"
