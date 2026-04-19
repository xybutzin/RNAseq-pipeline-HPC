#!/bin/bash
source config.sh

fq1=$1
fq2=$2
sample=$3

fastqc_out=${OUTDIR}/fastqc
outbam=${OUTDIR}/bowtie2/${sample}.sorted.bam
mkdir -p ${fastqc_out} ${OUTDIR}/bowtie2

# Load requred software modules
module load fastqc/0.12.1 
module load bowtie2/2.5.2
module load samtools/1.19

if [ "$DO_TRIM" = true ]; then
    module load fastp/0.24.0
fi

echo "Processing sample: ${sample}"
echo "TRIM: ${DO_TRIM}"
echo "ALIGN_MODE: ${ALIGN_MODE}"

# If trimming is enabled, run fastp to trim adapters and low-quality bases from the input FASTQ files, and save the trimmed files with a ".trimmed" suffix
if [ "$DO_TRIM" = true ]; then
    clean_fq1=${OUTDIR}/trimmed/${sample}_trimmed_R1_001.fastq.gz
    clean_fq2=${OUTDIR}/trimmed/${sample}_trimmed_R2_001.fastq.gz

    mkdir -p ${OUTDIR}/trimmed

    echo "Running fastp for $sample"

    fastp -i $fq1 -I $fq2 \
          -o $clean_fq1 -O $clean_fq2 \
          --detect_adapter_for_pe \
          --thread $THREADS \
          -h ${OUTDIR}/trimmed/${sample}_fastp_report.html \
          -j ${OUTDIR}/trimmed/${sample}_fastp_report.json

    fq1_use=$clean_fq1
    fq2_use=$clean_fq2
else
    fq1_use=$fq1
    fq2_use=$fq2
fi

# Run FastQC for quality control on the input FASTQ files and save results to the designated directory
echo "Running QC for ${sample}"
fastqc ${fq1} ${fq2} -o ${fastqc_out}
if [ "$DO_TRIM" = true ]; then
    fastqc ${fq1_use} ${fq2_use} -o ${fastqc_out}
fi


# Perform alignment with Bowtie2, specifying the genome index, input FASTQ files, and output SAM file
echo "Running alignment for ${sample}"
bowtie2 -p $THREADS $ALIGN_MODE --time -x ${GENOME} \
    -1 ${fq1_use} -2 ${fq2_use} |
samtools view -hbS - |
samtools sort -o ${outbam}

samtools index ${outbam}

echo "Done $sample"

