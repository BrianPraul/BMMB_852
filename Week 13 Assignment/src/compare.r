#!/usr/bin/env Rscript

# Compare the DESeq2 and edgeR results and list the genes called differently.
# A gene is called significant by a tool when its FDR is below the cutoff.
# A gene is called differently when one tool calls it significant and the
# other does not. The output shows the statistics from both tools.
#
# A gene that was removed by the count filter in one tool has no row in that
# tool's table. It counts as not significant there and its statistics are NA.
#
# When both tables have a status column (changed or unchanged), the output
# also shows which tool made the correct call.

# Input DESeq2 table, from deseq2.r.
DESEQ2_FILE = "deseq2.csv"

# Input edgeR table, from edger.r.
EDGER_FILE = "edger.csv"

# Output table of the genes called differently.
OUTPUT_FILE = "deseq2_vs_edger.csv"

# FDR cutoff for calling a gene significant.
PVAL = 0.05

# Install the optparse package automatically.
if(!require(optparse, quietly=T)){
  install.packages("optparse", repos="http://cran.us.r-project.org")
  library(optparse)
}

# Command line options.
option_list = list(

  make_option(c("-d", "--deseq2_file"), action="store", default=DESEQ2_FILE, dest="deseq2_file", type="character",
              help="input DESeq2 table [%default]"),

  make_option(c("-e", "--edger_file"), action="store", default=EDGER_FILE, dest="edger_file", type="character",
              help="input edgeR table [%default]"),

  make_option(c("-o", "--output"), action="store", default=OUTPUT_FILE, dest="output_file", type="character",
              help="output genes called differently [%default]"),

  make_option(c("-p", "--pval"), action="store", default=PVAL, dest="pval", type="double",
              help="FDR cutoff for a significant gene [%default]")
)

# Parse the options.
opt = parse_args(OptionParser(option_list=option_list))

# Set the values from the options.
deseq2_file = opt$deseq2_file
edger_file = opt$edger_file
output_file = opt$output_file
pval = opt$pval

cat("#\n")
cat("# Compare DESeq2 and edgeR calls\n")
cat("#\n")
cat("# Pass the -h flag to get help on parameters\n")

# The statistics shown for each tool.
stat_cols = c("baseMean", "baseMeanA", "baseMeanB", "log2FC", "PValue", "FDR")

# Read a result table and check that it has the columns we need.
read_results <- function(path) {
  cat("# Loading results from:", path, "\n")
  res <- read.csv(path, check.names = FALSE, strip.white = TRUE, stringsAsFactors = FALSE)
  missing <- setdiff(c("id", stat_cols), names(res))
  if (length(missing)) {
    stop("Missing columns in ", path, ": ", paste(missing, collapse = ", "))
  }
  if (anyDuplicated(res$id)) stop("Ids are not unique in ", path)
  res
}

# Keep the id and the statistics, with the tool name added to each column.
prefixed <- function(res, name) {
  out <- res[, c("id", stat_cols), drop = FALSE]
  names(out)[-1] <- paste(name, stat_cols, sep = "_")
  out
}

deseq2 <- read_results(deseq2_file)
edger <- read_results(edger_file)

# One row per gene that either tool reported.
both <- merge(prefixed(deseq2, "deseq2"), prefixed(edger, "edger"), by = "id", all = TRUE)

# Known state of each gene, when both tables carry it.
has_status <- all(c("status") %in% names(deseq2)) && all(c("status") %in% names(edger))
if (has_status) {
  known <- rbind(deseq2[, c("id", "status")], edger[, c("id", "status")])
  known <- known[!duplicated(known$id), ]
  both$status <- known$status[match(both$id, known$id)]
}

# A missing FDR means the gene was not tested, so it is not significant.
sig_deseq2 <- !is.na(both$deseq2_FDR) & both$deseq2_FDR < pval
sig_edger <- !is.na(both$edger_FDR) & both$edger_FDR < pval

n_all <- nrow(both)
n_both <- sum(sig_deseq2 & sig_edger)
n_only_deseq2 <- sum(sig_deseq2 & !sig_edger)
n_only_edger <- sum(!sig_deseq2 & sig_edger)
n_neither <- sum(!sig_deseq2 & !sig_edger)

cat("# FDR cutoff:", pval, "\n")
cat("# Genes in either table:", n_all, "\n")
cat("# Genes in the DESeq2 table:", nrow(deseq2), "\n")
cat("# Genes in the edgeR table:", nrow(edger), "\n")
cat("# Significant in both:", n_both, "\n")
cat("# Significant only in DESeq2:", n_only_deseq2, "\n")
cat("# Significant only in edgeR:", n_only_edger, "\n")
cat("# Significant in neither:", n_neither, "\n")

# Keep the genes called differently.
differs <- sig_deseq2 != sig_edger
diff <- both[differs, , drop = FALSE]
sig_d <- sig_deseq2[differs]

# The tool that called the gene significant.
diff$called_significant_by <- ifelse(sig_d, "deseq2", "edger")

# The tool that was right. The tool that called a changed gene significant is
# right. For an unchanged gene the tool that did not call it is right.
lead_cols <- c("id", "called_significant_by")
if (has_status) {
  changed <- diff$status == "changed"
  diff$correct_tool <- ifelse(changed, diff$called_significant_by,
                       ifelse(diff$called_significant_by == "deseq2", "edger", "deseq2"))
  lead_cols <- c("id", "status", "called_significant_by", "correct_tool")

  cat("# Called differently:", nrow(diff), "\n")
  cat("# DESeq2 correct:", sum(diff$correct_tool == "deseq2"), "\n")
  cat("# edgeR correct:", sum(diff$correct_tool == "edger"), "\n")
} else {
  cat("# Called differently:", nrow(diff), "\n")
}

# Column order: gene info, then DESeq2 statistics, then edgeR statistics.
diff <- diff[, c(lead_cols, paste("deseq2", stat_cols, sep = "_"), paste("edger", stat_cols, sep = "_")), drop = FALSE]

# Strongest evidence first, using the smaller of the two FDR values.
best_fdr <- pmin(diff$deseq2_FDR, diff$edger_FDR, na.rm = TRUE)
diff <- diff[order(best_fdr), , drop = FALSE]

dir.create(dirname(output_file), showWarnings = FALSE, recursive = TRUE)
cat("# Saving genes called differently to:", output_file, "\n")
write.csv(diff, output_file, row.names = FALSE, quote = FALSE)
