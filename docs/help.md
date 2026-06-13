taf-blast-flow 0.3.0-r1

TAFFISH flow for a local BLAST+ run: build a BLAST database from a FASTA file
with makeblastdb, then search it with one BLAST+ search command.

Usage:
  taf-blast-flow [TAF-APP-OPTION]
  taf-blast-flow --db-fasta SUBJECT.fa --query QUERY.fa --outdir OUTDIR [ARGS...]
  taf-blast-flow -- --db-fasta SUBJECT.fa --query QUERY.fa --outdir OUTDIR [ARGS...]
  taf-blast-flow --compile --db-fasta SUBJECT.fa --query QUERY.fa --outdir OUTDIR

TAF app options:
  -h, --help       Show this help text
  -v, --version    Show package and command version
  --compile        Print generated shell code instead of running it
  --               Stop parsing TAFFISH wrapper options

Required flow arguments:
  -d, --db-fasta PATH  FASTA file used to build the local BLAST database
  -q, --query PATH     FASTA query file passed to the BLAST+ search command
  --outdir DIR         Output directory for all generated files

Flow arguments:
  -p, --program NAME   Search command: blastn, blastp, blastx, tblastn, tblastx
                       default: blastn
  --dbtype TYPE        Database type: auto, nucl, prot
                       default: auto
  --db-name NAME       Database basename inside 02_intermediate/blastdb/
                       default: blastdb
  --result-name NAME   Result filename inside 03_results/
                       default: blast_hits.tsv
  -f, --outfmt FMT     BLAST+ output format
                       default: 6
  -t, --threads N      Number of BLAST+ search threads
                       default: 1
  --force              Reuse an existing output directory by replacing only
                       blast-flow's standard generated paths

Advanced passthrough arguments:
  Optional expert slots for native BLAST+ parameters. They default to empty
  and are not needed for normal use.

  @makeblastdb-step: ... @:  Extra arguments appended to makeblastdb
  @blast-step: ... @:        Extra arguments appended to the search command

Compatibility passthrough arguments:
  --makeblastdb-extra "ARGS"  Legacy extra arguments appended to makeblastdb
  --blast-extra "ARGS"        Legacy extra arguments appended to search

Output directory:
  OUTDIR/00_inputs/input_files.tsv
  OUTDIR/01_logs/flow.log
  OUTDIR/01_logs/steps/00_versions.log
  OUTDIR/01_logs/steps/01_makeblastdb.log
  OUTDIR/01_logs/steps/02_blast.log
  OUTDIR/02_intermediate/blastdb/
  OUTDIR/03_results/blast_hits.tsv
  OUTDIR/04_reports/commands.sh
  OUTDIR/04_reports/versions.tsv
  OUTDIR/04_reports/methods.txt
  OUTDIR/04_reports/flow_summary.tsv
  OUTDIR/run.manifest.json

Examples:
  taf-blast-flow --db-fasta subjects.fa --query query.fa --outdir blast-out

  taf-blast-flow \
    --db-fasta subjects.fa \
    --query short.fa \
    --outdir short-out \
    --outfmt "6 qseqid sseqid pident length evalue bitscore" \
    @blast-step: -task blastn-short @:

  taf-blast-flow \
    --program blastp \
    --db-fasta proteins.fa \
    --query query_proteins.fa \
    --outdir protein-out

Program and database type mapping:
  blastn    -> nucl database
  blastp    -> prot database
  blastx    -> prot database
  tblastn   -> nucl database
  tblastx   -> nucl database

Notes:
  - This flow depends on taf-blast 2.17.0-r1 and calls exact versioned
    dependency commands.
  - OUTDIR is required. Existing OUTDIR is refused unless --force is set.
  - The database is rebuilt on each run and kept under 02_intermediate/blastdb/.
  - commands.sh, versions.tsv, methods.txt, flow_summary.tsv, and
    run.manifest.json are written for provenance.
  - --dbtype auto is based on --program; it does not inspect FASTA molecule
    types.
  - @makeblastdb-step: and @blast-step: are appended after the legacy
    --makeblastdb-extra and --blast-extra values.
  - When using legacy extra argument values that start with "-", prefer the
    equals form, such as --blast-extra="-task blastn-short".
  - Use taf-blast directly for remote database downloads, blastdbcmd
    inspection, database aliasing, persistent database management, or batching.

Detailed documentation:
  https://github.com/taffish/blast-flow

Dependency:
  taf-blast: 2.17.0-r1
