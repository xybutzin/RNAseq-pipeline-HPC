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
### 2. Download and index the reference genomes
```
bash setup_references.sh          # E. coli MG1655 and P. megaterium
bash setup_references.sh ecoli    # or just one
```
This downloads each genome and its annotation from NCBI into `genome/` and builds the samtools and bowtie2 indexes. Genomes already set up are skipped.

### 3. Create your configuration file
```
cp config.template.sh config.sh
```
### 4. Edit config.sh
Update the following:
* Bacterial type (ecoli or pmeg)
* Trimming option (true/false)
* Input FASTQ directory
* Output directory

### 5. Running the Pipeline

#### Step 5.1: Run alignment (and optional trimming)
```
bash submit_alignment.sh
```
To run only some samples, or to give them more time (for example a rerun after a timeout), name them; a sample name is the FASTQ file name without `_R1_001.fastq.gz`:
```
bash submit_alignment.sh 1h 2h
bash submit_alignment.sh --time 24:00:00 1h
```
This step will:
* Initialize a new run directory (run_YYYYMMDD_HHMMSS) where the metadata will be saved
* Perform optional trimming
* QC
* Align reads using bowtie2
* Generate sorted BAM files

#### Step 5.2: Run featureCounts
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

## Additional Notes
1. `setup_references.sh` builds the bowtie2 and samtools indexes; to index another genome by hand:
```
bowtie2-build genome.fna indexed_genome/name
samtools faidx genome.fna
```
2. For *P. megaterium* the pipeline uses GCF_000832985.1 (not GCF_006094495) so gene locus IDs match BioCyc (*B. megaterium* NBRC 15308 = ATCC 14581).
3. featureCounts comes from Subread. If it is not on your PATH, set `FEATURECOUNTS` in `config.sh` to its full path.

Author: Xuan Butzin
Date: 04-19-2026