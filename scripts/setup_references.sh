#!/bin/bash
# Download reference genomes from NCBI and build the indexes the pipeline needs.
#
# Usage (from the scripts/ folder):
#   bash setup_references.sh            # both genomes
#   bash setup_references.sh ecoli      # E. coli K-12 MG1655 only
#   bash setup_references.sh pmeg       # Priestia megaterium GCF_000832985.1 only
#   bash setup_references.sh --force    # re-download even if files exist
#
# Files are written to ../genome/ in the layout config.template.sh expects.
# Genomes that are already there are skipped unless --force is given.
set -euo pipefail

cd "$(dirname "$0")/.."
GENOME_DIR=$PWD/genome

which_genomes=all
force=false
for arg in "$@"; do
    case "$arg" in
        ecoli|pmeg|all) which_genomes=$arg ;;
        -f|--force) force=true ;;
        -h|--help) sed -n '2,11p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
        *) echo "Error: unknown argument $arg (use ecoli, pmeg, all or --force)" >&2; exit 1 ;;
    esac
done

module load bowtie2/2.5.2
module load samtools/1.19

# setup <NCBI assembly accession> <fasta path> <gff path> <bowtie2 index prefix>
setup() {
    local acc=$1 fasta=$2 gff=$3 index=$4 tmp
    if [ -f "$fasta" ] && [ -f "$gff" ] && [ -f "${index}.1.bt2" ] && [ "$force" = false ]; then
        echo "$acc: already set up, skipping (use --force to redo)"
        return
    fi

    echo "$acc: downloading genome and annotation from NCBI"
    tmp=$(mktemp -d)
    curl -fsSL -o "$tmp/ref.zip" \
        "https://api.ncbi.nlm.nih.gov/datasets/v2/genome/accession/${acc}/download?include_annotation_type=GENOME_FASTA&include_annotation_type=GENOME_GFF"
    unzip -q "$tmp/ref.zip" -d "$tmp"

    mkdir -p "$(dirname "$fasta")" "$(dirname "$gff")" "$(dirname "$index")"
    cat "$tmp"/ncbi_dataset/data/"$acc"/*_genomic.fna > "$fasta"
    cp "$tmp"/ncbi_dataset/data/"$acc"/genomic.gff "$gff"
    rm -rf "$tmp"

    echo "$acc: indexing"
    samtools faidx "$fasta"
    bowtie2-build -q "$fasta" "$index"
    echo "$acc: done"
}

if [ "$which_genomes" = ecoli ] || [ "$which_genomes" = all ]; then
    setup GCF_000005845.2 \
        "$GENOME_DIR/reference_genome/ecoli.fasta" \
        "$GENOME_DIR/reference_genome/ecoli.gff3" \
        "$GENOME_DIR/index_genome/ecoli_mg1655/ecoli"
fi

if [ "$which_genomes" = pmeg ] || [ "$which_genomes" = all ]; then
    setup GCF_000832985.1 \
        "$GENOME_DIR/reference_genome/priestia_megaterium/GCF_000832985.1_ASM83298v1_genomic.fna" \
        "$GENOME_DIR/reference_genome/priestia_megaterium/GCF_000832985.gff" \
        "$GENOME_DIR/reference_genome/priestia_megaterium/indexed_genome/pmeg"
fi
