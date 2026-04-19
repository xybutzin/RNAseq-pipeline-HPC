# RNA-seq Pipeline (HPC)

This repository contains a configurable RNA-seq analysis pipeline designed for HPC enviroments using SLURM.

The pipeline performs:
* Optional read trimming (fastp)
* Quality check (fastqc)
* Read alignment (bowtie2)
* BAM processing (samtools)
* Gene/CDS quantification (featureCounts)


## Pipeline Overview
FASTQ → (optional fastp) → bowtie2 → sorted BAM → featureCounts → counts table


## Setup

### 1. Clone the repository

```
git clone https://github.com/xybutzin/RNAseq-pipeline-HPC.git
cd RNAseq-pipeline-HPC/scripts
```
### 2. Create your configuration file
```
cp config.template.sh config.sh
```
### 3. Edit config.sh
Update the following:
* Bacterial type (ecoli or pmeg)
* Trimming option (true/false)
* Input FASTQ directory
* Output directory

### 4. Running the Pipeline

#### Step 4.1: Run alignment (and optional trimming)
```
bash submit_alignment.sh
```
This step will:
* Initialize a new run directory (run_YYYYMMDD_HHMMSS) where the metadata will be saved
* Perform optional trimming
* QC
* Align reads using bowtie2
* Generate sorted BAM files

#### Step 4.2: Run featureCounts
```
bash submit_featureCounts.sh
```
This step will:
* Use BAM files to generate count matrices for CDS, rRNA, gene

## Output Structure
```text
results/ 
└── fastqc/
├── bowtie2/ 
├── featureCounts/ 
├── trimmed/ # if trimming enabled 
├── logs/ 
├── run_YYYYMMDD_HHMMSS/
    └── run_metadata/ 
        ├── config_*.sh 
        ├── scripts/ 
        ├── git_commit.txt 
        ├── modules.txt 
        ├── tool_versions.txt 
        └── reference_info.txt
```

## Configuration Options
### Bacterial type 
Controls annotation behavior in featureCounts:
* ecoli -> -g gene
* pmeg -> -g ID

### Trimming mode
TRIM=true # enables fastp + --end-to-end alignment
TRIM=false # skips trimming + uses --local alignment

### Reproducibility
Auto records configuration file used, pipeline script snapshot, Git commit ID, reference genome and annotation.

Author: Xuan Butzin
Date: 04-19-2026