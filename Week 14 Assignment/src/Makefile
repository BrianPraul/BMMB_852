# Makefile -- download data, then make a heatmap and/or PCA from a count matrix + design file
#
# Usage:
#   make                      # download data if missing, then heatmap + PCA
#   make download             # just fetch the count matrix and design file
#   make heatmap              # heatmap only (downloads data first if needed)
#   make pca                  # PCA only
#   make COUNTS=my.csv DESIGN=my_design.csv SAMPLE=sample GROUP=treatment SHAPE=batch
#   make help

# ---- data (airway example) --------------------------------------------------
BASE_URL   ?= https://data.biostarhandbook.com/data
COUNTS_URL ?= $(BASE_URL)/gene_counts.airway.2026.csv
DESIGN_URL ?= $(BASE_URL)/design.airway.2026.csv

DATADIR ?= data
COUNTS  ?= $(DATADIR)/gene_counts.airway.2026.csv
DESIGN  ?= $(DATADIR)/design.airway.2026.csv

# ---- design columns ---------------------------------------------------------
# SAMPLE: design column matching the count matrix headers
# GROUP:  colour / main annotation
# SHAPE:  optional second variable (PCA shape, heatmap annotation); may be empty
SAMPLE  ?= sample
GROUP   ?= group
SHAPE   ?= celltype

# ---- plotting ---------------------------------------------------------------
OUTDIR   ?= results
FORMAT   ?= png
TOPN     ?= 500
MINCOUNT ?= 10
RSCRIPT  ?= Rscript
CURL     ?= curl -fsSL

# Extra raw flags passed to a script, e.g. HEATMAP_ARGS="--show-rownames --no-cluster-cols"
HEATMAP_ARGS ?=
PCA_ARGS     ?=

HEATMAP_OUT := $(OUTDIR)/heatmap.$(FORMAT)
PCA_OUT     := $(OUTDIR)/pca.$(FORMAT)

comma := ,
SHAPE_FLAG    := $(if $(strip $(SHAPE)),--shape-col $(strip $(SHAPE)),)
ANNOTATE_FLAG := --annotate $(strip $(GROUP))$(if $(strip $(SHAPE)),$(comma)$(strip $(SHAPE)),)

.PHONY: all download heatmap pca clean distclean help
.DELETE_ON_ERROR:

all: heatmap pca

# ---- download ---------------------------------------------------------------
download: $(COUNTS) $(DESIGN)

$(COUNTS):
	mkdir -p $(dir $@)
	$(CURL) -o $@.tmp $(COUNTS_URL) && mv $@.tmp $@ || { rm -f $@.tmp; exit 1; }

$(DESIGN):
	mkdir -p $(dir $@)
	$(CURL) -o $@.tmp $(DESIGN_URL) && mv $@.tmp $@ || { rm -f $@.tmp; exit 1; }

# ---- plots ------------------------------------------------------------------
heatmap: $(HEATMAP_OUT)
pca: $(PCA_OUT)

$(HEATMAP_OUT): src/heatmap.R $(COUNTS) $(DESIGN)
	mkdir -p $(OUTDIR)
	$(RSCRIPT) src/heatmap.R --counts $(COUNTS) --design $(DESIGN) --output $@ \
		--sample-col $(SAMPLE) --group-col $(GROUP) $(ANNOTATE_FLAG) \
		--top-n $(TOPN) --min-count $(MINCOUNT) $(HEATMAP_ARGS)

$(PCA_OUT): src/pca.R $(COUNTS) $(DESIGN)
	mkdir -p $(OUTDIR)
	$(RSCRIPT) src/pca.R --counts $(COUNTS) --design $(DESIGN) --output $@ \
		--sample-col $(SAMPLE) --group-col $(GROUP) $(SHAPE_FLAG) \
		--top-n $(TOPN) --min-count $(MINCOUNT) $(PCA_ARGS)

# ---- housekeeping -----------------------------------------------------------
clean:
	rm -f $(OUTDIR)/heatmap.* $(OUTDIR)/pca.* $(OUTDIR)/pca_coords.tsv

distclean: clean
	rm -f $(COUNTS) $(DESIGN)

help:
	@echo "Targets: all (default), download, heatmap, pca, clean, distclean"
	@echo "Variables (current values):"
	@echo "  COUNTS=$(COUNTS)"
	@echo "  DESIGN=$(DESIGN)"
	@echo "  SAMPLE=$(SAMPLE)  GROUP=$(GROUP)  SHAPE=$(SHAPE)"
	@echo "  OUTDIR=$(OUTDIR)  FORMAT=$(FORMAT)  TOPN=$(TOPN)  MINCOUNT=$(MINCOUNT)"
	@echo "  HEATMAP_ARGS / PCA_ARGS: extra flags passed straight to each script"
