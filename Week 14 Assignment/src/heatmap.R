#!/usr/bin/env Rscript
# heatmap.R -- clustered heatmap of the most variable features in a count matrix
#
# Counts : delimited file, first column = feature IDs; sample columns named in the design
#          (extra columns such as a gene 'name' are ignored)
# Design : delimited file with a --sample-col column (default 'sample') matching the
#          count matrix headers, plus metadata columns (e.g. group, celltype)
# Delimiter is picked from the extension (.csv = comma, anything else = tab).
#
# Requires: optparse, ComplexHeatmap (Bioconductor), circlize

suppressPackageStartupMessages({
  library(optparse)
  library(ComplexHeatmap)
  library(circlize)
})

option_list <- list(
  make_option(c("-c", "--counts"), type = "character", help = "Count matrix (features x samples)"),
  make_option(c("-d", "--design"), type = "character", help = "Design file (samples x metadata)"),
  make_option(c("-o", "--output"), type = "character", default = "results/heatmap.pdf",
              help = "Output file; format from extension: pdf/png/svg [default %default]"),
  make_option("--sample-col", type = "character", default = "sample",
              help = "Design column whose values match the count matrix headers [default %default]"),
  make_option("--group-col", type = "character", default = "group",
              help = "Design column used to order/annotate samples [default %default]"),
  make_option("--annotate", type = "character", default = NULL,
              help = "Comma-separated design columns to annotate (default: --group-col only)"),
  make_option("--top-n", type = "integer", default = 500,
              help = "Number of most variable features to plot [default %default]"),
  make_option("--min-count", type = "integer", default = 10,
              help = "Drop features with total count below this [default %default]"),
  make_option("--normalized", action = "store_true", default = FALSE,
              help = "Input is already normalized; skip CPM + log2 transform"),
  make_option("--no-cluster-cols", action = "store_true", default = FALSE,
              help = "Do not cluster samples; order by group instead"),
  make_option("--show-rownames", action = "store_true", default = FALSE,
              help = "Show feature names on rows"),
  make_option("--width", type = "double", default = 8, help = "Width in inches [default %default]"),
  make_option("--height", type = "double", default = 10, help = "Height in inches [default %default]")
)
opt <- parse_args(OptionParser(option_list = option_list,
                               description = "Heatmap of top variable features"))

if (is.null(opt$counts) || is.null(opt$design))
  stop("Both --counts and --design are required (see --help)", call. = FALSE)

# Turn design column names into readable labels, e.g. "celltype" -> "cell type"
pretty_label <- function(x) {
  if (is.null(x)) return(NULL)
  x <- gsub("celltype", "cell type", x, ignore.case = TRUE)
  gsub("_", " ", x)
}

read_any <- function(path) {
  sep <- if (grepl("\\.csv$", path, ignore.case = TRUE)) "," else "\t"
  read.table(path, header = TRUE, sep = sep, check.names = FALSE,
             quote = "\"", comment.char = "", stringsAsFactors = FALSE)
}

counts <- read_any(opt$counts)
design <- read_any(opt$design)

# Counts: first column = feature IDs. Other non-sample columns (e.g. a gene
# "name" column) are ignored because only columns listed in the design are kept.
rownames(counts) <- make.unique(as.character(counts[[1]]))
counts <- counts[, -1, drop = FALSE]

# Design: --sample-col holds names that match the count matrix column headers
sample_col <- opt[["sample-col"]]
if (!sample_col %in% colnames(design))
  stop("Sample column '", sample_col, "' not in design. Available: ",
       paste(colnames(design), collapse = ", "))
rownames(design) <- design[[sample_col]]

# ---- match samples (keeps design order) -------------------------------------
missing <- setdiff(rownames(design), colnames(counts))
if (length(missing) > 0)
  warning("Samples in design but not in counts (dropped): ", paste(missing, collapse = ", "))
samples <- rownames(design)[rownames(design) %in% colnames(counts)]
if (length(samples) < 2) stop("Need at least 2 samples shared between counts and design")
counts <- as.matrix(counts[, samples, drop = FALSE])
design <- design[samples, , drop = FALSE]
storage.mode(counts) <- "numeric"

