#!/bin/bash

# This script runs featureCounts on all sorted BAM files to qunatify reads for different annotation types (CDS, rRNA, gene, pseudogene).
# USAGE: bash run_featureCounts.sh (if run as a bash script)

source config.sh

fCounts_dir=${OUTDIR}/featureCounts
mkdir -p $fCounts_dir

# featureCounts program: FEATURECOUNTS from config.sh, else featureCounts on the PATH
featureCounts=${FEATURECOUNTS:-featureCounts}
if ! command -v "$featureCounts" > /dev/null; then
    echo "ERROR: featureCounts not found. Install Subread or set FEATURECOUNTS in config.sh"
    exit 1
fi

bam_files=$(ls ${OUTDIR}/bowtie2/*.sorted.bam)

if [ ${#bam_files[@]} -eq 0 ]; then
    echo "ERROR: No BAM files found"
    exit 1
fi

echo "Running featureCounts on:"
echo "$bam_files"
echo "Using GFF attribute: ${GTF_ATTR} for $BACTERIA"

# Define output file paths for featureCounts results based on annotation types
cds_out=${fCounts_dir}/fcounts_CDS.txt
gene_out=${fCounts_dir}/fcounts_gene.txt
rRNA_out=${fCounts_dir}/fcounts_rRNA.txt
stableRNA_out=${fCounts_dir}/fcounts_stableRNA.txt
# pseudogene_out=${fcounts_dir}/fcounts_pseudogene.txt

# Run featureCounts for different annotation types
# `-p`: pair-end reads
# `--countReadPairs`: Count read pairs instead of individual reads
# `-T 4`: Use 4 threads
# `-t <feature>`: Type of feature to count (e.g., CDS, rRNA)
# `-g gene`: Group counts by the gene attribute in the GFF file (for p.meg, -g need to change to ID as not all genes have gene attributes
# `-O`: Allow reads to be assigned to overlapping features
# `--fraction`: Assign a fractional count to each feature if a read overlaps multiple features
# `-a ${gff}`: Input GFF annotation file
# `-o <output_file>`: Path to the output file
# `<input_files>`: List of BAM files to process
echo "Running featureCounts for CDS features"
$featureCounts -p --countReadPairs -T $THREADS -t CDS -g ${GTF_ATTR} -O --fraction -a ${GFF} -o ${cds_out} ${bam_files}
echo "Running featureCounts for rRNA features"
$featureCounts -p --countReadPairs -T $THREADS -t rRNA -g ${GTF_ATTR} -O --fraction -a ${GFF} -o ${rRNA_out} ${bam_files}
echo "Running featureCounts for gene features"
$featureCounts -p --countReadPairs -T $THREADS -t gene -g ${GTF_ATTR} -O --fraction -a ${GFF} -o ${gene_out} ${bam_files}
echo "Running featureCounts for stable ncRNA features (ncRNA, RNase_P_RNA, SRP_RNA, tmRNA -- e.g. ssrS/6S RNA, rnpB, ffs, ssrA)"
$featureCounts -p --countReadPairs -T $THREADS -t ncRNA,RNase_P_RNA,SRP_RNA,tmRNA -g ${GTF_ATTR} -O --fraction -a ${GFF} -o ${stableRNA_out} ${bam_files}
# $featureCounts -p --countReadPairs -T $THREADS -t pseudogene -g ${GTF_ATTR} -O --fraction -a ${GFF} -o ${pseudogene_out} ${bam_files}
echo "All done"