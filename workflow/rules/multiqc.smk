# MultiQC rule

def multiqc_input():
    # FastQC (raw + trimmed)       
    qc_files = expand("results/fastqc/{stage}/{sample}_{read}_fastqc.zip",
                        stage=["raw", "trimmed"] if config["trim"] else ["raw"],
                        sample=SAMPLES, 
                        read=["R1", "R2"],)
    # fastp
    if config["trim"]:
        qc_files += expand("results/trimmed/{sample}_fastp.json",
                        sample=SAMPLES,)
    # bowtie2 logs
    qc_files += expand("logs/bowtie2/{sample}.log", sample=SAMPLES)
    # featureCounts summary: only the table chosen in the config
    fc = config["multiqc"]["featurecounts"]
    qc_files += [f"results/featureCounts/fcounts_{fc}.txt.summary"]
    return qc_files

rule multiqc:
    input:
        multiqc_input(),
    output:
        html="results/multiqc/multiqc_report.html",
    log:
        "logs/multiqc/multiqc.log",
    conda:
        "../envs/multiqc.yaml"
    shell:
        "multiqc --force -o results/multiqc -n multiqc_report.html {input} > {log} 2>&1" 

