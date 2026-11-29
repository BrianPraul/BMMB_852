# Week 13 Assignment

The goal of Week 13's Assignment is to perform differential expression analysis on simulated expression count data.

After downloading the Makefile and src subdirectory, using ```make``` on the command line will do the following:

1. Generate simulated counts.
2. Run edger differential expression analysis.
3. Run deseq2 differential expression analysis.
4. Compare edger analysis and count data, and classify genes according to whether they are classified as changed vs unchanged and their FDR.
5. Compare deseq2 analysis and count data, doing the same as step 4.
6. Compares the results files and creates a new file, containing genes that were "called" differently by the two different tools.

Outputs will be placed in a new out subdirectory, containing the simulated count data, simulated design file, expression analyses, comparison files, and a summary file for each.

***Results:***

<img width="657" height="55" alt="Screenshot 2026-11-29 at 3 26 24 PM" src="https://github.com/user-attachments/assets/e9f34704-2d9c-4f77-b7c2-ff9c5b95529f" />

Above is a summary file where I combined the results for edger vs deseq2 for the same simulated count data. On this simulated data, edger performed better than deseq2, primarily due to the 8 false positives called by deseq2 versus only 3 for edger. For both the calculated specificity was extremely high, but the sensitivity was extremely low due to a lot of false negatives, showing that both methods can fail to capture statistically significant variation.

<img width="1295" height="275" alt="Screenshot 2026-11-29 at 3 43 27 PM" src="https://github.com/user-attachments/assets/448b233a-006e-4eba-88d3-9bba5aeae551" />

Here is a look at the comparison file, showing all genes called differently by the two tools. When looking at the individual statistics like the base means and log2FCs they're not identical between the two tools, but don't seem to have very large differences between them either. The biggest differences are in the P values and FDRs. When comparing these to which tool called the gene as significantly differentially expressed, and which tool's call was actually correct, it seems that edger is a fundamentally more conservative tool, which is borne out due to the previous file's higher FN total for edger than deseq2.

When rerunning the simulation, the results are not the same but the pattern of results are. Most of the differently "called" genes are called significant by deseq2 whether right or wrong, and that's borne out with lower p values and lower FDRs in the deseq2 analysis than the edger analysis.
