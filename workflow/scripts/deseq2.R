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

# Samples marked exclude = yes are in the count table but not in the analysis
exclude <- unlist(snakemake@params[["exclude"]])   # NULL when none are excluded
if (length(exclude) > 0) {
  cat("Left out (exclude = yes in the sample sheet):", exclude, "\n")
  use <- !colnames(counts) %in% exclude
  counts <- counts[, use, drop = FALSE]
  coldata <- coldata[use, , drop = FALSE]
}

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

# ----- Design ----------------------------------------------------------
# Covariates (e.g. batch) go first and the tested column last:
# ~ batch + condition  = "compare conditions after removing the batch effect".
covariates <- unlist(snakemake@params[["covariates"]])   # NULL when the list is empty
for (cv in covariates) {
  if (!cv %in% colnames(coldata)) stop("Covariate '", cv, "' is not in the sample sheet")
  coldata[[cv]] <- factor(coldata[[cv]])
  if (nlevels(coldata[[cv]]) < 2) stop("Covariate '", cv, "' has only one value; remove it from covariates")
}
design <- as.formula(paste("~", paste(c(covariates, factor_col), collapse = " + ")))
cat("Design:", deparse(design), "\n")
print(table(coldata[, c(covariates, factor_col), drop = FALSE]))

# Each condition must appear in more than one batch, or batch and condition
# can't be told apart (the design is "not full rank").
mm <- model.matrix(design, coldata)
if (qr(mm)$rank < ncol(mm)) {
  stop("Design ", deparse(design), " can't be fitted: a covariate is confounded with '",
       factor_col, "' (see the table above). Every condition must appear in more than one batch.")
}
# DESeq2 also needs more samples than coefficients, to estimate the variation between replicates.
if (nrow(mm) <= ncol(mm)) {
  stop("Design ", deparse(design), " has ", ncol(mm), " coefficients but only ", nrow(mm),
       " samples: too few replicates. Drop a covariate or add samples.")
}

# ----- DESeq2 ----------------------------------------------------------
dds <- DESeqDataSetFromMatrix(counts, coldata, design = design)
dds <- dds[rowSums(counts(dds)) > 0, ]   # drop genes with no reads at all
dds <- DESeq(dds)

res <- results(dds, contrast = contrast, alpha = snakemake@params[["padj"]])
summary(res)

# ----- Optional fold-change shrinkage ----------------------------------
# apeglm pulls noisy fold changes of low-count genes toward 0. pvalue/padj
# are not changed; only log2FoldChange (and lfcSE) are. The unshrunken value
# is kept as log2FoldChange_MLE. The DE filter below uses log2FoldChange,
# so with shrinkage on it filters on the shrunken value.
shrink <- snakemake@params[["shrink"]]
if (!shrink %in% c("none", "apeglm")) {
  stop("deseq2: shrink must be 'apeglm' or 'none', not '", shrink, "'")
}
if (shrink == "apeglm") {
  # apeglm needs a coefficient name, not a contrast. Because the reference
  # level was set with relevel() above, the name is <column>_<test>_vs_<ref>.
  # make.names() turns characters DESeq2 can't use (e.g. "-") into ".", as DESeq2 does.
  coef_name <- make.names(paste0(factor_col, "_", contrast[2], "_vs_", contrast[3]))
  cat("Coefficients:", resultsNames(dds), "\n")
  if (!coef_name %in% resultsNames(dds)) {
    stop("Coefficient '", coef_name, "' not found in resultsNames(dds)")
  }
  res_shr <- lfcShrink(dds, coef = coef_name, type = "apeglm", quiet = TRUE)
  res$log2FoldChange_MLE <- res$log2FoldChange
  res$log2FoldChange <- res_shr$log2FoldChange
  res$lfcSE <- res_shr$lfcSE
}

res_df <- as.data.frame(res)
res_df <- cbind(gene = rownames(res_df), res_df)
res_df <- res_df[order(res_df$padj), ]
write.csv(res_df, snakemake@output[["all_genes"]], row.names = FALSE)

sig <- subset(res_df, !is.na(padj) &
                       padj < snakemake@params[["padj"]] &
                       abs(log2FoldChange) > snakemake@params[["log2fc"]])
write.csv(sig, snakemake@output[["de_genes"]], row.names = FALSE)
cat(nrow(sig), "DE genes (padj <", snakemake@params[["padj"]],
    ", |log2FC| >", snakemake@params[["log2fc"]],
    if (shrink == "apeglm") ", shrunken with apeglm)\n" else ", not shrunken)\n")
