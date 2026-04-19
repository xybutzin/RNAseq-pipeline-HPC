# =================================
#  CHANGE THESEE SETTINGS 
# =================================

# choose between ecoli, pmeg
BACTERIA=ecoli
# Trimming option (true or false)
TRIM=false

# =========== PATHS ===========
# Path to the directory coontaining the input FASTQ files (R1 and R2)
SAMPLES_DIR=/scratch/jacks.local/nicholas.butzin/RNAseq-Pipeline/data/040726_manisha_submic/30-1309005458/00_fastq/ecoli

# Path to the output directory where results will be stored
OUTDIR=/scratch/jacks.local/nicholas.butzin/RNAseq-Pipeline/data/040726_manisha_submic/ecoli/results_metadata

# ===================================
# Do NOT CHANGE BELOW UNLESS YOU KNOW WHAT YOU ARE DOING
# ===================================

# ============ GENOME SELECTION ============
# # Define the paths to the genome index files and gene annotation file based on the selected bacteria
case "$BACTERIA" in
    ecoli)
        GENOME=/scratch/jacks.local/nicholas.butzin/RNAseq-Pipeline/genome/index_genome/ecoli_mg1655/ecoli
        GFF=/scratch/jacks.local/nicholas.butzin/RNAseq-Pipeline/genome/reference_genome/ecoli.gff3
        GTF_ATTR=gene
        ;;
    pmeg)
        GENOME=/mmfs1/scratch/jacks.local/nicholas.butzin/RNAseq-Pipeline/genome/priestia_megaterium/indexed_genome/priestia_megaterium
        GFF=/mmfs1/scratch/jacks.local/nicholas.butzin/RNAseq-Pipeline/genome/priestia_megaterium/Priestia_megaterium_GCF_006094495.gff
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

# =========== SLURM SETTINGS ===========
THREADS=4
MEM=64G
TIME=12:00:00
PARTITION=compute