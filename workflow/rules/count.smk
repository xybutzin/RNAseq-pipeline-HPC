# Gene/CDS/rRNA counting (featureCounts). From scripts/run_featureCounts.sh.


rule featurecounts:
    input:
        # ALL samples' BAMs. This is the step where the per-sample branches
        # join back together, so it cannot start until every alignment is done.
        # In the bash pipeline you waited and submitted this by hand.
        bams=expand("results/bowtie2/{sample}.sorted.bam", sample=SAMPLES),
        gff=GENOME_CFG["gff"],
    output:
        counts="results/featureCounts/fcounts_{feature}.txt",
        summary="results/featureCounts/fcounts_{feature}.txt.summary",
    params:
        # {feature} is a name from config "featurecounts"; look up its -t types
        types=lambda wc: config["featurecounts"][wc.feature],
        attribute=GENOME_CFG["gff_attribute"],
    log:
        "logs/featureCounts/{feature}.log",
    threads: 4
    resources:
        runtime=3 * 60,
    conda:
        "../envs/subread.yaml"
    shell:
        # -p --countReadPairs: count fragments (read pairs), not reads
        # -O --fraction: overlapping features share a read (fractional counts)
        "featureCounts -p --countReadPairs -T {threads} -t {params.types}"
        " -g {params.attribute} -O --fraction -a {input.gff}"
        " -o {output.counts} {input.bams} > {log} 2>&1"
