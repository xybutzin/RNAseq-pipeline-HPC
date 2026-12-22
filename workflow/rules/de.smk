# Differential expression (DESeq2). One job per contrast in the config.


rule deseq2:
    input:
        counts=f"results/featureCounts/fcounts_{config['deseq2']['counts']}.txt",
        samples=config["samples"],
    output:
        all_genes="results/DESeq2/{contrast}_all_genes.csv",
        de_genes="results/DESeq2/{contrast}_DE_genes.csv",
    params:
        contrast=lambda wc: config["deseq2"]["contrasts"][wc.contrast],
        padj=config["deseq2"]["padj"],
        log2fc=config["deseq2"]["log2fc"],
        covariates=config["deseq2"].get("covariates", []),
        shrink=config["deseq2"].get("shrink", "none"),
        exclude=EXCLUDED,   # samples with exclude = yes in the sample sheet
    log:
        "logs/DESeq2/{contrast}.log",
    conda:
        "../envs/deseq2.yaml"
    # script: instead of shell: runs an R (or Python) script and hands it an
    # object called `snakemake` holding this job's input, output, params...
    script:
        "../scripts/deseq2.R"
