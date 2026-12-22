# Reference index, alignment, BAM index.
# Commands come from scripts/setup_references.sh and scripts/align_one.sh.


rule bowtie2_build:
    input:
        # A lambda is a short input function: the FASTA of whichever genome
        # the {genome} wildcard names.
        fasta=lambda wc: config["genomes"][wc.genome]["fasta"],
    output:
        # multiext() = the same prefix with several endings. Listing all six
        # index files means Snakemake knows the whole index is made here.
        multiext(
            "resources/index/{genome}/{genome}",
            ".1.bt2", ".2.bt2", ".3.bt2", ".4.bt2", ".rev.1.bt2", ".rev.2.bt2",
        ),
    params:
        # params: values for the command that are not files
        prefix="resources/index/{genome}/{genome}",
    log:
        "logs/bowtie2_build/{genome}.log",
    threads: 4
    conda:
        "../envs/align.yaml"     # path is relative to THIS .smk file
    shell:
        "bowtie2-build --threads {threads} {input.fasta} {params.prefix} > {log} 2>&1"


rule align:
    input:
        # unpack() turns the dict from reads_for_alignment into named inputs,
        # so the command can use {input.r1} and {input.r2}.
        unpack(reads_for_alignment),
        index=multiext(
            f"resources/index/{GENOME}/{GENOME}",
            ".1.bt2", ".2.bt2", ".3.bt2", ".4.bt2", ".rev.1.bt2", ".rev.2.bt2",
        ),
    output:
        # Needed only by featurecounts (and bam_index); see keep: in the config
        bam=maybe_temp("results/bowtie2/{sample}.sorted.bam", KEEP.get("bam", True)),
    params:
        prefix=f"resources/index/{GENOME}/{GENOME}",
        # TRIM=true -> --end-to-end ; TRIM=false -> --local (as in config.sh)
        mode="--end-to-end" if config["trim"] else "--local",
    log:
        # bowtie2 prints its alignment rate to stderr; keep it per sample
        "logs/bowtie2/{sample}.log",
    threads: 4
    resources:
        mem_mb=8000,
        runtime=12 * 60,     # minutes; used by SLURM later, ignored locally
    conda:
        "../envs/align.yaml"
    shell:
        "(bowtie2 -p {threads} {params.mode} -x {params.prefix}"
        " -1 {input.r1} -2 {input.r2}"
        " | samtools sort -@ {threads} -o {output.bam} -) 2> {log}"


rule bam_index:
    input:
        "results/bowtie2/{sample}.sorted.bam",
    output:
        "results/bowtie2/{sample}.sorted.bam.bai",
    log:
        "logs/bam_index/{sample}.log",
    conda:
        "../envs/align.yaml"
    shell:
        "samtools index {input} 2> {log}"
