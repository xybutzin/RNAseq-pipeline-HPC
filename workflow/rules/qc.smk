# Optional trimming (fastp) and read QC (FastQC).


rule fastp:
    input:
        unpack(raw_reads),
    output:
        # Needed only by align and fastqc (trimmed); see keep: in the config
        r1=maybe_temp("results/trimmed/{sample}_R1.fastq.gz", KEEP.get("trimmed_fastq", True)),
        r2=maybe_temp("results/trimmed/{sample}_R2.fastq.gz", KEEP.get("trimmed_fastq", True)),
        html="results/trimmed/{sample}_fastp.html",
        json="results/trimmed/{sample}_fastp.json",
    log:
        "logs/fastp/{sample}.log",
    threads: 4
    conda:
        "../envs/qc.yaml"
    shell:
        "fastp -i {input.r1} -I {input.r2} -o {output.r1} -O {output.r2}"
        " --detect_adapter_for_pe --thread {threads}"
        " -h {output.html} -j {output.json} > {log} 2>&1"


def fastqc_input(wildcards):
    """{stage} is raw or trimmed, {read} is R1 or R2: pick the one FASTQ file."""
    if wildcards.stage == "trimmed":
        return f"results/trimmed/{wildcards.sample}_{wildcards.read}.fastq.gz"
    return raw_reads(wildcards)[wildcards.read.lower()]   # "R1" -> "r1"


# One job per FASTQ file, so 3 samples x 2 reads run in parallel.
# FastQC names its output after the input file, which differs between raw and
# trimmed reads. So it writes into a temporary folder (a shadow directory)
# and we move the result to a fixed, predictable name.
rule fastqc:
    input:
        fastqc_input,
    output:
        html="results/fastqc/{stage}/{sample}_{read}_fastqc.html",
        zip="results/fastqc/{stage}/{sample}_{read}_fastqc.zip",
    wildcard_constraints:
        stage="raw|trimmed",
    log:
        "logs/fastqc/{stage}/{sample}_{read}.log",
    shadow:
        "minimal"   # run inside a private scratch dir; only declared outputs are kept
    conda:
        "../envs/qc.yaml"
    shell:
        "mkdir -p tmp_fastqc && fastqc --quiet -o tmp_fastqc {input} > {log} 2>&1"
        " && mv tmp_fastqc/*_fastqc.html {output.html}"
        " && mv tmp_fastqc/*_fastqc.zip {output.zip}"
