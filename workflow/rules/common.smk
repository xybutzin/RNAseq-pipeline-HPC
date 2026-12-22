# Shared setup: read the sample sheet, and helper functions used by rules.
# This is plain Python. It runs once, when Snakemake reads the workflow,
# before any job starts.

import os
import pandas as pd


# ----- Sample sheet ---------------------------------------------------
samples = pd.read_csv(config["samples"], sep="\t", dtype=str, comment="#").set_index(
    "sample", drop=False
)
SAMPLES = samples["sample"].tolist()

# Optional column "exclude": write yes for a bad sample. It still goes through
# QC, alignment and counting (so you can see in MultiQC why it is bad), but
# DESeq2 leaves it out. Empty or no = use the sample.
if "exclude" in samples.columns:
    _excl = samples["exclude"].fillna("").str.strip().str.lower()
    _bad = sorted(set(_excl) - {"", "yes", "no"})
    if _bad:
        raise ValueError(f"exclude column: use yes, no or leave empty (found {_bad})")
    EXCLUDED = samples.loc[_excl == "yes", "sample"].tolist()
else:
    EXCLUDED = []
if len(EXCLUDED) == len(SAMPLES):
    raise ValueError("every sample has exclude = yes: nothing is left for DESeq2")

# Fail early with a clear message instead of halfway through a run.
_missing = [
    f
    for s in SAMPLES
    for f in (
        os.path.join(config["reads"]["dir"], s + config["reads"]["r1_suffix"]),
        os.path.join(config["reads"]["dir"], s + config["reads"]["r2_suffix"]),
    )
    if not os.path.exists(f)
]
if _missing:
    raise ValueError("FASTQ files listed in the sample sheet were not found:\n  " + "\n  ".join(_missing))


# ----- Genome ---------------------------------------------------------
GENOME = config["genome"]
if GENOME not in config["genomes"]:
    raise ValueError(f"genome '{GENOME}' is not listed under 'genomes' in the config")
GENOME_CFG = config["genomes"][GENOME]

if config["multiqc"]["featurecounts"] not in config["featurecounts"]:
    raise ValueError(
        f"multiqc: featurecounts must be one of {list(config['featurecounts'])}"
    )

# ----- Large intermediate files ---------------------------------------
# keep: false -> the file is marked temp(): Snakemake deletes it as soon as
# every job that reads it has finished. Missing key -> keep (old behaviour).
KEEP = config.get("keep", {})


def maybe_temp(path, keep):
    """Wrap an output path in temp() unless we were asked to keep it."""
    return path if keep else temp(path)


# ----- Wildcard constraints -------------------------------------------
# A wildcard matches ".+" by default, which can be greedy: in
# "results/bowtie2/{sample}.sorted.bam", {sample} could swallow a dot.
# Restricting it to the actual sample names removes all ambiguity.
wildcard_constraints:
    sample="|".join(SAMPLES),
    read="R1|R2",


# ----- Input functions ------------------------------------------------
# An input function receives the job's wildcards and returns file path(s).
# Use one whenever the input can't be written as a simple pattern.


def raw_reads(wildcards):
    """The original FASTQ pair of one sample, as a dict {r1:..., r2:...}."""
    d = config["reads"]
    return {
        "r1": os.path.join(d["dir"], wildcards.sample + d["r1_suffix"]),
        "r2": os.path.join(d["dir"], wildcards.sample + d["r2_suffix"]),
    }


def reads_for_alignment(wildcards):
    """Trimmed reads if trim: true, otherwise the raw reads.
    Because of this function, the fastp jobs only exist when trimming is on:
    nothing asks for the trimmed files otherwise."""
    if config["trim"]:
        return {
            "r1": f"results/trimmed/{wildcards.sample}_R1.fastq.gz",
            "r2": f"results/trimmed/{wildcards.sample}_R2.fastq.gz",
        }
    return raw_reads(wildcards)


# ----- Final outputs --------------------------------------------------
def all_outputs():
    """Everything `rule all` asks for. Snakemake works backwards from these."""
    out = expand("results/featureCounts/fcounts_{feature}.txt", feature=config["featurecounts"])
    if KEEP.get("bam", True):
        # A .bai is only useful next to its BAM (e.g. to view it in IGV)
        out += expand("results/bowtie2/{sample}.sorted.bam.bai", sample=SAMPLES)
    out += expand(
        "results/fastqc/{stage}/{sample}_{read}_fastqc.html",
        stage=["raw", "trimmed"] if config["trim"] else ["raw"],
        sample=SAMPLES,
        read=["R1", "R2"],
    )
    out += ["results/multiqc/multiqc_report.html"]
    out += expand(
        "results/DESeq2/{contrast}_{kind}.csv",
        contrast=config["deseq2"]["contrasts"],
        kind=["all_genes", "DE_genes"],
    )
    return out
