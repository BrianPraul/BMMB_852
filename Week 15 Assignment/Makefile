# edgeR differential expression ->
# Functional enrichment (g:Profiler) + GO heatmap + lollipop plot
# Usage: make all COUNTS=counts.csv DESIGN=design.csv

# ---- inputs ----
COUNTS   ?= counts.csv
DESIGN   ?= design.csv
OUT      ?= enrichment_results
DE       ?= $(OUT)/edger.csv

# ---- edgeR ----
EDGER_SCRIPT ?= src/edger.r
METHOD   ?= qlf
MINCOUNT ?= 10

# ---- DE table columns (blank = auto-detect) ----
ID_COL   ?= id
LFC_COL  ?= log2FC
FDR_COL  ?= FDR

# ---- design file columns ----
SAMPLE_COL ?= sample
GROUP_COL  ?= group

# ---- analysis settings ----
ORGANISM ?= hsapiens
# GMT: custom annotation file (e.g. bacteria); overrides ORGANISM
GMT      ?=
FDR      ?= 0.05
LFC      ?= 1
SOURCES  ?= GO:BP,GO:MF,GO:CC
TOP      ?= 10
# figure format: png or jpg
FORMAT   ?= png
MAXGENES ?= 15

RSCRIPT  ?= Rscript
TABLE    := $(OUT)/gprofiler_results.csv
HEATMAP  := $(OUT)/go_heatmap.$(FORMAT)
LOLLIPOP := $(OUT)/go_lollipop.$(FORMAT)

.PHONY: all de enrich heatmap lollipop setup clean help
.DELETE_ON_ERROR:

all: $(HEATMAP) $(LOLLIPOP)
de: $(DE)
enrich: $(TABLE)
heatmap: $(HEATMAP)
lollipop: $(LOLLIPOP)

$(OUT):
	mkdir -p $@

$(DE): $(COUNTS) $(DESIGN) $(EDGER_SCRIPT) | $(OUT)
	$(RSCRIPT) $(EDGER_SCRIPT) -c $(COUNTS) -d $(DESIGN) -o $@ \
	  -e $(METHOD) -m $(MINCOUNT) -p $(FDR)

$(TABLE): $(DE) src/enrich.R $(GMT) | $(OUT)
	$(RSCRIPT) src/enrich.R --de=$(DE) --out=$@ --organism=$(ORGANISM) \
	  --gmt=$(GMT) --fdr=$(FDR) --lfc=$(LFC) --sources=$(SOURCES) \
	  --id_col=$(ID_COL) --lfc_col=$(LFC_COL) --fdr_col=$(FDR_COL)

$(HEATMAP): $(TABLE) $(DE) $(DESIGN) src/heatmap_go.R
	$(RSCRIPT) src/heatmap_go.R --enrich=$(TABLE) --de=$(DE) \
	  --design=$(DESIGN) --out=$@ --top=$(TOP) --maxgenes=$(MAXGENES) \
	  --sample_col=$(SAMPLE_COL) --group_col=$(GROUP_COL)

$(LOLLIPOP): $(TABLE) src/lollipop.R
	$(RSCRIPT) src/lollipop.R --enrich=$(TABLE) --out=$@ --top=$(TOP)

setup:
	test -f pixi.toml || pixi init -c conda-forge -c bioconda
	pixi add make r-base bioconductor-edger r-optparse r-gprofiler2 r-ggplot2 r-pheatmap

clean:
	rm -rf $(OUT)

help:
	@echo "Targets: setup all de enrich heatmap lollipop clean"
	@echo "Vars: COUNTS DESIGN DE OUT METHOD MINCOUNT ORGANISM GMT FDR LFC SOURCES TOP MAXGENES FORMAT"
