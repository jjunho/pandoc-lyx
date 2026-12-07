PANDOC ?= pandoc
WRITER := lyx.lua
OUT_DIR := test/output
PREFIX ?= $(HOME)/.local/share/pandoc

.PHONY: all test test-pdf lint format install clean

all: lint test

lint:
	@luac -p $(WRITER) && echo "  Lua syntax OK"
	@leaks=$$(luac -l -p $(WRITER) | grep 'SETTABUP.*_ENV' | grep -Ev '"(Extensions|Template|Writer)"' || true); \
	 if [ -n "$$leaks" ]; then echo "FAIL: unexpected global assignments:"; echo "$$leaks"; exit 1; fi; \
	 echo "  Lua globals OK"
	@if command -v luacheck >/dev/null 2>&1; then \
	   luacheck $(WRITER) && echo "  luacheck OK"; \
	 else \
	   echo "  luacheck skipped (not installed)"; \
	 fi
	@if command -v stylua >/dev/null 2>&1; then \
	   stylua --check $(WRITER) && echo "  stylua OK"; \
	 else \
	   echo "  stylua skipped (not installed)"; \
	 fi

format:
	@command -v stylua >/dev/null 2>&1 || { echo "stylua not installed (install via cargo install stylua)"; exit 1; }
	stylua $(WRITER)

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
	   err=$$(mktemp); udir_tmp=""; udir=""; \
	   trap 'rm -f "$$err"; [ -n "$$udir_tmp" ] && rm -rf "$$udir_tmp"' EXIT; \
	   if [ ! -w "$$HOME/.lyx" ]; then udir_tmp=$$(mktemp -d); udir="-userdir $$udir_tmp"; fi; \
	   lyx $$udir -e pdflatex $(1) >/dev/null 2>"$$err" || { echo "FAIL: lyx export failed for $(1)"; cat "$$err"; exit 1; }; \
	   if [ -s "$$err" ]; then echo "FAIL: lyx emitted parser/export errors for $(1):"; cat "$$err"; exit 1; fi; \
	   echo "  lyx -e pdflatex OK (clean): $(1)"; \
	 fi
endef

$(OUT_DIR)/core.lyx: test/core.md $(WRITER) | $(OUT_DIR)
	$(PANDOC) -s --toc -t ./$(WRITER) $< -o $@
	$(call check_lyx,$@)
	@! grep -q "^\\\\begin_modules" $@ || { echo "FAIL: core.lyx must not emit modules"; exit 1; }
	@! grep -q "Flex Multiple Columns" $@ || { echo "FAIL: disabled +multicol leaked into core.lyx"; exit 1; }
	@head -n 1 $@ | grep -Fq "#LyX 2.5 created this file." || { echo "FAIL: wrong LyX version header"; exit 1; }
	@tex=$${@%.lyx}.tex; if [ -f "$$tex" ]; then \
	   grep -Fq 'colorlinks=true' "$$tex" || { echo "FAIL: colorlinks=true missing in core.tex"; exit 1; }; \
	   grep -Fq '\begin{abstract}' "$$tex" && grep -Fq 'Second paragraph of the abstract.' "$$tex" || { echo "FAIL: abstract missing in core.tex"; exit 1; }; \
	   grep -Fq '\rule[0.5ex]{1\columnwidth}{1pt}' "$$tex" || { echo "FAIL: HorizontalRule missing in core.tex"; exit 1; }; \
	   grep -Fq '\href{mailto:user@example.org}{Contact}' "$$tex" || { echo "FAIL: mailto href broken in core.tex"; exit 1; }; \
	   grep -Fq '\hyperref[sec:intro]{Section 1}' "$$tex" || { echo "FAIL: named internal ref missing in core.tex"; exit 1; }; \
	   grep -Fq '\nameref{sec:intro}' "$$tex" || { echo "FAIL: nameref missing in core.tex"; exit 1; }; \
	   grep -Fq '\item [{Multi-word~Term}]' "$$tex" || { echo "FAIL: multi-word DefinitionList broken in core.tex"; exit 1; }; \
	   grep -Fq '\begin{verse}' "$$tex" || { echo "FAIL: LineBlock verse missing in core.tex"; exit 1; }; \
	   grep -Fq '\begin{align}' "$$tex" || { echo "FAIL: align math missing in core.tex"; exit 1; }; \
	   grep -Fq '\caption{Booktabs sample table}\label{tbl:booktabs}' "$$tex" || { echo "FAIL: table caption/label missing in core.tex"; exit 1; }; \
	   grep -Fq '\noindent\emph{Second line of multi-line ERT}' "$$tex" || { echo "FAIL: multi-line ERT collapsed in core.tex"; exit 1; }; \
	   ! grep -Fq '\starttext' "$$tex" || { echo "FAIL: {=context} raw block leaked into core.tex"; exit 1; }; \
	 fi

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
	@tex=$${@%.lyx}.tex; if [ -f "$$tex" ]; then \
	   grep -Fq '[label=\Alph*.]' "$$tex" || { echo "FAIL: UpperAlpha missing in enumitem.tex"; exit 1; }; \
	   grep -Fq '[label=\alph*.]' "$$tex" || { echo "FAIL: LowerAlpha missing in enumitem.tex"; exit 1; }; \
	   grep -Fq '[label=\Roman*.]' "$$tex" || { echo "FAIL: UpperRoman missing in enumitem.tex"; exit 1; }; \
	   grep -Fq '[label=(\roman*)]' "$$tex" || { echo "FAIL: LowerRoman TwoParens missing in enumitem.tex"; exit 1; }; \
	   grep -Fq '[start=3]' "$$tex" || { echo "FAIL: start=3 missing in enumitem.tex"; exit 1; }; \
	   grep -Fq '[label=\alph*)]' "$$tex" || { echo "FAIL: LowerAlpha OneParen missing in enumitem.tex"; exit 1; }; \
	 fi

