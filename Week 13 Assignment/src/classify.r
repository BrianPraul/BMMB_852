#!/usr/bin/env Rscript

# Classify genes as TP, FP, TN or FN.
# The known state of each gene comes from the status column of the simulated
# counts file ("changed" or "unchanged"). The called state comes from the FDR
# column of a differential expression table (edger.r or deseq2.r output).
#
# TP: changed   and FDR <  cutoff
# FP: unchanged and FDR <  cutoff
# TN: unchanged and FDR >= cutoff
# FN: changed   and FDR >= cutoff
#
# Genes removed by the count filter have no FDR in the results table.
# By default they are treated as not significant (TN or FN) and are marked
# tested = FALSE in the output. Use --tested_only to leave them out instead.

# Input simulated counts with the known gene status. Columns: id, status.
COUNT_FILE = "counts.csv"

# Input differential expression table. Columns: id, FDR.
RESULT_FILE = "edger.csv"

# Output table with one classified gene per row.
OUTPUT_FILE = "classified.csv"

# Output one-row summary of the TP, FP, TN and FN counts.
SUMMARY_FILE = "summary.csv"

# FDR cutoff for calling a gene significant.
PVAL = 0.05

# Install the optparse package automatically.
if(!require(optparse, quietly=T)){
  install.packages("optparse", repos="http://cran.us.r-project.org")
  library(optparse)
}

# Command line options.
option_list = list(

  make_option(c("-c", "--count_file"), action="store", default=COUNT_FILE, dest="count_file", type="character",
              help="input simulated counts with a status column [%default]"),

  make_option(c("-r", "--result_file"), action="store", default=RESULT_FILE, dest="result_file", type="character",
              help="input differential expression table [%default]"),

  make_option(c("-o", "--output"), action="store", default=OUTPUT_FILE, dest="output_file", type="character",
              help="output classified genes [%default]"),

  make_option(c("-s", "--summary"), action="store", default=SUMMARY_FILE, dest="summary_file", type="character",
              help="output summary of the classification [%default]"),

  make_option(c("-l", "--label"), action="store", default="", dest="label", type="character",
              help="name of the method, written to the summary [results file name]"),

  make_option(c("-p", "--pval"), action="store", default=PVAL, dest="pval", type="double",
              help="FDR cutoff for a significant gene [%default]"),

  make_option(c("-t", "--tested_only"), action="store_true", default=FALSE, dest="tested_only",
              help="leave out genes that were removed by the count filter [%default]")
)

# Parse the options.
opt = parse_args(OptionParser(option_list=option_list))

# Set the values from the options.
count_file = opt$count_file
result_file = opt$result_file
output_file = opt$output_file
summary_file = opt$summary_file
pval = opt$pval
tested_only = opt$tested_only

label = opt$label
if (label == "") label = sub("\\.[^.]*$", "", basename(result_file))

cat("#\n")
cat("# Classify genes as TP, FP, TN, FN\n")
cat("#\n")
cat("# Pass the -h flag to get help on parameters\n")

# Read the known state of each gene.
cat("# Loading known status from:", count_file, "\n")
truth = read.csv(count_file, check.names = FALSE, strip.white = TRUE, stringsAsFactors = FALSE)
if (!all(c("id", "status") %in% names(truth))) stop("Count file must have id and status columns")
if (anyDuplicated(truth$id)) stop("Ids are not unique in the count file")
if (!all(truth$status %in% c("changed", "unchanged"))) {
  stop("The status column must contain only changed or unchanged")
}

# Read the differential expression results.
cat("# Loading results from:", result_file, "\n")
res = read.csv(result_file, check.names = FALSE, strip.white = TRUE, stringsAsFactors = FALSE)
if (!all(c("id", "FDR") %in% names(res))) stop("Result file must have id and FDR columns")
if (anyDuplicated(res$id)) stop("Ids are not unique in the result file")
if (!all(res$id %in% truth$id)) stop("The result file has ids that are not in the count file")

# Line up the results with the known genes.
idx = match(truth$id, res$id)
tab = data.frame(
  id = truth$id,
  status = truth$status,
  tested = !is.na(idx),
  FDR = res$FDR[idx],
  stringsAsFactors = FALSE
)

n_untested = sum(!tab$tested)
cat("# Genes in the count file:", nrow(tab), "\n")
cat("# Genes tested:", sum(tab$tested), "\n")
if (tested_only) {
  cat("# Leaving out", n_untested, "genes removed by the count filter\n")
  tab = tab[tab$tested, , drop = FALSE]
} else {
  cat("# Treating", n_untested, "genes removed by the count filter as not significant\n")
}

# Call each gene and compare the call to the known state.
changed = tab$status == "changed"
significant = !is.na(tab$FDR) & tab$FDR < pval
tab$class = ifelse(changed & significant, "TP",
            ifelse(!changed & significant, "FP",
            ifelse(!changed & !significant, "TN", "FN")))

# Most significant genes first. Untested genes go last.
tab = tab[order(tab$FDR, na.last = TRUE), , drop = FALSE]

# Count the classes.
n = table(factor(tab$class, levels = c("TP", "FP", "TN", "FN")))
tp = as.integer(n["TP"])
fp = as.integer(n["FP"])
tn = as.integer(n["TN"])
fn = as.integer(n["FN"])

# Ratio that is NA when the denominator is zero.
ratio = function(a, b) if (b == 0) NA_real_ else round(a / b, 4)

summary_tab = data.frame(
  method = label,
  cutoff = pval,
  TP = tp,
  FP = fp,
  TN = tn,
  FN = fn,
  sensitivity = ratio(tp, tp + fn),
  specificity = ratio(tn, tn + fp),
  precision = ratio(tp, tp + fp),
  observedFDR = ratio(fp, tp + fp),
  stringsAsFactors = FALSE
)

cat("# Method:", label, "\n")
cat("# FDR cutoff:", pval, "\n")
cat(sprintf("# TP: %d (changed, FDR < %g)\n", tp, pval))
cat(sprintf("# FP: %d (unchanged, FDR < %g)\n", fp, pval))
cat(sprintf("# TN: %d (unchanged, FDR >= %g)\n", tn, pval))
cat(sprintf("# FN: %d (changed, FDR >= %g)\n", fn, pval))
cat("# Sensitivity (TP / (TP + FN)):", summary_tab$sensitivity, "\n")
cat("# Specificity (TN / (TN + FP)):", summary_tab$specificity, "\n")
cat("# Precision (TP / (TP + FP)):", summary_tab$precision, "\n")
cat("# Observed FDR (FP / (TP + FP)):", summary_tab$observedFDR, "\n")

for (path in c(output_file, summary_file)) {
  dir.create(dirname(path), showWarnings = FALSE, recursive = TRUE)
}
cat("# Saving classified genes to:", output_file, "\n")
write.csv(tab, output_file, row.names = FALSE, quote = FALSE)
cat("# Saving summary to:", summary_file, "\n")
write.csv(summary_tab, summary_file, row.names = FALSE, quote = FALSE)
