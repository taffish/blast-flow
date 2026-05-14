# blast-flow

TAFFISH flow for a common local [NCBI BLAST+](https://blast.ncbi.nlm.nih.gov/)
workflow: build a BLAST database from a FASTA file with `makeblastdb`, then
search it with a BLAST+ search command.

This flow depends on `taf-blast` 2.17.0-r1. It does not package BLAST+ itself;
instead, it composes the already published TAFFISH BLAST app with an exact
versioned dependency.

## Installation

Install from the public TAFFISH Hub index:

```sh
taf update
taf install blast-flow
```

Install the exact release:

```sh
taf install blast-flow 0.1.0-r2
```

For local testing before the flow is published to the public index:

```sh
taf install --from .
```

Installing the flow also installs its declared dependency:

```text
taf-blast = 2.17.0-r1
```

## Usage

Show TAFFISH app help:

```sh
taf-blast-flow --help
```

Run the default nucleotide workflow:

```sh
taf-blast-flow --db-fasta subjects.fa --query query.fa --out hits.tsv
taf-blast-flow -d subjects.fa -q query.fa -o hits.tsv
```

This builds a nucleotide BLAST database at `blast-flow-db/blastdb`, then runs
`blastn` and writes tabular output to `hits.tsv`.

Use a richer tabular output format:

```sh
taf-blast-flow \
  --db-fasta subjects.fa \
  --query query.fa \
  --out hits.tsv \
  --outfmt "6 qseqid sseqid pident length mismatch gapopen qstart qend sstart send evalue bitscore"
```

Use a BLAST task for short nucleotide queries:

```sh
taf-blast-flow \
  --db-fasta subjects.fa \
  --query short_query.fa \
  --out short_hits.tsv \
  --blast-extra="-task blastn-short"
```

Run a protein query against a protein database:

```sh
taf-blast-flow \
  --program blastp \
  --db-fasta proteins.fa \
  --query query_proteins.fa \
  --out protein_hits.tsv
```

Run translated nucleotide queries against a protein database:

```sh
taf-blast-flow \
  --program blastx \
  --db-fasta proteins.fa \
  --query transcripts.fa \
  --out translated_hits.tsv
```

Run protein queries against a translated nucleotide database:

```sh
taf-blast-flow \
  --program tblastn \
  --db-fasta transcripts.fa \
  --query proteins.fa \
  --out protein_vs_transcripts.tsv
```

## Arguments

```text
-d, --db-fasta PATH  required; FASTA file used by makeblastdb
-q, --query PATH     required; FASTA query file used by the search command
-p, --program NAME   blastn, blastp, blastx, tblastn, or tblastx; default: blastn
--dbtype TYPE        auto, nucl, or prot; default: auto
--db-prefix PFX      output prefix for database files; default: blast-flow-db/blastdb
-o, --out PATH       search result path; default: blast-flow.out.tsv
-f, --outfmt FMT     BLAST+ output format; default: 6
-t, --threads N      BLAST+ search threads; default: 1
```

Advanced passthrough arguments:

```text
--makeblastdb-extra "ARGS"  appended to makeblastdb
--blast-extra "ARGS"        appended to the selected BLAST+ search command
```

When an extra argument value starts with `-`, prefer the equals form so TAFFISH
treats the whole string as the value:

```sh
taf-blast-flow --db-fasta subjects.fa --query query.fa --blast-extra="-task blastn-short"
```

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

Avoid whitespace in input, database prefix, and output paths. BLAST+
command-line tools can handle some quoted paths, but `makeblastdb` is fragile
around whitespace in filenames.

## Package

```text
name: blast-flow
command: taf-blast-flow
version: 0.1.0-r2
kind: flow
dependency: taf-blast 2.17.0-r1
```

## Flow Design

The flow performs two steps:

```text
1. taf-blast-v2.17.0-r1 makeblastdb -in DB_FASTA -dbtype TYPE -out DB_PREFIX
2. taf-blast-v2.17.0-r1 PROGRAM -query QUERY -db DB_PREFIX -out OUT -outfmt OUTFMT
```

Database files are written under `--db-prefix` and kept on disk. The flow runs
`makeblastdb` every time; it is a simple reproducible workflow, not a database
cache manager.

Use `taf-blast` directly for workflows outside this boundary, including remote
database downloads with `update_blastdb.pl`, `blastdbcmd` inspection, database
aliasing, or complex multi-step BLAST database management.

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
taf compile -- --db-fasta subjects.fa --query query.fa
tests/smoke.sh
taf publish --release --dry-run
```

The smoke test uses tiny synthetic FASTA records, builds a temporary local
BLAST database, runs `blastn -task blastn-short`, and checks for the expected
`query1 -> subject1` hit. It does not download remote sequence data. By
default it uses Docker through `TAFFISH_CONTAINER_BACKEND=docker`; set
`TAFFISH_CONTAINER_BACKEND=podman` or another backend to override that.

A similar manual runtime check can be run with tiny FASTA files:

```sh
printf ">subject1\nACGTACGTACGTACGTACGT\n" > subjects.fa
printf ">query1\nACGTACGT\n" > query.fa
taf-blast-flow \
  --db-fasta subjects.fa \
  --query query.fa \
  --out hits.tsv \
  --outfmt "6 qseqid sseqid pident length" \
  --blast-extra="-task blastn-short"
```

The flow repository files are licensed under Apache-2.0. NCBI BLAST+ and the
`taf-blast` dependency are distributed under their own upstream terms.