test: $(OUT_DIR)/core.lyx $(OUT_DIR)/multicol.lyx $(OUT_DIR)/tcolorbox.lyx $(OUT_DIR)/enumitem.lyx
	@# Verify fragment mode (without -s) emits body layouts only
	@frag=$$(printf 'Hello *world*\n' | $(PANDOC) -t ./$(WRITER)); \
	 echo "$$frag" | grep -q "^\\\\begin_layout Standard" || { echo "FAIL: fragment missing layout"; exit 1; }; \
	 ! echo "$$frag" | grep -q "^\\\\begin_header" || { echo "FAIL: fragment must not emit header"; exit 1; }; \
	 echo "  fragment mode OK"
	@# Verify -H (include-in-header), -V variables, and --top-level-division
	@tmp=$$(mktemp); trap 'rm -f "$$tmp"' EXIT; \
	 printf '\\usepackage{lipsum}\n' > "$$tmp"; \
	 out=$$(printf '# Ch 1\n\nHi\n' | $(PANDOC) -s -H "$$tmp" -V lyx-modules=theorems-std -V documentclass=book --top-level-division=chapter -t ./$(WRITER)+multicol); \
	 echo "$$out" | grep -Fqx '\textclass book' || { echo "FAIL: -V documentclass"; exit 1; }; \
	 echo "$$out" | grep -Fqx '\usepackage{lipsum}' || { echo "FAIL: -H header-includes"; exit 1; }; \
	 echo "$$out" | grep -Fqx 'theorems-std' || { echo "FAIL: -V lyx-modules"; exit 1; }; \
	 echo "$$out" | grep -Fqx 'multicol' || { echo "FAIL: +multicol module"; exit 1; }; \
	 echo "$$out" | grep -Fqx '\begin_layout Chapter' || { echo "FAIL: --top-level-division=chapter"; exit 1; }; \
	 out2=$$(printf 'Hi\n' | $(PANDOC) -s -V lyx-textclass=memoir -V lyx-language-package=none -t ./$(WRITER)); \
	 echo "$$out2" | grep -Fqx '\textclass memoir' || { echo "FAIL: -V lyx-textclass"; exit 1; }; \
	 echo "$$out2" | grep -Fqx '\language_package none' || { echo "FAIL: -V lyx-language-package"; exit 1; }; \
	 out3=$$(printf -- '---\nheader-includes: |\n  ```{=latex}\n  \\usepackage[bidi=basic]{babel}\n  ```\n---\n\nHi\n' | $(PANDOC) -s -t ./$(WRITER)); \
	 echo "$$out3" | grep -Fqx '\usepackage[bidi=basic]{babel}' || { echo "FAIL: header-includes MetaBlocks"; exit 1; }; \
	 echo "  CLI flags (-H, -V, --top-level-division, lyx-language-package, MetaBlocks) OK"
	@# Verify HTML colspan/rowspan, Figure caption+label+width=50%, natbib+biblio, and dynamic quotes
	@if command -v lyx >/dev/null 2>&1; then \
	   td=$$(mktemp -d); err=$$(mktemp); udir=""; \
	   trap 'rm -rf "$$td" "$$err"' EXIT; \
	   if [ ! -w "$$HOME/.lyx" ]; then mkdir -p "$$td/lyxuser"; udir="-userdir $$td/lyxuser"; fi; \
	   printf '<table><caption>Spans</caption><thead><tr><th colspan="2">H</th><th>R</th></tr></thead><tbody><tr><td rowspan="2">T</td><td>B1</td><td>C1</td></tr><tr><td>B2</td><td>C2</td></tr></tbody></table>\n' \
	     | $(PANDOC) -s -f html -t ./$(WRITER) -o "$$td/span.lyx"; \
	   lyx $$udir -e pdflatex "$$td/span.lyx" >/dev/null 2>"$$err" && [ ! -s "$$err" ] || { echo "FAIL: colspan/rowspan lyx export"; cat "$$err"; exit 1; }; \
	   grep -Fq '\multicolumn{2}' "$$td/span.tex" && grep -Fq '\multirow{2}{*}{T}' "$$td/span.tex" || { echo "FAIL: colspan/rowspan tex"; exit 1; }; \
	   printf '![Cap](img.png){#fig:x width=50%%}\n' | $(PANDOC) -s -t ./$(WRITER) -o "$$td/fig.lyx"; \
	   lyx $$udir -e pdflatex "$$td/fig.lyx" >/dev/null 2>"$$err" && [ ! -s "$$err" ] || { echo "FAIL: figure lyx export"; cat "$$err"; exit 1; }; \
	   grep -Fq 'width=0.5\columnwidth' "$$td/fig.tex" && grep -Fq '\caption{Cap}\label{fig:x}' "$$td/fig.tex" || { echo "FAIL: figure width/label tex"; exit 1; }; \
	   printf -- '---\nlang: fr\ncite-engine: natbib\nbibliography: refs.bib\n---\n\n"Bonjour" [cf. @k, p. 4].\n' \
	     | $(PANDOC) -s -t ./$(WRITER) -o "$$td/bib.lyx"; \
	   lyx $$udir -e pdflatex "$$td/bib.lyx" >/dev/null 2>"$$err" && [ ! -s "$$err" ] || { echo "FAIL: bib/quotes lyx export"; cat "$$err"; exit 1; }; \
	   grep -Fq '\og Bonjour\fg{}' "$$td/bib.tex" || { echo "FAIL: French dynamic quotes"; exit 1; }; \
	   grep -Fq '\citep[cf.][p.' "$$td/bib.tex" && grep -Fq '\bibliography{refs}' "$$td/bib.tex" || { echo "FAIL: natbib/bibtex"; exit 1; }; \
	   printf '::: {.longtable .center}\n| A | B |\n|---|---|\n| 1 | 2 |\n:::\n' \
	     | $(PANDOC) -s -t ./$(WRITER) -o "$$td/lt.lyx"; \
	   lyx $$udir -e pdflatex "$$td/lt.lyx" >/dev/null 2>"$$err" && [ ! -s "$$err" ] || { echo "FAIL: longtable lyx export"; cat "$$err"; exit 1; }; \
	   grep -Fq '\begin{longtable}[c]{ll}' "$$td/lt.tex" && grep -Fq '\endhead' "$$td/lt.tex" || { echo "FAIL: longtable tex"; exit 1; }; \
	   printf '::: {.footnotesize}\n```text\ncode line\n```\n\n> quote line\n\n| verse line\n:::\n\n::: {.small .compact}\n1) item one\n:::\n\n```{.tiny}\ndirect size\n```\n' \
	     | $(PANDOC) -s -t ./$(WRITER)+enumitem -o "$$td/sz.lyx"; \
	   lyx $$udir -e pdflatex "$$td/sz.lyx" >/dev/null 2>"$$err" && [ ! -s "$$err" ] || { echo "FAIL: div size propagation lyx export"; cat "$$err"; exit 1; }; \
	   grep -Fq '{\footnotesize code~line}' "$$td/sz.tex" && grep -Fq '{\footnotesize quote line}' "$$td/sz.tex" && grep -Fq '{\footnotesize verse line}' "$$td/sz.tex" && grep -Fq '{\small item one}' "$$td/sz.tex" && grep -Fq '{\tiny direct~size}' "$$td/sz.tex" || { echo "FAIL: div size propagation tex"; cat "$$td/sz.tex"; exit 1; }; \
	   echo "  edge cases (spans, figure, natbib/bibtex, dynamic quotes, longtable, div-size) OK"; \
	 fi
	@echo "All tests passed."

