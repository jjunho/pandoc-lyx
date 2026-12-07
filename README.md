# pandoc-lyx

An idiomatic, single-file Pandoc custom Lua writer that converts any Pandoc-supported input format to **LyX 2.5** (`.lyx`, format 643).

- **Pure Pandoc conventions:** built on `pandoc.scaffolding.Writer`, `Template()`, standard Pandoc metadata/variables (`documentclass`, `lang`, `fontsize`, `papersize`, `geometry`, `linestretch`, `header-includes`, `--toc`, `--template`), and `-s`/`--standalone` vs fragment mode.
- **Strictly opt-in LyX modules:** mirrors LyX's *Document → Settings → Modules* via Pandoc's native `Extensions` (`+multicol`, `+tcolorbox`, `+enumitem`). Disabled by default so output never depends on modules you did not request.
- **Single-file install:** drop `lyx.lua` into Pandoc's `custom/` directory and use it anywhere.

## Requirements

- [Pandoc](https://pandoc.org/) 3.0+ (tested with Pandoc 3.11)
- [LyX](https://www.lyx.org/) 2.5+ (format 643) to open or compile `.lyx` files

## Installation

Copy `lyx.lua` to your Pandoc user data directory (`~/.local/share/pandoc/custom/` on Linux/macOS):

```bash
make install
```

Or invoke it directly by path without installing:

```bash
pandoc -s -t ./lyx.lua input.md -o output.lyx
```

## Usage

### Standalone document (`-s`)

```bash
pandoc -s -t lyx.lua input.md -o output.lyx
pandoc -s --toc -t lyx.lua input.docx -o output.lyx
```

Without `-s`, Pandoc emits only the LyX body layouts (fragment mode), matching `-t latex` and `-t html`.

### Opt-in LyX modules (`Extensions`)

All LyX modules are **disabled by default**. Enable only the ones you want using standard Pandoc extension syntax:

```bash
pandoc -s -t lyx.lua+multicol+tcolorbox+enumitem input.md -o output.lyx
```

Enabling an extension both activates its writer support and declares the corresponding module in `\begin_modules` of the generated `.lyx` header. When an extension is disabled, its custom divs/spans degrade cleanly to ordinary content without emitting undefined LyX insets.

| Extension | LyX module | Enabled syntax |
| --- | --- | --- |
| `+multicol` | `multicol` | `::: {.multicol cols="2"}` (optional `.ragged` / `ragged="true"`) and `[]{.columnbreak}` |
| `+tcolorbox` | `tcolorbox` | `::: {.colorbox}` or `::: {.tcolorbox}` (optional `title="..."`, `options="..."` / `opts="..."`) |
| `+enumitem` | `enumitem` | Alphabetical/Roman ordered lists (`A.  `, `a.`, `I.`, `i.`), custom `start` and delimiters (`a)`, `(i)`), `::: {.compact}`, and `list-opts="..."` |

To declare additional raw LyX modules (for use with raw LyX blocks or custom templates), pass `lyx-modules` in YAML metadata or `-V lyx-modules=theorems-std`.

## Standard Metadata & Variables

Standard Pandoc LaTeX/document variables work out of the box in YAML frontmatter or via `-M` / `-V`:

| Variable | Example | LyX header setting |
| --- | --- | --- |
| `title`, `author`, `date`, `abstract` | `author: [Alice, Bob]` | `Title`, `Author`, `Date`, `Abstract` layouts (supports multi-paragraph `abstract`) |
| `documentclass` | `article`, `report`, `book`, `memoir` | `\textclass` (default: `article`; override via `lyx-textclass`) |
| `lang` | `en`, `pt-BR`, `de`, `fr`, `ko`, … | `\language` (BCP-47 mapped to LyX babel names; override with `lyx-language`) |
| `fontsize` | `10pt`, `11pt`, `12pt` | `\paperfontsize` |
| `papersize` | `a4`, `letter`, `b4`, … | `\papersize` |
| `geometry` | `margin=2cm` or `left=1.5cm, top=2cm` | `\use_geometry true` + LyX margin directives |
| `linestretch` | `1`, `1.5`, `2`, `1.25` | `\spacing` (`single`, `onehalf`, `double`, `other`) |
| `mainfont`, `sansfont`, `monofont` | `tgpagella` or `"Libertinus Serif"` | `\font_roman`, `\font_sans`, `\font_typewriter` (set `use-non-tex-fonts: true` for system fonts) |
| `header-includes` | YAML list or `-H preamble.tex` | `\begin_preamble ... \end_preamble` |
| `colorlinks` / `hyperref` | `true` | `\use_hyperref true` (and `\pdf_colorlinks true` when `colorlinks: true`) |
| `cite-engine`, `biblio-style`, `bibliography` | `natbib`, `plainnat`, `refs.bib` | `\cite_engine`, `\biblio_style`, and `CommandInset bibtex` (placed at `#refs` div if present, else at end of document) |
| `indent` | `false` | `\paragraph_separation skip` (default: `indent`) |
| `secnumdepth`, `toc-depth` | `3` | `\secnumdepth`, `\tocdepth` |
| `toc` / `--toc` | flag or `true` | `\begin_inset CommandInset toc` |
| `table-style` | `booktabs` (default), `grid`, `borderless` | Table borders (also per-table via `{.booktabs}`, `{.grid}`, `{.borderless}`) |
| `center-tables` | `true` | Center tables by default |
| `longtables` | `true` | Emit native LyX `longtable` (also per-table via `::: {.longtable}`) |
| `lyx-modules` | YAML list or `-V` | Extra entries in `\begin_modules` |
| `lyx-language-package` | `default`, `auto`, `babel`, `none` | `\language_package` (default: `default`; use `none` to configure `babel` manually in `header-includes`) |
| `lyx-quotes-style` | `english`, `french`, `german`, … | `\quotes_style` |

### Custom templates and defaults files

Override the built-in LyX 643 template with `--template`:

```bash
pandoc -s -t lyx.lua --template=my-template.lyx input.md -o output.lyx
```

For recurring institutional or book setups, combine a Pandoc defaults file (`-d profile.yaml`), a `--template`, and any `--lua-filter` without modifying `lyx.lua`:

```yaml
# defaults.yaml
to: lyx.lua+multicol+tcolorbox+enumitem
standalone: true
variables:
  papersize: a4
  geometry: margin=2cm
```

## Core Formatting & Helpers

Supported out of the box (no modules required):

- Headings (including `{.unnumbered}` → `Section*` / `Chapter*`, and `--top-level-division`)
- Paragraphs, hard line breaks (`\` or `[]{.newline}`), block quotes (with nested lists/quotes via `\begin_deeper`), definition lists (multi-word protected terms + nested blocks), line blocks (`Verse` layout with native `\hspace*{}`), code blocks (`LyX-Code`), horizontal rules (`CommandInset line`)
- Inline emphasis (including nested emphasis), bold, inline code, strikeout, underline, small caps, superscript, subscript, dynamic language-aware quotes, inline/display math (including top-level AMS environments like `align`), footnotes, citations (`basic`, `natbib`, `biblatex` with prefix/suffix/mode), internal cross-references (`[](#id)`, `[](#id){.formatted|.nameref|.pageref|.eqref|.vref}`, or named `\hyperref` links), external URLs and `mailto:` links, images/figures (with `width`, `height`, `scale`, `keepAspectRatio`, normalizing `%` → `col%` and `px` → `pt`)
- Tables (`booktabs`, `grid`, `borderless`, captions + labels via `Float table`, `colspan`/`rowspan`, column & cell alignments, proportional widths from Pandoc or `colwidths="30,70"`, `arraystretch="1.25"`)
- Core LyX helpers: Div classes `.center`, `.left`, `.right`, `.noindent`, `.singlespace`, `.onehalf`, `.doublespace`, `.pagebreak`/`.newpage`, `.vspace` (`size="smallskip|medskip|bigskip|..."`), size classes (`.tiny` … `.largest`), `#id` labels; Span classes `.phantom`, `.hfill`, `.hrulefill`, `.hspacefill`, `.newline`; raw blocks/inlines (`{=lyx}` and `{=latex}` / `{=tex}`, including multi-line ERT)

## Testing & Linting

```bash
make lint      # Lua syntax & global-leak check (luac), plus luacheck & stylua --check if installed
make format    # Format lyx.lua with stylua (stylua.toml)
make test      # Convert fixtures + edge cases and validate zero-error LyX export (lyx -e pdflatex)
make test-pdf  # Export to LaTeX via LyX and compile every fixture with pdflatex
```

## License

[MIT](LICENSE)
