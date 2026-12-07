PANDOC ?= pandoc
WRITER := lyx.lua
OUT_DIR := test/output
PREFIX ?= $(HOME)/.local/share/pandoc

.PHONY: all test test-pdf lint install clean

all: lint test

lint:
	luac -p $(WRITER) && echo "  Lua syntax OK"

$(OUT_DIR):
	mkdir -p $(OUT_DIR)

define check_lyx
	@bl=$$(grep -c "^\\\\begin_layout" $(1)); \
	 el=$$(grep -c "^\\\\end_layout" $(1)); \
	 bi=$$(grep -c "^\\\\begin_inset" $(1)); \
	 ei=$$(grep -c "^\\\\end_inset" $(1)); \
	 echo "  $(1): layout $$bl/$$el | inset $$bi/$$ei"; \
	 [ "$$bl" = "$$el" ] && [ "$$bi" = "$$ei" ] || { echo "FAIL: imbalanced tags in $(1)"; exit 1; }
	@if command -v lyx >/dev/null 2>&1; then \
	   udir=""; \
	   if [ ! -w "$$HOME/.lyx" ]; then mkdir -p /tmp/lyx_userdir; udir="-userdir /tmp/lyx_userdir"; fi; \
	   lyx $$udir -batch $(1) >/dev/null && echo "  lyx -batch OK: $(1)"; \
	 fi
endef

$(OUT_DIR)/core.lyx: test/core.md $(WRITER) | $(OUT_DIR)
	$(PANDOC) -s --toc -t ./$(WRITER) $< -o $@
	$(call check_lyx,$@)
	@! grep -q "^\\\\begin_modules" $@ || { echo "FAIL: core.lyx must not emit modules"; exit 1; }
	@! grep -q "Flex Multiple Columns" $@ || { echo "FAIL: disabled +multicol leaked into core.lyx"; exit 1; }

$(OUT_DIR)/multicol.lyx: test/multicol.md $(WRITER) | $(OUT_DIR)
	$(PANDOC) -s -t ./$(WRITER)+multicol $< -o $@
	$(call check_lyx,$@)
	@grep -qx "multicol" $@ || { echo "FAIL: multicol module missing"; exit 1; }
	@grep -q "Flex Multiple Columns" $@ || { echo "FAIL: Flex Multiple Columns missing"; exit 1; }

$(OUT_DIR)/tcolorbox.lyx: test/tcolorbox.md $(WRITER) | $(OUT_DIR)
	$(PANDOC) -s -t ./$(WRITER)+tcolorbox $< -o $@
	$(call check_lyx,$@)
	@grep -qx "tcolorbox" $@ || { echo "FAIL: tcolorbox module missing"; exit 1; }
	@grep -q "Flex Color Box" $@ || { echo "FAIL: Flex Color Box missing"; exit 1; }
	@grep -q "title={Example Box}, colback=gray!10" $@ || { echo "FAIL: tcolorbox Argument 1 options missing"; exit 1; }

$(OUT_DIR)/enumitem.lyx: test/enumitem.md $(WRITER) | $(OUT_DIR)
	$(PANDOC) -s -t ./$(WRITER)+enumitem $< -o $@
	$(call check_lyx,$@)
	@grep -qx "enumitem" $@ || { echo "FAIL: enumitem module missing"; exit 1; }
	@grep -q "Argument 1" $@ || { echo "FAIL: enumitem Argument 1 missing"; exit 1; }

test: $(OUT_DIR)/core.lyx $(OUT_DIR)/multicol.lyx $(OUT_DIR)/tcolorbox.lyx $(OUT_DIR)/enumitem.lyx
	@# Verify fragment mode (without -s) emits body layouts only
	@frag=$$(printf 'Hello *world*\n' | $(PANDOC) -t ./$(WRITER)); \
	 echo "$$frag" | grep -q "^\\\\begin_layout Standard" || { echo "FAIL: fragment missing layout"; exit 1; }; \
	 ! echo "$$frag" | grep -q "^\\\\begin_header" || { echo "FAIL: fragment must not emit header"; exit 1; }; \
	 echo "  fragment mode OK"
	@# Verify -H (include-in-header), -V variables, and --top-level-division
	@tmp=$$(mktemp); trap "rm -f $$tmp" EXIT; \
	 printf '\\usepackage{lipsum}\n' > "$$tmp"; \
	 out=$$(printf '# Ch 1\n\nHi\n' | $(PANDOC) -s -H "$$tmp" -V lyx-modules=theorems-std -V documentclass=book --top-level-division=chapter -t ./$(WRITER)+multicol); \
	 echo "$$out" | grep -Fqx '\textclass book' || { echo "FAIL: -V documentclass"; exit 1; }; \
	 echo "$$out" | grep -Fqx '\usepackage{lipsum}' || { echo "FAIL: -H header-includes"; exit 1; }; \
	 echo "$$out" | grep -Fqx 'theorems-std' || { echo "FAIL: -V lyx-modules"; exit 1; }; \
	 echo "$$out" | grep -Fqx 'multicol' || { echo "FAIL: +multicol module"; exit 1; }; \
	 echo "$$out" | grep -Fqx '\begin_layout Chapter' || { echo "FAIL: --top-level-division=chapter"; exit 1; }; \
	 echo "  CLI flags (-H, -V, --top-level-division) OK"
	@echo "All tests passed."

test-pdf: $(OUT_DIR)/core.lyx $(OUT_DIR)/multicol.lyx $(OUT_DIR)/tcolorbox.lyx $(OUT_DIR)/enumitem.lyx
	@command -v lyx >/dev/null 2>&1 && command -v pdflatex >/dev/null 2>&1 || { echo "lyx or pdflatex missing"; exit 1; }
	@for f in $^; do \
	   base=$$(basename $$f .lyx); \
	   tmp=$$(mktemp -d); \
	   cp $$f $$tmp/; \
	   udir=""; \
	   if [ ! -w "$$HOME/.lyx" ]; then mkdir -p /tmp/lyx_userdir; udir="-userdir /tmp/lyx_userdir"; fi; \
	   (cd $$tmp && lyx $$udir -e pdflatex $$base.lyx >/dev/null 2>&1 && \
	    pdflatex -interaction=nonstopmode $$base.tex >/dev/null 2>&1) || { rm -rf $$tmp; echo "FAIL: PDF compilation failed for $$base"; exit 1; }; \
	   [ -f "$$tmp/$$base.pdf" ] || { rm -rf $$tmp; echo "FAIL: PDF not generated for $$base"; exit 1; }; \
	   rm -rf $$tmp; \
	   echo "  PDF OK: $$base.pdf"; \
	 done

install: $(WRITER)
	mkdir -p $(PREFIX)/custom
	cp $(WRITER) $(PREFIX)/custom/$(WRITER)
	@echo "Installed to $(PREFIX)/custom/$(WRITER)"
	@echo "Usage: pandoc -s -t $(WRITER) input.md -o output.lyx"

clean:
	rm -rf $(OUT_DIR)
