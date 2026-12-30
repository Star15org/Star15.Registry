#!/usr/bin/env bash
# Standalone User Pi check for one uninterrupted six-edition demonstration.
# Reads only snapshot evidence. No Mothership code or work files are needed.
set -euo pipefail
export LC_ALL=C
umask 077
shopt -s nullglob dotglob
usage() {
    echo 'Usage: verify-daily.sh SNAPSHOT_ROOT ID FIRST_DATE THROUGH_DATE HELP15'
    echo 'Use YYYY.MM.DD dates and the expected final Help15 selection yes or no.'
}
if [[ ${1:-} == --help ]]; then usage; exit 0; fi
if [[ $# != 5 ]]; then usage >&2; exit 2; fi
id=$2 first=$3 through=$4 help15=$5
day=$first
fail() { printf 'FAIL %s %s: %s\n' "$day" "$id" "$*" >&2; exit 1; }
[[ $id =~ ^[0-9]{15}$ && ( $help15 == yes || $help15 == no ) ]] || fail 'Invalid ID or Help15 selection.'
root=$(realpath -e -- "$1")
[[ -d $root ]] || fail 'Expected a snapshot directory.'
for value in "$first" "$through"; do
    [[ $value =~ ^[0-9]{4}\.[0-9]{2}\.[0-9]{2}$ ]] || fail 'Invalid date format.'
    normalized=$(date -u -d "${value//./-}" +%Y.%m.%d) || fail 'Invalid date.'
    [[ $normalized == "$value" ]] || fail 'Invalid date.'
done
dates=()
for i in {0..5}; do dates+=("$(date -u -d "${first//./-} +$i days" +%Y.%m.%d)"); done
[[ $through < $first || $through > ${dates[5]} ]] && fail 'Outside the six-day window.'

scratch=$(mktemp -d /tmp/star15-user.XXXXXXXX)
trap 'rm -rf -- "$scratch"' EXIT
export GNUPGHOME="$scratch"
directory() { [[ -d $1 && ! -L $1 && -r $1 && -x $1 ]] || fail "Missing or unsafe directory $1"; }
record() { [[ -f $1 && ! -L $1 && -s $1 ]] || fail "Missing or unsafe record $1"; }
digest() {
    local result
    result=$(sha256sum < "$1") || return 1
    [[ $result =~ ^([0-9a-f]{64})[[:space:]] ]] || return 1
    printf '%s' "${BASH_REMATCH[1]}"
}
expect() { printf '%s' "$2" | cmp -s - "$1" || fail "Unexpected content in $1"; }

# Only empty lists use a zero digest. Compare the actual bytes of both files.
pair() {
    local address=$1 stem=$2 hash
    record "$address"
    hash=$(digest "$address")
    if [[ ${3:-} == list ]] && printf %s star15.placeholder | cmp -s - "$address"; then
        printf -v hash '%064d' 0
    fi
    record "$stem.$hash"
    cmp -s "$address" "$stem.$hash" || fail "Companion differs for $address"
}

check_list() {
    local stem=$1 wanted=$2 row key prior='' found='' file="$1@star15.org"
    local files=("$stem".*)
    (( ${#files[@]} == 1 )) || fail "Expected one companion for $stem"
    pair "$file" "$stem" list
    if ! printf %s star15.placeholder | cmp -s - "$file"; then
        # Rebuild the exact list too, so NULs and a trailing LF cannot disappear.
        : > "$scratch/list"
        while IFS= read -r row || [[ -n $row ]]; do
            [[ $row =~ ^([0-9]{15})\.[0-9a-f]{64}$ ]] || fail "Malformed list $file"
            key=${BASH_REMATCH[1]}
            [[ $key > $prior ]] || fail "Duplicate or unordered entry in $file"
            if [[ -n $prior ]]; then printf '\n' >> "$scratch/list"; fi
            printf '%s' "$row" >> "$scratch/list"
            prior=$key
            if [[ $key == "$id" ]]; then found=$row; fi
        done < "$file"
        cmp -s "$scratch/list" "$file" || fail "Invalid list bytes in $file"
    fi
    [[ $found == "$wanted" ]] || fail "Wrong selected membership in $file"
}

# Inspect only extracted public blocks. Never import the three-block record.
public_key() {
    local kind=$1 file=$2 uid
    uid="Star15.$id (public/private $kind generated keypair for Star15.org/Star15.Registry.$day) <star15.$id.$day.proposal.keys@star15.org>"
    gpg --no-options --homedir "$scratch" --batch --no-tty --quiet --no-autostart \
        --with-colons --show-keys < "$file" |
        awk -F: -v expected="$uid" -v kind="$kind" '
        $1=="sec" || $1=="ssb" {bad=1}
        $1=="pub" || $1=="sub" {
            if ($2 ~ /^[rid]$/ || $3!=4096 || $4!=1) bad=1
            flags=$12
            gsub(/[A-Z]/,"",flags)
            if ($1=="pub") {
                pubs++
                if (flags!="sc" && flags!="cs") bad=1
                start=$6
                end=$7
            } else {
                subs++
                if (flags!="e" || $6!=start || $7!=end) bad=1
            }
        }
        $1=="fpr" && !fp {fp=$10}
        $1=="uid" {uids++; if ($10!=expected) bad=1}
        END {
            if (bad || pubs!=1 || subs!=1 || uids!=1 || length(fp)!=40) exit 1
            if (kind=="owner" ? end-start!=31536000 : end!="") exit 1
            print fp
        }'
}

check_keys() {
    local file=$1
    if (( i == 0 || i == 3 )); then
        # Enforce the six armor boundaries in order, with no trailing text.
        awk '
        /^-----/ {
            n++
            type=(n==3 || n==4 ? "PRIVATE" : "PUBLIC")
            if ($0!="-----" (n%2 ? "BEGIN" : "END") " PGP " type " KEY BLOCK-----") exit 1
            next
        }
        n%2==0 || !n {exit 1}
        END {if (n!=6) exit 1}' "$file" || fail 'Invalid keys record structure.'
        sed -n '1,/^-----END PGP PRIVATE KEY BLOCK-----$/p' "$file" > "$scratch/base"
        sed '1,/^-----END PGP PRIVATE KEY BLOCK-----$/d' "$file" > "$scratch/third"
        printf '\n' >> "$scratch/third"
        if (( i == 0 )); then
            sed -n '1,/^-----END PGP PUBLIC KEY BLOCK-----$/p' "$file" > "$scratch/first"
            cmp -s "$scratch/first" "$scratch/third" || fail 'Expected repeated Registry public key.'
            registry_fp=$(public_key registry "$scratch/first") || fail 'Invalid Registry identity or profile.'
            cp "$scratch/base" "$scratch/original"
        else
            cmp -s "$scratch/base" "$scratch/original" || fail 'Registry blocks changed.'
            owner_fp=$(public_key owner "$scratch/third") || fail 'Invalid owner identity or profile.'
            [[ $owner_fp != "$registry_fp" ]] || fail 'Repeated Registry key at registration.'
        fi
        key_source=$file
    else
        cmp -s "$key_source" "$file" || fail 'Keys changed between stages.'
    fi
}

# Enumerate just this ID, including unexpected extra records or status conflicts.
selected() {
    entries=("$1"/star15."$id".*)
    if [[ -e $1/Star15.$id || -L $1/Star15.$id ]]; then entries+=("$1/Star15.$id"); fi
}
check_history() {
    local j saved carried path
    for ((j=i-2; j<i; j++)); do
        (( j >= 0 )) || continue
        saved="${changes[j]}"
        carried="$change_root/${dates[j]}"
        directory "$carried"
        selected "$saved"
        local originals=("${entries[@]}")
        selected "$carried"
        (( ${#entries[@]} == ${#originals[@]} )) || fail 'Carried record count changed.'
        for path in "${originals[@]}"; do
            diff -qr --no-dereference -- "$path" "$carried/${path##*/}" ||
                fail "Changed carried evidence from ${dates[j]}"
        done
    done
}

stages=(proposal pending unregistered proposal pending registered)
changes=()
for i in "${!dates[@]}"; do
    day=${dates[i]}
    status=${stages[i]}
    edition="$root/Star15.Registry.$day"
    registrar="$edition/Star15.Registrars"
    base="$registrar/Star15.Registrants"
    change_root="$base/Pending/Changes"
    changes+=("$change_root/$day")
    event=${changes[i]}
    if (( i == 2 )); then event="$base/Unregistered"; fi
    if (( i == 5 )); then event="$base/Registered"; fi
    for dir in "$edition" "$registrar" "$base" "$base/Pending" "$change_root"; do directory "$dir"; done
    for dir in "${changes[i]}" "$base/Registered" "$base/Unregistered"; do
        directory "$dir"
        selected "$dir"
        if [[ $dir == "$event" ]]; then
            (( ${#entries[@]} == 7 )) || fail "Incomplete or extra event records in $dir"
        else
            (( ${#entries[@]} == 0 )) || fail "Conflicting event in $dir"
        fi
    done
    check_history
    stem="star15.$id.$day"
    for role in keys link main; do
        pair "$event/$stem.$status.$role@star15.org" "$event/$stem.$role"
    done
    keys="$event/$stem.$status.keys@star15.org"
    link="$event/$stem.$status.link@star15.org"
    check_keys "$keys"
    if (( i < 3 )); then
        roles=(actor recovery validation)
        version=$first
        if (( i == 0 )); then expected=$id; else expected="$id.$prior_hash"; fi
    else
        roles=(deposit images media mnemonics owner past prices recovery registrar validation versions)
        version=${dates[3]}
        expected="$id.$(digest "$keys")"
    fi
    expect "$link" "$expected"
    prior_hash=$(digest "$link")
    pointers="$event/Star15.$id"
    directory "$pointers"
    names=("$pointers"/*)
    (( ${#names[@]} == 2 * ${#roles[@]} )) || fail 'Wrong pointer count.'
    for role in "${roles[@]}"; do
        address="$pointers/$stem.$status.$role@star15.org"
        pair "$address" "$pointers/$stem.$role"
        content=$(printf 'star15.%s.%s.%s.v.Z.%s.00.00.00.Z\n' \
            "$id" "$role" local "$version" "$id" "$role" http "$version" "$id" "$role" cid "$version")
        expect "$address" "$content"
    done
    manifest=$(printf '%s\n' "${names[@]##*/}" | sort)
    expect "$event/$stem.$status.main@star15.org" "$manifest"

    if (( i == 0 )); then registered='' unregistered='' help=''; fi
    if (( i == 2 )); then unregistered=$expected; fi
    if (( i == 5 )); then
        registered=$expected
        unregistered=''
        if [[ $help15 == yes ]]; then help=$expected; fi
    fi
    list="star15.000000000000000.$day"
    check_list "$edition/$list.registered.star15" "$registered"
    check_list "$edition/$list.unregistered.star15" "$unregistered"
    check_list "$registrar/$list.registered.help15" "$help"
    printf 'PASS %s %s stage %d %s, %d event files, lists and carried records checked\n' \
        "$day" "$id" "$((i+1))" "$status" "$((6+${#names[@]}))"
    if [[ $day == "$through" ]]; then break; fi
done