if (!opt[["group-col"]] %in% colnames(design))
  stop("Group column '", opt[["group-col"]], "' not in design. Available: ",
       paste(colnames(design), collapse = ", "))

# ---- filter + transform ----------------------------------------------------
if (!opt$normalized) counts <- counts[rowSums(counts) >= opt[["min-count"]], , drop = FALSE]
if (nrow(counts) < 2) stop("Fewer than 2 features remain after filtering")

if (opt$normalized) {
  mat <- counts
} else {
  cpm <- t(t(counts) / colSums(counts)) * 1e6
  mat <- log2(cpm + 1)
}

# ---- top variable features -------------------------------------------------
vars <- apply(mat, 1, var)
mat <- mat[vars > 0, , drop = FALSE]
vars <- vars[rownames(mat)]
top_n <- min(opt[["top-n"]], nrow(mat))
mat <- mat[order(vars, decreasing = TRUE)[seq_len(top_n)], , drop = FALSE]

if (opt[["no-cluster-cols"]]) {
  mat <- mat[, order(design[[opt[["group-col"]]]]), drop = FALSE]
}

# ---- annotation ------------------------------------------------------------
ann_cols <- if (is.null(opt$annotate)) opt[["group-col"]] else trimws(strsplit(opt$annotate, ",")[[1]])
bad <- setdiff(ann_cols, colnames(design))
if (length(bad) > 0) stop("Annotation column(s) not in design: ", paste(bad, collapse = ", "))
ann <- design[colnames(mat), ann_cols, drop = FALSE]
ann[] <- lapply(ann, function(x) if (is.numeric(x) && length(unique(x)) > 6) x else factor(x))

# One colour per level for each categorical annotation
ann_colors <- list()
for (cn in colnames(ann)) {
  if (is.factor(ann[[cn]])) {
    lv <- levels(ann[[cn]])
    ann_colors[[pretty_label(cn)]] <- setNames(hcl.colors(max(length(lv), 3), "Dark 3")[seq_along(lv)], lv)
  }
}
colnames(ann) <- pretty_label(colnames(ann))   # e.g. "celltype" -> "cell type"

top_ann <- HeatmapAnnotation(df = ann, col = ann_colors,
                             annotation_name_side = "left")

# ---- colour scale ----------------------------------------------------------
# Row z-scores, clipped to +/- z_lim so a few extreme genes don't wash out the colours.
z_lim <- 3
z <- t(scale(t(mat)))
z <- pmax(pmin(z, z_lim), -z_lim)
col_fun <- colorRamp2(c(-z_lim, 0, z_lim), c("#2166AC", "white", "#B2182B"))

transform_note <- if (opt$normalized) "input values" else "log2(CPM+1)"

ht <- Heatmap(z,
              name = "Row z-score",
              col = col_fun,
              top_annotation = top_ann,
              cluster_columns = !opt[["no-cluster-cols"]],
              show_row_names = opt[["show-rownames"]],
              show_column_names = TRUE,
              column_title = sprintf("Top %d variable features (%s, row z-score)",
                                     nrow(z), transform_note),
              heatmap_legend_param = list(title = "Row z-score",
                                          at = c(-3, -2, -1, 0, 1, 2, 3)),
              use_raster = nrow(z) > 500)

# ---- write -----------------------------------------------------------------
dir.create(dirname(opt$output), showWarnings = FALSE, recursive = TRUE)
message(sprintf("Plotting %d features x %d samples -> %s", nrow(z), ncol(z), opt$output))

ext <- tolower(tools::file_ext(opt$output))
if (ext == "pdf") {
  pdf(opt$output, width = opt$width, height = opt$height)
} else if (ext == "png") {
  png(opt$output, width = opt$width, height = opt$height, units = "in", res = 300)
} else if (ext == "svg") {
  svg(opt$output, width = opt$width, height = opt$height)
} else {
  stop("Unsupported output extension '.", ext, "' (use pdf, png or svg)")
}
draw(ht, heatmap_legend_side = "right", annotation_legend_side = "right")
invisible(dev.off())
