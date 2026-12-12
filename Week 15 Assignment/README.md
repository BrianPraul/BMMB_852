# Week 15 Assignment

Week 15's assignment was to take count data and perform first a differential expression analysis, then a functional enrichment analysis with accompanying figures.

The makefile requires the following packages installed in R:
1. edgeR
2. optparse
3. gprofiler2
4. pheatmap
5. ggplot2

To install them, you can type this in R studio: 

```
install.packages(c("optparse", "gprofiler2", "pheatmap", "ggplot2", "BiocManager"))
BiocManager::install("edgeR")
```

When given the counts.csv and design.csv, ```make all``` will do the following:

1. Perform a differential expression analysis using edgeR (using the previously made edgeR R script). Can be run individually with ```make de```
2. Perform the functional enrichment analysis with g:Profiler. Can be run individually with ```make enrich```.
3. Make a heatmap of the results. Can be run with ```make heatmap```.
4. Make a lollipop plot of the results. Can be run with ```make lollipop```.

As we can see from the lollipop plots, genes relating to cell differentiatiod and cell and tissue development were downregulated, while genes related to motility and migration were slightly upregulated. Overall, there were more downregulated functional groups than upregulated.

<img width="2926" height="4815" alt="go_heatmap" src="https://github.com/user-attachments/assets/ff19b177-2f7e-4a41-9bd0-b1b1f34b95ea" />

<img width="2700" height="2178" alt="go_lollipop" src="https://github.com/user-attachments/assets/f7c6ac07-d7d1-4273-b061-4f93423d2229" />


