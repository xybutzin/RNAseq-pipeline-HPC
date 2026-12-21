# DESeq2 for one contrast. Run by the deseq2 rule (workflow/rules/de.smk).
#
# Snakemake provides an S4 object `snakemake` with this job's details:
#   snakemake@input[["counts"]], snakemake@output[["de_genes"]],
#   snakemake@params[["padj"]], snakemake@wildcards[["contrast"]], snakemake@log[[1]] ...
# so this script has no hard-coded paths.

# Send messages and errors to the rule's log file
log <- file(snakemake@log[[1]], open = "wt")
sink(log)
sink(log, type = "message")

suppressPackageStartupMessages(library(DESeq2))

# ----- Inputs ----------------------------------------------------------
# featureCounts table: a comment line, then Geneid Chr Start End Strand Length <one column per BAM>
fc <- read.delim(snakemake@input[["counts"]], comment.char = "#", check.names = FALSE)
counts <- as.matrix(fc[, -(1:6)])
rownames(counts) <- fc$Geneid
# Column names are BAM paths (results/bowtie2/C1.sorted.bam): keep the sample name
colnames(counts) <- sub("\\.sorted\\.bam$", "", basename(colnames(counts)))
# --fraction gives decimal counts; DESeq2 needs integers
counts <- round(counts)

coldata <- read.delim(snakemake@input[["samples"]], sep = "\t", comment.char = "#",
                      colClasses = "character")
rownames(coldata) <- coldata$sample
coldata <- coldata[colnames(counts), , drop = FALSE]   # same order as the count columns

# ----- Contrast --------------------------------------------------------
# From config: [column, test level, reference level], e.g. [condition, treated, control]
contrast <- unlist(snakemake@params[["contrast"]])
factor_col <- contrast[1]
if (!factor_col %in% colnames(coldata)) {
  stop("Column '", factor_col, "' is not in the sample sheet")
}
missing_levels <- setdiff(contrast[2:3], coldata[[factor_col]])
if (length(missing_levels) > 0) {
  stop("Level(s) not found in column '", factor_col, "': ", paste(missing_levels, collapse = ", "))
}
coldata[[factor_col]] <- relevel(factor(coldata[[factor_col]]), ref = contrast[3])

cat("Contrast:", snakemake@wildcards[["contrast"]], "=", contrast[2], "vs", contrast[3], "\n")
print(coldata)

# ----- DESeq2 ----------------------------------------------------------
dds <- DESeqDataSetFromMatrix(counts, coldata, design = as.formula(paste("~", factor_col)))
dds <- dds[rowSums(counts(dds)) > 0, ]   # drop genes with no reads at all
dds <- DESeq(dds)

res <- results(dds, contrast = contrast, alpha = snakemake@params[["padj"]])
summary(res)

res_df <- as.data.frame(res)
res_df <- cbind(gene = rownames(res_df), res_df)
res_df <- res_df[order(res_df$padj), ]
write.csv(res_df, snakemake@output[["all_genes"]], row.names = FALSE)

sig <- subset(res_df, !is.na(padj) &
                       padj < snakemake@params[["padj"]] &
                       abs(log2FoldChange) > snakemake@params[["log2fc"]])
write.csv(sig, snakemake@output[["de_genes"]], row.names = FALSE)
cat(nrow(sig), "DE genes (padj <", snakemake@params[["padj"]],
    ", |log2FC| >", snakemake@params[["log2fc"]], ")\n")
