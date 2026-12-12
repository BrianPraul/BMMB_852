# Parse --key=value arguments; empty values become NULL
get_args <- function() {
  a <- grep("^--[^=]+=", commandArgs(trailingOnly = TRUE), value = TRUE)
  v <- sub("^--[^=]+=", "", a)
  names(v) <- sub("^--([^=]+)=.*", "\\1", a)
  as.list(v[nzchar(v)])
}

read_table <- function(f) {
  sep <- if (grepl("\\.(tsv|txt|tab)$", f)) "\t" else ","
  read.table(f, sep = sep, header = TRUE, check.names = FALSE,
             quote = "\"", comment.char = "", strip.white = TRUE)
}
