#!/bin/bash
# Submit one SLURM alignment job per sample.
#
# Usage:
#   bash submit_alignment.sh                          # all samples in SAMPLES_DIR
#   bash submit_alignment.sh 1h 2h                    # only these samples
#   bash submit_alignment.sh --time 24:00:00 1h       # rerun a sample with more time
#
# A sample name is the FASTQ file name without "_R1_001.fastq.gz".
# Without --time, the job time limit is TIME from config.sh.
source config.sh

usage() { sed -n '2,10p' "$0" | sed 's/^# \{0,1\}//'; }

job_time=$TIME
samples=()
while [ $# -gt 0 ]; do
    case "$1" in
        -t|--time)
            [ -n "$2" ] || { echo "Error: $1 needs a value such as 12:00:00" >&2; exit 1; }
            job_time=$2; shift 2 ;;
        -h|--help)
            usage; exit 0 ;;
        -*)
            echo "Error: unknown option $1" >&2; usage >&2; exit 1 ;;
        *)
            samples+=("$1"); shift ;;
    esac
done

bash init_run_metadata.sh

mkdir -p ${OUTDIR}/bowtie2

# No sample names given: use every R1 FASTQ file in SAMPLES_DIR
if [ ${#samples[@]} -eq 0 ]; then
    for fq1 in ${SAMPLES_DIR}/*_R1_001.fastq.gz; do
        samples+=("$(basename ${fq1} _R1_001.fastq.gz)")
    done
fi

for sample in "${samples[@]}"
do
    fq1=${SAMPLES_DIR}/${sample}_R1_001.fastq.gz
    fq2=${SAMPLES_DIR}/${sample}_R2_001.fastq.gz
    if [ ! -f "$fq1" ] || [ ! -f "$fq2" ]; then
        echo "Skipping $sample: missing $fq1 or $fq2" >&2
        continue
    fi

    echo "Submitting job for: $sample (time limit $job_time)"
    sbatch -p $PARTITION -t $job_time -c $THREADS --mem $MEM \
    --job-name align_${sample} \
    --output ${OUTDIR}/logs/${sample}_%j.log \
    --error ${OUTDIR}/logs/${sample}_%j.err \
    --wrap="bash align_one.sh ${fq1} ${fq2} ${sample}"

    # Add a brief delay to avoid overloading the job scheduler
    sleep 2
done
