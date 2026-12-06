#!/usr/bin/env Rscript
# pca.R -- PCA plot of samples from a count matrix
#
# Counts : delimited file, first column = feature IDs; sample columns named in the design
#          (extra columns such as a gene 'name' are ignored)
# Design : delimited file with a --sample-col column (default 'sample') matching the
#          count matrix headers, plus metadata columns (e.g. group, celltype)

suppressPackageStartupMessages({
  library(optparse)
  library(ggplot2)
})

option_list <- list(
  make_option(c("-c", "--counts"), type = "character", help = "Count matrix (features x samples)"),
  make_option(c("-d", "--design"), type = "character", help = "Design file (samples x metadata)"),
  make_option(c("-o", "--output"), type = "character", default = "results/pca.pdf",
              help = "Output file; format from extension: pdf/png/svg [default %default]"),
  make_option("--sample-col", type = "character", default = "sample",
              help = "Design column whose values match the count matrix headers [default %default]"),
  make_option("--group-col", type = "character", default = "group",
              help = "Design column mapped to point colour [default %default]"),
  make_option("--shape-col", type = "character", default = NULL,
              help = "Optional design column mapped to point shape (e.g. batch)"),
  make_option("--top-n", type = "integer", default = 500,
              help = "Use the N most variable features; 0 = all [default %default]"),
  make_option("--min-count", type = "integer", default = 10,
              help = "Drop features with total count below this [default %default]"),
  make_option("--pcs", type = "character", default = "1,2",
              help = "Two PCs to plot, comma-separated [default %default]"),
  make_option("--normalized", action = "store_true", default = FALSE,
              help = "Input is already normalized; skip CPM + log2 transform"),
  make_option("--no-labels", action = "store_true", default = FALSE,
              help = "Do not label points with sample names"),
  make_option("--width", type = "double", default = 7, help = "Width in inches [default %default]"),
  make_option("--height", type = "double", default = 6, help = "Height in inches [default %default]")
)
opt <- parse_args(OptionParser(option_list = option_list,
                               description = "PCA plot of samples"))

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
if (length(samples) < 3) stop("Need at least 3 samples shared between counts and design")
counts <- as.matrix(counts[, samples, drop = FALSE])
design <- design[samples, , drop = FALSE]
storage.mode(counts) <- "numeric"

for (col in c(opt[["group-col"]], opt[["shape-col"]])) {
  if (!is.null(col) && !col %in% colnames(design))
    stop("Column '", col, "' not in design. Available: ", paste(colnames(design), collapse = ", "))
}

pcs <- as.integer(strsplit(opt$pcs, ",")[[1]])
if (length(pcs) != 2 || any(is.na(pcs))) stop("--pcs must look like '1,2'")

# ---- filter + transform ----------------------------------------------------
if (!opt$normalized) counts <- counts[rowSums(counts) >= opt[["min-count"]], , drop = FALSE]
if (nrow(counts) < 2) stop("Fewer than 2 features remain after filtering")

if (opt$normalized) {
  mat <- counts
} else {
  cpm <- t(t(counts) / colSums(counts)) * 1e6
  mat <- log2(cpm + 1)
}

vars <- apply(mat, 1, var)
mat <- mat[vars > 0, , drop = FALSE]
vars <- vars[rownames(mat)]
if (opt[["top-n"]] > 0) {
  top_n <- min(opt[["top-n"]], nrow(mat))
  mat <- mat[order(vars, decreasing = TRUE)[seq_len(top_n)], , drop = FALSE]
}

# ---- PCA -------------------------------------------------------------------
pca <- prcomp(t(mat), center = TRUE, scale. = FALSE)
if (max(pcs) > ncol(pca$x)) stop("Requested PC exceeds available components (", ncol(pca$x), ")")
pct <- 100 * pca$sdev^2 / sum(pca$sdev^2)

# Internal columns use a ".pc_" prefix so they can never clash with design columns
df <- cbind(design, .pc_x = pca$x[, pcs[1]], .pc_y = pca$x[, pcs[2]],
            .pc_label = rownames(pca$x))
group_col <- opt[["group-col"]]
shape_col <- opt[["shape-col"]]
df[[group_col]] <- factor(df[[group_col]])

if (is.null(shape_col)) {
  aes_map <- aes(x = .pc_x, y = .pc_y, colour = .data[[group_col]])
} else {
  df[[shape_col]] <- factor(df[[shape_col]])
  aes_map <- aes(x = .pc_x, y = .pc_y, colour = .data[[group_col]],
                 shape = .data[[shape_col]])
}

p <- ggplot(df, aes_map) +
  geom_point(size = 3.5, alpha = 0.9) +
  labs(x = sprintf("PC%d (%.1f%%)", pcs[1], pct[pcs[1]]),
       y = sprintf("PC%d (%.1f%%)", pcs[2], pct[pcs[2]]),
       colour = pretty_label(group_col), shape = pretty_label(shape_col),
       title = sprintf("PCA of %d features", nrow(mat))) +
  theme_bw(base_size = 12) +
  theme(panel.grid.minor = element_blank())

if (!opt[["no-labels"]]) {
  if (requireNamespace("ggrepel", quietly = TRUE)) {
    p <- p + ggrepel::geom_text_repel(aes(label = .pc_label), size = 3,
                                      show.legend = FALSE, max.overlaps = Inf)
  } else {
    p <- p + geom_text(aes(label = .pc_label), size = 3, vjust = -1, show.legend = FALSE)
  }
}

dir.create(dirname(opt$output), showWarnings = FALSE, recursive = TRUE)
ggsave(opt$output, p, width = opt$width, height = opt$height)
message("Wrote ", opt$output)

# Companion table of PC coordinates
coords_file <- sub("\\.[A-Za-z0-9]+$", "_coords.tsv", opt$output)
write.table(cbind(sample = rownames(pca$x), as.data.frame(pca$x[, seq_len(min(5, ncol(pca$x)))])),
            coords_file, sep = "\t", quote = FALSE, row.names = FALSE)
message("Wrote ", coords_file)