test-pdf: $(OUT_DIR)/core.lyx $(OUT_DIR)/multicol.lyx $(OUT_DIR)/tcolorbox.lyx $(OUT_DIR)/enumitem.lyx
	@command -v lyx >/dev/null 2>&1 && command -v pdflatex >/dev/null 2>&1 || { echo "lyx or pdflatex missing"; exit 1; }
	@for f in $^; do \
	   base=$$(basename $$f .lyx); \
	   tmp=$$(mktemp -d); \
	   cp $$f $$tmp/; \
	   udir=""; \
	   if [ ! -w "$$HOME/.lyx" ]; then mkdir -p "$$tmp/lyxuser"; udir="-userdir $$tmp/lyxuser"; fi; \
	   if ! (cd $$tmp && lyx $$udir -e pdflatex $$base.lyx >$$base.lyx.log 2>&1 && \
	         pdflatex -interaction=nonstopmode $$base.tex >$$base.pdf.log 2>&1); then \
	     echo "FAIL: PDF compilation failed for $$base"; \
	     grep -A2 '^!' "$$tmp/$$base.pdf.log" 2>/dev/null | head -n 20 || tail -n 20 "$$tmp/$$base.lyx.log"; \
	     rm -rf $$tmp; exit 1; \
	   fi; \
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
