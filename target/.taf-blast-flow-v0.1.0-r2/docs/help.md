taf-blast-flow 0.1.0-r2

TAFFISH flow for a common local BLAST+ workflow: build a BLAST database from a
FASTA file with makeblastdb, then search it with one BLAST+ search command.

Usage:
  taf-blast-flow [TAF-APP-OPTION]
  taf-blast-flow --db-fasta SUBJECT.fa --query QUERY.fa [FLOW-ARGS...]
  taf-blast-flow -- --db-fasta SUBJECT.fa --query QUERY.fa [FLOW-ARGS...]
  taf-blast-flow --compile --db-fasta SUBJECT.fa --query QUERY.fa [FLOW-ARGS...]

TAF app options:
  -h, --help       Show this help text
  -v, --version    Show package and command version
  --compile        Print generated shell code instead of running it
  --               Stop parsing TAFFISH wrapper options

Required flow arguments:
  -d, --db-fasta PATH  FASTA file used to build the local BLAST database
  -q, --query PATH     FASTA query file passed to the BLAST+ search command

Flow arguments:
  -p, --program NAME   Search command: blastn, blastp, blastx, tblastn, tblastx
                       default: blastn
  --dbtype TYPE        Database type: auto, nucl, prot
                       default: auto
  --db-prefix PFX      Output prefix for makeblastdb database files
                       default: blast-flow-db/blastdb
  -o, --out PATH       Search result path
                       default: blast-flow.out.tsv
  -f, --outfmt FMT     BLAST+ output format
                       default: 6
  -t, --threads N      Number of BLAST+ search threads
                       default: 1

Advanced passthrough arguments:
  --makeblastdb-extra "ARGS"  Extra arguments appended to makeblastdb
  --blast-extra "ARGS"        Extra arguments appended to the search command

Program and database type mapping:
  blastn    -> nucl database
  blastp    -> prot database
  blastx    -> prot database
  tblastn   -> nucl database
  tblastx   -> nucl database

Examples:
  taf-blast-flow --db-fasta subjects.fa --query query.fa --out hits.tsv

  taf-blast-flow -d subjects.fa -q query.fa -o hits.tsv

  taf-blast-flow \
    --db-fasta subjects.fa \
    --query short.fa \
    --out hits.tsv \
    --outfmt "6 qseqid sseqid pident length evalue bitscore" \
    --blast-extra="-task blastn-short"

  taf-blast-flow \
    --program blastp \
    --db-fasta proteins.fa \
    --query query_proteins.fa \
    --out protein_hits.tsv

  taf-blast-flow \
    --program blastx \
    --db-fasta proteins.fa \
    --query transcripts.fa \
    --out translated_hits.tsv

Notes:
  - This flow depends on taf-blast 2.17.0-r1 and calls it with exact versioned
    commands.
  - The database is rebuilt at --db-prefix every time the flow runs. Database
    files are kept on disk so they can be inspected or reused manually.
  - Avoid whitespace in input, database prefix, and output paths. BLAST+
    command-line tools can handle some quoted paths, but makeblastdb is
    fragile around whitespace in filenames.
  - --dbtype auto is based on the selected --program. It does not inspect FASTA
    molecule types.
  - When an extra argument value starts with "-", prefer the equals form, such
    as --blast-extra="-task blastn-short".
  - Use taf-blast directly for remote BLAST database downloads, blastdbcmd
    inspection, database aliasing, or multi-step database management.

Dependency:
  taf-blast: 2.17.0-r1
