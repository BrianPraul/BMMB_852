suppressMessages(library(gprofiler2))
source("src/utils.R")
opt <- get_args()

de <- read_table(opt$de)
pick <- function(given, options, what) {
  if (!is.null(given)) options <- given
  hit <- options[options %in% names(de)]
  if (!length(hit)) stop("No ", what, " column. Found: ", paste(names(de), collapse = ", "))
  hit[1]
}
id  <- if (is.null(opt$id_col)) names(de)[1] else pick(opt$id_col, NULL, "ID")
lfc <- pick(opt$lfc_col, c("log2FoldChange", "logFC", "log2FC"), "fold change")
fdr <- pick(opt$fdr_col, c("padj", "FDR", "adj.P.Val", "PAdj"), "adjusted p-value")

ids <- as.character(de[[id]])
ids <- sub("^(ENS[A-Z]*G[0-9]+)\\.[0-9]+$", "\\1", ids)  # drop Ensembl versions
tested <- !is.na(de[[fdr]]) & !is.na(de[[lfc]])
sig <- tested & de[[fdr]] < as.numeric(opt$fdr) & abs(de[[lfc]]) >= as.numeric(opt$lfc)
queries <- list(up = ids[sig & de[[lfc]] > 0], down = ids[sig & de[[lfc]] < 0])
queries <- queries[lengths(queries) > 0]
if (!length(queries)) stop("No genes pass the FDR/LFC cutoffs")
message("Query sizes: ", paste(names(queries), lengths(queries), collapse = ", "))

custom <- !is.null(opt$gmt)
organism <- if (custom) upload_GMT_file(opt$gmt) else opt$organism

run <- function(direction) {
  res <- gost(queries[[direction]], organism = organism,
              sources = if (custom) NULL else strsplit(opt$sources, ",")[[1]],
              domain_scope = "custom", custom_bg = ids[tested],
              correction_method = "g_SCS", evcodes = TRUE, highlight = !custom)
  if (is.null(res)) return(NULL)
  tab <- as.data.frame(res$result)
  # Translate g:Profiler's internal IDs back to the IDs used in your data
  map <- res$meta$genes_metadata$query[[1]]$mapping
  back <- setNames(rep(names(map), lengths(map)), unlist(map))
  tab$genes <- vapply(strsplit(tab$intersection, ","), function(g) {
    hit <- unname(back[g])
    paste(ifelse(is.na(hit), g, hit), collapse = ";")
  }, character(1))
  tab$direction <- direction
  tab[, c("direction", "source", "term_id", "term_name", "p_value",
          "term_size", "query_size", "intersection_size", "genes")]
}
out <- do.call(rbind, lapply(names(queries), run))
if (is.null(out)) stop("No significant terms. Check ORGANISM/GMT and gene ID type.")
out <- out[order(out$p_value), ]
write.csv(out, opt$out, row.names = FALSE)
writeLines(capture.output(sessionInfo()), file.path(dirname(opt$out), "sessionInfo.txt"))
