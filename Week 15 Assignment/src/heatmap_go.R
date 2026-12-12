suppressMessages(library(pheatmap))
source("src/utils.R")
opt <- get_args()

enr <- read.csv(opt$enrich)
de <- read_table(opt$de)  # holds TMM-normalized counts per sample
design <- read_table(opt$design)
samples <- as.character(design[[opt$sample_col]])
group <- design[[opt$group_col]]
if (is.null(group) || !length(samples)) stop("Check SAMPLE_COL and GROUP_COL")
miss <- setdiff(samples, names(de))
if (length(miss)) stop("Samples missing from DE table: ", paste(miss, collapse = ", "))

logexp <- log2(as.matrix(de[, samples]) + 1)
ids <- sub("^(ENS[A-Z]*G[0-9]+)\\.[0-9]+$", "\\1", as.character(de$id))
rownames(logexp) <- make.unique(ids)

# Top terms; each gene is shown once, under its most significant term
top <- head(enr[order(enr$p_value), ], as.numeric(opt$top))
used <- character(0)
rows <- NULL
for (i in seq_len(nrow(top))) {
  g <- strsplit(top$genes[i], ";")[[1]]
  g <- setdiff(intersect(g, rownames(logexp)), used)
  if (!length(g)) next
  v <- apply(logexp[g, , drop = FALSE], 1, var)
  g <- head(g[order(v, decreasing = TRUE)], as.numeric(opt$maxgenes))
  used <- c(used, g)
  label <- sprintf("%s (%s)", top$term_name[i], top$direction[i])
  rows <- rbind(rows, data.frame(gene = g, term = label))
}
if (is.null(rows)) stop("No enrichment genes match the id column of the DE table")

z <- t(scale(t(logexp[rows$gene, , drop = FALSE])))
z[is.na(z)] <- 0
ann_row <- data.frame(GO_term = factor(rows$term, levels = unique(rows$term)),
                      row.names = rows$gene)
ann_col <- data.frame(group = factor(group), row.names = samples)
sizes <- rle(rows$term)$lengths
gaps <- head(cumsum(sizes), -1)

pheatmap(z, cluster_rows = FALSE, cluster_cols = FALSE,
         gaps_row = if (length(gaps)) gaps else NULL,
         annotation_row = ann_row, annotation_col = ann_col,
         annotation_names_row = FALSE,
         color = colorRampPalette(c("#2166ac", "white", "#b2182b"))(101),
         breaks = seq(-2.5, 2.5, length.out = 102),
         fontsize_row = 7, cellheight = 9, cellwidth = 22,
         filename = opt$out, main = "Genes grouped by GO term (row z-score)")
