# =================================
#  CHANGE THESEE SETTINGS 
# =================================

# choose between ecoli, pmeg
BACTERIA=ecoli
# Trimming option (true or false)
TRIM=false

# =========== PATHS ===========
# Path to the directory coontaining the input FASTQ files (R1 and R2)
SAMPLES_DIR=/path/to/fastq_files

# Path to the output directory where results will be stored
OUTDIR=/path/to/output_directory

# ===================================
# Do NOT CHANGE BELOW UNLESS YOU KNOW WHAT YOU ARE DOING
# ===================================

# ============ GENOME SELECTION ============
# Reference files live in genome/ at the top of this repository;
# create them with: bash setup_references.sh
PIPELINE_DIR=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
# # Define the paths to the genome index files and gene annotation file based on the selected bacteria
case "$BACTERIA" in
    ecoli)
        GENOME=${PIPELINE_DIR}/genome/index_genome/ecoli_mg1655/ecoli
        GFF=${PIPELINE_DIR}/genome/reference_genome/ecoli.gff3
        GTF_ATTR=gene
        ;;
    pmeg)
        GENOME=${PIPELINE_DIR}/genome/reference_genome/priestia_megaterium/indexed_genome/pmeg
        GFF=${PIPELINE_DIR}/genome/reference_genome/priestia_megaterium/GCF_000832985.gff
        GTF_ATTR=ID
        ;;
    *)
        echo "ERROR: Unknown BACTERIA type '$BACTERIA'"
        echo "Allowed: ecoli, pmeg"
        exit 1
        ;;
esac

# ============ ALIGNMENT MODE ============
if [ "$TRIM" = true ]; then
    ALIGN_MODE='--end-to-end'
    DO_TRIM=true
else
    ALIGN_MODE='--local'
    DO_TRIM=false
fi

# ============ SOFTWARE ============
# featureCounts (Subread): leave as is if it is on your PATH, or give the full path
FEATURECOUNTS=featureCounts

# =========== SLURM SETTINGS ===========
THREADS=4
MEM=64G
TIME=12:00:00
PARTITION=compute