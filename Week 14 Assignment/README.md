# Week 14 Assignment

For week 14's assignment, we are supposed to create scripts that will make PCA plots and heatmaps from provided count data.

The R scripts require several packages to be installed. To install them, use:

```
install.packages(c("optparse", "ggplot2", "ggrepel", "circlize"))
install.packages("BiocManager"); BiocManager::install("ComplexHeatmap")
```

Then, running the make file with ```make all``` will create both. You can also do ```make download```, ```make pca```, or ```make heatmap``` if you want to run only one of the steps. By default, the heatmap uses the 500 most differentially expressed genes that have at least 10 reads. You can manually set it the amount of filtered genes to display with ```make -B heatmap TOPN=XXX```.

The makefile is currently configured to run on the provided data; if you want others, you can try:

```
make COUNTS=counts.csv DESIGN=design.csv SAMPLE=sample GROUP=condition SHAPE=
```
For local data, or:
```
make COUNTS_URL=https://example.org/my_counts.csv \
     DESIGN_URL=https://example.org/my_design.csv \
     COUNTS=data/my_counts.csv DESIGN=data/my_design.csv \
     SAMPLE=sample GROUP=condition SHAPE=
```
To download it from somewhere else.


Running the makefile on the class data yields the following:

<img width="2400" height="3000" alt="heatmap" src="https://github.com/user-attachments/assets/ab9157e5-dfd9-464e-9177-6cbd25a9e1f3" />

<img width="2100" height="1800" alt="pca" src="https://github.com/user-attachments/assets/c1f13631-f699-471a-b5b4-aadbc5c351f5" />

Overall, I think the treatment definitely had some sort of effect on the cells. The PCA plot showed its greatest difference between the control group and the treatment group, while the heatmap shows large numbers of genes that are upregulated in the control group vs treatment group, and vice versa. However, the heatmap genes are only a subset of the most differentially expressed genes, so it is not the complete picture.
