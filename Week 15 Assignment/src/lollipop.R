suppressMessages(library(ggplot2))
source("src/utils.R")
opt <- get_args()

enr <- read.csv(opt$enrich)
# Top N terms per direction
enr <- do.call(rbind, lapply(split(enr, enr$direction), function(d)
  head(d[order(d$p_value), ], as.numeric(opt$top))))
enr$score <- -log10(enr$p_value)
enr$label <- vapply(enr$term_name, function(s)
  paste(strwrap(s, 45), collapse = "\n"), character(1))
enr$direction <- factor(enr$direction, levels = c("up", "down"))
                    
p <- ggplot(enr, aes(score, reorder(label, score))) +
  geom_segment(aes(x = 0, xend = score, yend = reorder(label, score)),
               colour = "grey60") +
  geom_point(aes(size = intersection_size, colour = source)) +
  facet_grid(direction ~ ., scales = "free_y", space = "free_y") +
  labs(x = expression(-log[10]~"adjusted p-value"), y = NULL,
       size = "Genes", colour = "Source") +
  theme_bw(base_size = 11)

ggsave(opt$out, p, width = 9, height = max(4, 0.32 * nrow(enr) + 1.5),
       dpi = 300, bg = "white", limitsize = FALSE)
