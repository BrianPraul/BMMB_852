# Simulate RNA-seq counts, run DESeq2 and edgeR on them, compare each result
# to the known gene status (TP, FP, TN, FN), and list the genes the two tools
# call differently.
#
#   make           run everything
#   make simulate  only simulate the counts
#   make deseq2    simulate (if needed), then run DESeq2
#   make edger     simulate (if needed), then run edgeR
#   make classify  classify the genes for both methods
#   make compare   list the genes called differently by DESeq2 and edgeR
#   make clean     remove the output directory
#
# Override any setting on the command line, for example:
#   make N_GENES=5000 N_REPS=4 DISPERSION=medium SEED=7

# Directories.
SRC = src
OUT = out

# Simulation settings (passed to simulate_counts.r).
N_GENES    = 10000
N_REPS     = 3
DISPERSION = low
LIB_SIZE   = 1
# A fixed seed makes the run reproducible. A seed of 0 picks a random one.
SEED       = 0

# Settings shared by the differential expression, classification and comparison
# scripts.
# PVAL is also the FDR cutoff used to call a gene significant.
MIN_COUNT = 10
PVAL      = 0.05

# Extra flags for classify.r. Use CLASSIFY_FLAGS=--tested_only to leave out
# the genes removed by the count filter instead of calling them negative.
CLASSIFY_FLAGS =

# Interpreter for the R scripts.
RSCRIPT = Rscript

# Files.
DESIGN = $(OUT)/simulated_design.csv
COUNTS = $(OUT)/simulated_counts.csv
DESEQ2 = $(OUT)/deseq2.csv
EDGER  = $(OUT)/edger.csv

DESEQ2_CLASS   = $(OUT)/deseq2_classified.csv
DESEQ2_SUMMARY = $(OUT)/deseq2_summary.csv
EDGER_CLASS    = $(OUT)/edger_classified.csv
EDGER_SUMMARY  = $(OUT)/edger_summary.csv

DIFF = $(OUT)/deseq2_vs_edger.csv

.PHONY: all simulate deseq2 edger classify compare clean

all: classify compare

simulate: $(COUNTS)
deseq2: $(DESEQ2)
edger: $(EDGER)
classify: $(DESEQ2_CLASS) $(EDGER_CLASS)
compare: $(DIFF)

# Step 1: simulate counts and the matching design file.
$(COUNTS): $(SRC)/simulate_counts.r
	mkdir -p $(OUT)
	$(RSCRIPT) $(SRC)/simulate_counts.r \
	  --design_file $(DESIGN) \
	  --output $(COUNTS) \
	  --ngenes $(N_GENES) \
	  --nreps $(N_REPS) \
	  --dispersion $(DISPERSION) \
	  --mincount $(MIN_COUNT) \
	  --library_size $(LIB_SIZE) \
	  --seed $(SEED)

# The design file is written by the same command as the counts.
$(DESIGN): $(COUNTS) ;

# Step 2a: DESeq2 on the simulated counts.
$(DESEQ2): $(SRC)/deseq2.r $(COUNTS) $(DESIGN)
	$(RSCRIPT) $(SRC)/deseq2.r \
	  --design_file $(DESIGN) \
	  --count_file $(COUNTS) \
	  --output $(DESEQ2) \
	  --mincount $(MIN_COUNT) \
	  --pval $(PVAL)

# Step 2b: edgeR on the simulated counts.
$(EDGER): $(SRC)/edger.r $(COUNTS) $(DESIGN)
	$(RSCRIPT) $(SRC)/edger.r \
	  --design_file $(DESIGN) \
	  --count_file $(COUNTS) \
	  --output $(EDGER) \
	  --mincount $(MIN_COUNT) \
	  --pval $(PVAL)

# Step 3a: compare the DESeq2 calls to the known gene status.
$(DESEQ2_CLASS): $(SRC)/classify.r $(COUNTS) $(DESEQ2)
	$(RSCRIPT) $(SRC)/classify.r \
	  --count_file $(COUNTS) \
	  --result_file $(DESEQ2) \
	  --output $(DESEQ2_CLASS) \
	  --summary $(DESEQ2_SUMMARY) \
	  --label deseq2 \
	  --pval $(PVAL) \
	  $(CLASSIFY_FLAGS)

$(DESEQ2_SUMMARY): $(DESEQ2_CLASS) ;

# Step 3b: compare the edgeR calls to the known gene status.
$(EDGER_CLASS): $(SRC)/classify.r $(COUNTS) $(EDGER)
	$(RSCRIPT) $(SRC)/classify.r \
	  --count_file $(COUNTS) \
	  --result_file $(EDGER) \
	  --output $(EDGER_CLASS) \
	  --summary $(EDGER_SUMMARY) \
	  --label edger \
	  --pval $(PVAL) \
	  $(CLASSIFY_FLAGS)

$(EDGER_SUMMARY): $(EDGER_CLASS) ;

# Step 4: list the genes that DESeq2 and edgeR call differently.
$(DIFF): $(SRC)/compare.r $(DESEQ2) $(EDGER)
	$(RSCRIPT) $(SRC)/compare.r \
	  --deseq2_file $(DESEQ2) \
	  --edger_file $(EDGER) \
	  --output $(DIFF) \
	  --pval $(PVAL)

clean:
	rm -rf $(OUT)
