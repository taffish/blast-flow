#!/bin/sh
set -eu

script_dir=$(CDPATH= cd "$(dirname "$0")" && pwd)
project_dir=$(CDPATH= cd "$script_dir/.." && pwd)

blast_target_dir=${TAF_BLAST_TARGET_DIR:-"$project_dir/../../tools/blast/target"}
if [ -d "$blast_target_dir" ]; then
    PATH="$blast_target_dir:$PATH"
    export PATH
fi

if ! command -v taf >/dev/null 2>&1; then
    echo "smoke: taf command not found in PATH." >&2
    exit 127
fi

if ! command -v taffish >/dev/null 2>&1; then
    echo "smoke: taffish command not found in PATH." >&2
    exit 127
fi

if ! command -v taf-blast-v2.17.0-r1 >/dev/null 2>&1; then
    echo "smoke: taf-blast-v2.17.0-r1 not found in PATH." >&2
    echo "smoke: install taf-blast 2.17.0-r1 or set TAF_BLAST_TARGET_DIR." >&2
    exit 127
fi

TAFFISH_CONTAINER_BACKEND=${TAFFISH_CONTAINER_BACKEND:-docker}
export TAFFISH_CONTAINER_BACKEND

tmpdir=$(mktemp -d "$project_dir/.taf-smoke.XXXXXX")
cleanup() {
    rm -rf "$tmpdir"
}
trap cleanup EXIT INT TERM HUP

subject_fa="$tmpdir/subject.fa"
query_fa="$tmpdir/query.fa"
db_prefix="$tmpdir/db/blastdb"
hits_tsv="$tmpdir/hits.tsv"

printf '>subject1\nTTTACGTACGATTT\n' > "$subject_fa"
printf '>query1\nACGTACGA\n' > "$query_fa"

cd "$project_dir"

echo "[SMOKE] taf check"
taf check

echo "[SMOKE] taf build"
taf build

flow_cmd="$project_dir/target/taf-blast-flow-v0.1.0-r2"
if [ ! -x "$flow_cmd" ]; then
    echo "smoke: built flow command is missing or not executable: $flow_cmd" >&2
    exit 1
fi

echo "[SMOKE] help and version"
"$flow_cmd" --help >/dev/null
"$flow_cmd" --version >/dev/null

echo "[SMOKE] makeblastdb + blastn"
"$flow_cmd" \
    --db-fasta "$subject_fa" \
    --query "$query_fa" \
    --db-prefix "$db_prefix" \
    --out "$hits_tsv" \
    --outfmt "6 qseqid sseqid pident length" \
    --blast-extra="-task blastn-short"

if [ ! -s "$hits_tsv" ]; then
    echo "smoke: BLAST output is missing or empty: $hits_tsv" >&2
    exit 1
fi

awk '
    $1 == "query1" && $2 == "subject1" && ($3 + 0) == 100 && ($4 + 0) == 8 {
        found = 1
    }
    END {
        exit !found
    }
' "$hits_tsv" || {
    echo "smoke: expected query1 -> subject1 perfect 8 bp hit was not found." >&2
    echo "smoke: observed hits:" >&2
    cat "$hits_tsv" >&2
    exit 1
}

echo "[SMOKE] ok"
