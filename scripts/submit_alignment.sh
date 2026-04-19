#!/bin/bash
source config.sh

bash init_run_metadata.sh

mkdir -p ${OUTDIR}/bowtie2

# Loop through all R1 FASTQ files in the specified directory
for fq1 in ${SAMPLES_DIR}/*_R1_001.fastq.gz
do
    # Derive the corresponding fq2 file name by replacing "_R1_001.fastq.gz" with "_R2_001.fastq.gz"
    fq2="${fq1/_R1_001.fastq.gz/_R2_001.fastq.gz}"
    sample=$(basename ${fq1} _R1_001.fastq.gz)
    
    # echo "Submitting job for: $(basename "$fq1") and $(basename "$fq2")"
    echo "Submitting job for: $sample"
    # Submit a job to SLURM for RNA-seq analysis
    sbatch -p $PARTITION -t $TIME -c $THREADS --mem $MEM \
    --job-name align_${sample} \
    --output ${OUTDIR}/logs/${sample}_%j.log \
    --error ${OUTDIR}/logs/${sample}_%j.err \
    --wrap="bash align_one.sh ${fq1} ${fq2} ${sample}"
    
    # Add a brief delay to avoid overloading the job scheduler
    sleep 2
done 
