# Simulate RNA-seq counts, then run DESeq2 and edgeR on them.
#
#   make          run everything
#   make simulate only simulate the counts
#   make deseq2   simulate (if needed), then run DESeq2
#   make edger    simulate (if needed), then run edgeR
#   make clean    remove the output directory
#
# Override any setting on the command line, for example:
#   make N_GENES=5000 N_REPS=4 DISPERSION=medium SEED=7

# Directories.
SRC = src
OUT = out

# Simulation settings (passed to simulate_counts.r).
N_GENES   = 10000
N_REPS    = 3
DISPERSION = low
LIB_SIZE  = 1
# A fixed seed makes the run reproducible. A seed of 0 picks a random one.
SEED      = 42

# Settings shared by the two differential expression scripts.
MIN_COUNT = 10
PVAL      = 0.05

# Interpreter for the R scripts.
RSCRIPT = Rscript

# Files.
DESIGN = $(OUT)/simulated_design.csv
COUNTS = $(OUT)/simulated_counts.csv
DESEQ2 = $(OUT)/deseq2.csv
EDGER  = $(OUT)/edger.csv

.PHONY: all simulate deseq2 edger clean

all: $(DESEQ2) $(EDGER)

simulate: $(COUNTS)
deseq2: $(DESEQ2)
edger: $(EDGER)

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

clean:
	rm -rf $(OUT)
