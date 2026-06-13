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

TAFFISH_CONTAINER_BACKEND=${TAFFISH_CONTAINER_BACKEND:-podman}
export TAFFISH_CONTAINER_BACKEND

tmpdir=$(mktemp -d "/private/tmp/taf-blast-flow-smoke.XXXXXX")
cleanup() {
    status=$?
    cd / >/dev/null 2>&1 || :
    if [ "$status" -eq 0 ]; then
        sleep 1
        rm -rf "$tmpdir"
    else
        echo "smoke: keeping temporary directory for debugging: $tmpdir" >&2
    fi
}
trap cleanup EXIT INT TERM HUP

run_dir="$tmpdir/run"
input_dir="$run_dir/input"
outdir="$run_dir/out"
mkdir -p "$input_dir"

subject_fa="$input_dir/subject.fa"
query_fa="$input_dir/query.fa"
hits_tsv="$outdir/03_results/blast_hits.tsv"

printf '>subject1\nTTTACGTACGATTT\n' > "$subject_fa"
printf '>query1\nACGTACGA\n' > "$query_fa"

cd "$project_dir"

echo "[SMOKE] taf check"
taf check

echo "[SMOKE] taf build"
taf build

flow_cmd="$project_dir/target/taf-blast-flow-v0.3.0-r1"
if [ ! -x "$flow_cmd" ]; then
    echo "smoke: built flow command is missing or not executable: $flow_cmd" >&2
    exit 1
fi

echo "[SMOKE] help and version"
"$flow_cmd" --help | grep -F 'taf-blast-flow 0.3.0-r1' >/dev/null
"$flow_cmd" --version | grep -F '0.3.0-r1' >/dev/null
taf-blast-v2.17.0-r1 --version | grep -F '2.17.0-r1' >/dev/null

echo "[SMOKE] makeblastdb + blastn"
cd "$run_dir"
"$flow_cmd" \
    --db-fasta "$subject_fa" \
    --query "$query_fa" \
    --outdir "$outdir" \
    --outfmt "6 qseqid sseqid pident length" \
    @makeblastdb-step: -parse_seqids @: \
    @blast-step: -task blastn-short @:
cd "$project_dir"

top_entries=$(find "$run_dir" -mindepth 1 -maxdepth 1 -exec basename {} \; | sort | tr '\n' ' ')
if [ "$top_entries" != "input out " ]; then
    echo "smoke: flow wrote unexpected files into the run directory." >&2
    find "$run_dir" -mindepth 1 -maxdepth 1 >&2
    exit 1
fi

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

test -s "$outdir/00_inputs/input_files.tsv"
test -s "$outdir/01_logs/flow.log"
test -s "$outdir/01_logs/steps/00_versions.log"
test -s "$outdir/01_logs/steps/01_makeblastdb.log"
test -s "$outdir/01_logs/steps/02_blast.log"
test -s "$outdir/04_reports/commands.sh"
test -s "$outdir/04_reports/versions.tsv"
test -s "$outdir/04_reports/methods.txt"
test -s "$outdir/04_reports/flow_summary.tsv"
test -s "$outdir/run.manifest.json"

grep -F 'taf-blast-v2.17.0-r1 makeblastdb' "$outdir/04_reports/commands.sh" >/dev/null
grep -F 'taf-blast-v2.17.0-r1 blastn' "$outdir/04_reports/commands.sh" >/dev/null
grep -F -- '-parse_seqids' "$outdir/04_reports/commands.sh" >/dev/null
grep -F -- '-task blastn-short' "$outdir/04_reports/commands.sh" >/dev/null
grep -F 'blast-flow	0.3.0-r1	taffish flow' "$outdir/04_reports/versions.tsv" >/dev/null
grep -F 'taf-blast	2.17.0-r1	taffish dependency' "$outdir/04_reports/versions.tsv" >/dev/null
grep -F '"flow_version": "0.3.0-r1"' "$outdir/run.manifest.json" >/dev/null
grep -F '"makeblastdb_step_args": "-parse_seqids"' "$outdir/run.manifest.json" >/dev/null
grep -F '"blast_step_args": "-task blastn-short"' "$outdir/run.manifest.json" >/dev/null
grep -F '"path": "03_results/blast_hits.tsv"' "$outdir/run.manifest.json" >/dev/null
grep -F 'hit_rows	1' "$outdir/04_reports/flow_summary.tsv" >/dev/null

echo "[SMOKE] existing outdir is refused"
if "$flow_cmd" \
    --db-fasta "$subject_fa" \
    --query "$query_fa" \
    --outdir "$outdir" \
    >/tmp/taf-blast-flow-refuse.log 2>&1; then
    echo "smoke: existing outdir run unexpectedly succeeded." >&2
    exit 1
fi
grep -F 'already exists' /tmp/taf-blast-flow-refuse.log >/dev/null

echo "[SMOKE] --force rerun"
cd "$run_dir"
"$flow_cmd" \
    --db-fasta "$subject_fa" \
    --query "$query_fa" \
    --outdir "$outdir" \
    --outfmt "6 qseqid sseqid pident length" \
    --blast-extra="-task blastn-short" \
    --force >/dev/null
cd "$project_dir"
test -s "$hits_tsv"

cd "$project_dir" >/dev/null 2>&1 || :
echo "[SMOKE] ok"
