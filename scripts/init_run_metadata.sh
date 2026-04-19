#!/bin/bash

set -euo pipefail

source config.sh

# ===== Generate unique run ID =====
RUN_ID=$(date +%Y%m%d_%H%M%S)
export RUN_ID

# ===== Define output structure =====
export RUN_DIR=${OUTDIR}/run_${RUN_ID}
export META_DIR=${RUN_DIR}/run_metadata
export LOG_DIR=${RUN_DIR}/logs

mkdir -p ${META_DIR}
mkdir -p ${LOG_DIR}

echo "Run ID: $RUN_ID"
echo "Run directory: $RUN_DIR"

# ===== Save config =====
cp config.sh ${META_DIR}/config_${RUN_ID}.sh

# ===== Save scripts snapshot =====
mkdir -p ${META_DIR}/scripts
# cp *.sh ${META_DIR}/scripts/ 2>/dev/null || true
find . -maxdepth 1 -name "*.sh" ! -name "config*" -exec cp {} ${META_DIR}/scripts/ \;

# ===== Save git info (if repo exists) =====
if git rev-parse --is-inside-work-tree >/dev/null 2>&1; then
    git rev-parse HEAD > ${META_DIR}/git_commit.txt
    git status > ${META_DIR}/git_status.txt
else
    echo "Not a git repo" > ${META_DIR}/git_commit.txt
fi

# ===== Save module list =====
module list 2>&1 | tee ${META_DIR}/modules.txt

# # ===== Save tool versions =====
# {
#     echo "=== Tool Versions ==="
#     bowtie2 --version 2>/dev/null || echo "bowtie2 not found"
#     samtools --version 2>/dev/null || echo "samtools not found"
#     featureCounts -v 2>/dev/null || echo "featureCounts not found"
#     fastp --version 2>/dev/null || echo "fastp not found"
# } > ${META_DIR}/tool_versions.txt

# ===== Save reference info =====
echo "GENOME=${GENOME}" > ${META_DIR}/reference_info.txt
echo "GFF=${GFF}" >> ${META_DIR}/reference_info.txt

# Optional: checksum (very good practice)
if [ -f "$GFF" ]; then
    md5sum $GFF > ${META_DIR}/gff_md5.txt
fi

# ===== Save environment =====
env > ${META_DIR}/environment.txt

echo "Metadata logging complete."