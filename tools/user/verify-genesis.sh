#!/usr/bin/env bash
# Offline January 1 check for an archive and two independently obtained digests.
set -euo pipefail
umask 077
export LC_ALL=C
unset CDPATH TAR_OPTIONS GZIP
shopt -u nocasematch

usage() {
    echo 'Usage: bash verify-genesis.sh ARCHIVE.tar.gz ARCHIVE_SHA256 INVENTORY.tsv EPOCH_SHA256'
    echo 'Use the inner Registry download, a static local inventory and trusted lowercase references.'
}
fail() { echo "ERROR: $*" >&2; exit 1; }
if [[ $# == 1 && $1 == --help ]]; then usage; exit 0; fi
if (( $# != 4 )); then usage >&2; exit 2; fi
archive=$1 expected_archive=$2 inventory=$3 expected_epoch=$4
tools=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd -P)
hash="$tools/epoch-hash.sh"
day=2027.01.01
tree=Star15.Registry.$day

# Check a private copy, so the exact archive checked is the one extracted.
for file in "$archive" "$inventory"; do
    [[ -f $file && ! -L $file ]] || fail 'Expected regular input files.'
done
trial=$(mktemp -d /tmp/star15-verify-genesis.XXXXXXXX)
trap 'rm -rf -- "$trial"' EXIT
cp -- "$archive" "$trial/download"
cp -- "$inventory" "$trial/supplied"
cd "$trial"
archive_hash=$(bash "$hash" archive download "$expected_archive")
bash "$hash" archive supplied "$expected_epoch" >/dev/null || fail 'Inventory differs from the expected epoch.'

# GNU tar lists these restricted ASCII names without whitespace. Require one
# explicit entry per path, all inside the single dated tree. No links.
tar --numeric-owner --quoting-style=escape -tvzf download |
    awk -v root="$tree/" '
    {
        path=$6
        if (NF!=6 || index(path,root)!=1 || path !~ /^[A-Za-z0-9.@_-]+(\/[A-Za-z0-9.@_-]+)*\/?$/ ||
            path ~ /\/(\.|\.\.)(\/|$)/ || seen[path]++) exit 1
        if ($1 ~ /^d/ && path ~ /\/$/) dirs++
        else if ($1 ~ /^-/ && path !~ /\/$/) files++
        else exit 1
    }
    END {if (dirs!=12 || files!=31) exit 1}' ||
    fail 'Expected one genesis tree with 12 directories and 31 regular files.'
mkdir extracted
tar --no-same-owner --no-same-permissions -xzkf download -C extracted
edition="extracted/$tree"
bash "$hash" inventory "$edition" > rebuilt
cmp -s supplied rebuilt || fail 'Rebuilt inventory differs from the supplied inventory.'
epoch=$(bash "$hash" archive rebuilt "$expected_epoch")
awk -F '\t' '$1=="D" {dirs++} $1=="F" {files++} END {exit !(dirs==12 && files==31)}' rebuilt ||
    fail 'Unexpected number of extracted directories or files.'

# Counts plus the required paths below and the two full day-one checks
# account for every entry. No previous days, other IDs or extra files fit.
[[ -s $edition/LICENSE && -f $edition/LICENSE ]] || fail 'Missing or empty LICENSE.'
registrar="$edition/Star15.Registrars"
pending="$registrar/Star15.Registrants/Pending"
for dir in Disputes Prices; do
    [[ -d $pending/$dir ]] || fail "Missing Pending/$dir."
done
# A per-ID check alone would allow a list containing a third party.
prefix="star15.000000000000000.$day"
for list in "$edition/$prefix".{registered,unregistered}.star15 "$registrar/$prefix.registered.help15"; do
    printf '%s' star15.placeholder | cmp -s - "$list@star15.org" ||
        fail "Expected an empty genesis list: $list"
done
pairs=$(bash "$tools/numeric-id.sh" --endpoints)
for id in 000000000000000 999999999999999; do
    stem="$pending/Changes/$day/star15.$id.$day"
    printf '%s' "$id" | cmp -s - "$stem.proposal.link@star15.org" ||
        fail "Initial link must contain exactly the 15 bytes of $id."
    digest=$(bash "$hash" archive "$stem.proposal.link@star15.org")
    grep -Fxq "$id.$digest" <<< "$pairs" || fail "Unexpected initial pair for $id."
    # The final Help15 preference is unused at stage one. All lists must be empty.
    bash "$tools/user/verify-daily.sh" extracted "$id" "$day" "$day" yes > "$id.log" ||
        fail "Proposal validation failed for $id."
done

printf 'Archive SHA-256  %s\nEpoch SHA-256    %s\n' "$archive_hash" "$epoch"
printf '%s\n' "$pairs"
cat 000000000000000.log 999999999999999.log
echo 'PASS 2027.01.01 genesis structure and integrity. Two proposals, three empty lists, 31 files, 12 directories.'
