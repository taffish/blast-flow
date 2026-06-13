# blast-flow

TAFFISH flow for a common local [NCBI BLAST+](https://blast.ncbi.nlm.nih.gov/)
workflow: build a BLAST database from a FASTA file with `makeblastdb`, then
search it with one BLAST+ search command. Version `0.3.0-r1` keeps the standard
flow output-directory contract and adds step-scoped expert passthrough slots
for native BLAST+ parameters.

## Package

```text
name: blast-flow
command: taf-blast-flow
version: 0.3.0-r1
kind: flow
dependency: taf-blast 2.17.0-r1
upstream tool: NCBI BLAST+ through the taf-blast dependency
```

The flow does not package BLAST+ directly. It composes the already published
`taf-blast` app with an exact dependency:

```text
taf-blast = 2.17.0-r1
```

## Installation

Install from the public TAFFISH Hub index:

```sh
taf update
taf install blast-flow
```

Install the exact release:

```sh
taf install blast-flow 0.3.0-r1
```

For local testing before publication:

```sh
taf install --from .
```

## Usage

Show the flow help:

```sh
taf-blast-flow --help
```

Run the default nucleotide workflow:

```sh
taf-blast-flow \
  --db-fasta subjects.fa \
  --query query.fa \
  --outdir blast-out
```

This builds a nucleotide BLAST database under
`blast-out/02_intermediate/blastdb/`, runs `blastn`, and writes tabular hits to
`blast-out/03_results/blast_hits.tsv`.

Use a richer tabular output format:

```sh
taf-blast-flow \
  --db-fasta subjects.fa \
  --query query.fa \
  --outdir blast-out \
  --outfmt "6 qseqid sseqid pident length mismatch gapopen qstart qend sstart send evalue bitscore"
```

Use a BLAST task for short nucleotide queries:

```sh
taf-blast-flow \
  --db-fasta subjects.fa \
  --query short_query.fa \
  --outdir short-out \
  @blast-step: -task blastn-short @:
```

Run a protein query against a protein database:

```sh
taf-blast-flow \
  --program blastp \
  --db-fasta proteins.fa \
  --query query_proteins.fa \
  --outdir protein-out
```

Run translated nucleotide queries against a protein database:

```sh
taf-blast-flow \
  --program blastx \
  --db-fasta proteins.fa \
  --query transcripts.fa \
  --outdir translated-out
```

## Arguments

```text
-d, --db-fasta PATH       required; FASTA used by makeblastdb
-q, --query PATH          required; FASTA query file used by the search command
--outdir DIR              required; all generated files are written here
-p, --program NAME        blastn, blastp, blastx, tblastn, or tblastx
                          default: blastn
--dbtype TYPE             auto, nucl, or prot
                          default: auto
--db-name NAME            database basename inside 02_intermediate/blastdb/
                          default: blastdb
--result-name NAME        result filename inside 03_results/
                          default: blast_hits.tsv
-f, --outfmt FMT          BLAST+ output format
                          default: 6
-t, --threads N           BLAST+ search threads
                          default: 1
--force                   reuse an existing output directory by replacing only
                          blast-flow's standard generated subdirectories/files
```

Advanced per-step passthrough:

```text
@makeblastdb-step: ... @:  appended to makeblastdb
@blast-step: ... @:        appended to the selected BLAST+ search command
```

Most users should rely on the stable parameters above. These `@step:` slots are
empty by default and only affect the named BLAST+ call site when explicitly
supplied. They are intended for native BLAST+ options that the flow does not
model as top-level arguments:

```sh
taf-blast-flow \
  --db-fasta subjects.fa \
  --query short_query.fa \
  --outdir short-out \
  @blast-step: -task blastn-short @:
```

The general syntax is documented in the
[TAFFISH Flow Developer Guide (English)](https://github.com/taffish/taffish-docs/blob/main/en/taf-flow-developer-guide.en.md)
and [TAFFISH Flow 开发者指南（中文）](https://github.com/taffish/taffish-docs/blob/main/zh/taf-flow-developer-guide.cn.md).

| Slot | Native call site | Typical use | Caution |
| --- | --- | --- | --- |
| `@makeblastdb-step: ... @:` | `makeblastdb` | Add indexing or parsing options such as `-parse_seqids` | Do not change flow-managed database output paths. |
| `@blast-step: ... @:` | `blastn`, `blastp`, `blastx`, `tblastn`, or `tblastx` | Add native search options such as `-task blastn-short`, `-max_target_seqs`, or scoring controls | Do not change flow-managed `-query`, `-db`, `-out`, `-outfmt`, or thread arguments unless you also accept the downstream provenance/reporting risk. |

Compatibility passthrough arguments are retained from `0.2.0-r1`:

```text
--makeblastdb-extra "ARGS"  appended to makeblastdb before @makeblastdb-step
--blast-extra "ARGS"        appended to the search command before @blast-step
```

Prefer the new `@step:` syntax for new workflows. If a legacy extra argument
value starts with `-`, use the equals form so TAFFISH treats the whole string as
the value:

```sh
taf-blast-flow --db-fasta subjects.fa --query query.fa --outdir blast-out --blast-extra="-task blastn-short"
```

## Output Directory

`--outdir` is required. The directory must not already exist unless `--force`
is set. All new flow-generated files are written under that directory:

```text
blast-out/
  00_inputs/
    input_files.tsv
  01_logs/
    flow.log
    steps/
      00_versions.log
      01_makeblastdb.log
      02_blast.log
  02_intermediate/
    blastdb/
      blastdb.*
  03_results/
    blast_hits.tsv
  04_reports/
    commands.sh
    versions.tsv
    methods.txt
    flow_summary.tsv
  run.manifest.json
```

`commands.sh` records the two key TAFFISH dependency commands. `versions.tsv`
records the flow version, `taf-blast` dependency version, and observed BLAST+
runtime version. `run.manifest.json` records inputs, parameters, dependency
versions, and output locations. `methods.txt` gives a short run description.

## Program Mapping

`--dbtype auto` chooses the database type from the selected program:

```text
blastn   -> nucl
blastp   -> prot
blastx   -> prot
tblastn  -> nucl
tblastx  -> nucl
```

The flow checks mismatched manual values, such as `--program blastp --dbtype
nucl`, and exits before running BLAST+. The automatic mapping is based only on
the selected program; it does not inspect the FASTA files.

## Flow Design

The flow performs three operational checks/steps:

```text
1. taf-blast-v2.17.0-r1 blastn -version
2. taf-blast-v2.17.0-r1 makeblastdb -in DB_FASTA -dbtype TYPE -out OUTDIR/02_intermediate/blastdb/DB_NAME [--makeblastdb-extra] [@makeblastdb-step]
3. taf-blast-v2.17.0-r1 PROGRAM -query QUERY -db OUTDIR/02_intermediate/blastdb/DB_NAME -out OUTDIR/03_results/RESULT_NAME -outfmt OUTFMT [--blast-extra] [@blast-step]
```

The database is rebuilt for each run. This flow is a small reproducible data
path, not a persistent database cache manager.

## Resources

Small tests need 1 CPU, less than 1 GB RAM, and a few MB of disk. Real runs
scale with the subject FASTA size, database type, BLAST output volume, and the
selected program. Plan for disk space for both the generated database in
`02_intermediate/blastdb/` and the final search output in `03_results/`.

`--threads` controls the BLAST+ search step. `makeblastdb` is still run as a
single database-build step through the `taf-blast` dependency.

## Scope And Boundaries

Use this flow when you want a simple, auditable local BLAST+ run from a FASTA
subject database and one query FASTA file.

Use `taf-blast` directly for workflows outside this boundary, including remote
database downloads with `update_blastdb.pl`, `blastdbcmd` inspection, database
aliasing, persistent database management, batching many query/database pairs,
or lower-level BLAST+ command control.

The flow does not download sequence data, databases, or reference resources at
runtime. It reads the FASTA inputs you provide and does not modify them.

Avoid double quotes in input paths, output paths, legacy extra arguments, and
`@step:` arguments because `run.manifest.json` is written by a POSIX shell
implementation. Avoid unusual shell metacharacters in advanced passthrough
arguments unless you have inspected `commands.sh`.

## Upstream

- Tool dependency: `taf-blast` 2.17.0-r1
- Upstream project: NCBI BLAST+
- Homepage: <https://blast.ncbi.nlm.nih.gov/>
- Documentation: <https://www.ncbi.nlm.nih.gov/books/NBK279690/>
- Citation: Camacho et al. 2009, doi:10.1186/1471-2105-10-421

## Maintainer Notes

Useful checks before publishing:

```sh
taf check
taf compile -- --db-fasta subjects.fa --query query.fa --outdir blast-out
tests/smoke.sh
taf publish --release --dry-run
```

The smoke test builds the flow, runs a tiny synthetic nucleotide example,
creates a local BLAST database with `makeblastdb`, searches it with
`blastn -task blastn-short` through `@blast-step:`, checks the expected
`query1 -> subject1` hit, verifies the standard provenance files, and checks
that the new `@step:` values are recorded. It does not download remote sequence
data and does not prove scientific correctness beyond that minimal path.

The flow repository files are licensed under Apache-2.0. NCBI BLAST+ and the
`taf-blast` dependency are distributed under their own upstream terms.
