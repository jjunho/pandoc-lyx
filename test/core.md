---
title: "Pandoc to LyX: Core Features"
author:
  - Ada Lovelace
  - Alan Turing
date: "2026"
abstract: |
  First paragraph of the abstract exercising multi-paragraph LyX Abstract layouts.

  Second paragraph of the abstract.
documentclass: article
lang: en
fontsize: 11pt
papersize: a4
geometry: margin=2cm
linestretch: 1.5
colorlinks: true
header-includes:
  - '\usepackage{microtype}'
---

# Introduction {#sec:intro}

This document exercises core LyX 2.5 (format 643) features with **no optional
modules enabled**.

Paragraph with **bold**, *italic* (and _nested *emphasis* preserved_), ~~strikeout~~,
[underlined]{.underline}, [Small Caps]{.smallcaps}, `inline code`, H~2~O, and E=mc^2^.

Quotes: "double quotes" and 'single quotes'.
Hard line break\
followed by a second line.

Special characters and backslash: & % $ # _ { } ~ ^ and `C:\Users\demo`.

See [Section 1](#sec:intro), Section [](#sec:intro), [](#sec:intro){.nameref},
[Pandoc](https://pandoc.org), and [Contact](mailto:user@example.org).[^fn1]

[^fn1]: A footnote with *emphasis*.

    And a second paragraph inside the footnote.

# Unnumbered Heading {.unnumbered}

## Lists and Quotes

- First bullet
  - Nested bullet A
  - Nested bullet B
- Second bullet

1. First numbered item
2. Second numbered item
   1. Nested numbered item

Multi-word Term
: First paragraph of definition text.

  Second paragraph inside the definition.

  - Nested bullet inside definition

> A block quotation spanning a single paragraph.
>
> - Quoted list item
>
> > Nested block quotation.

```python
def greet(name):
    return f"Hello, {name}!"
```

| Line blocks preserve
|     leading indentation
| across lines.

---

# Math and Tables

Inline math $E = mc^2$ and display math:

$$
\int_{-\infty}^{\infty} e^{-x^2}\,dx = \sqrt{\pi}
$$

$$
\begin{align}
a &= b + c \\
d &= e + f
\end{align}
$$

## Booktabs Table (Default)

: Booktabs sample table {#tbl:booktabs}

| Left | Center | Right |
|:-----|:------:|------:|
| Alpha | 1 | 10.5 |
| Beta | 2 | 20.0 |

## Grid Table with Proportional Widths

::: {.grid .center colwidths="30,70"}
| Concept | Description |
|:--------|:------------|
| Separation | Core LyX 643 output requires no external LyX modules. |
| Opt-in | Modules are enabled explicitly via Pandoc extensions. |
:::

## Borderless Table

::: {.borderless}
| Key | Value |
|-----|-------|
| Format | LyX 643 |
| Writer | Lua |
:::

# Core Layout Helpers

::: {.center .footnotesize}
Centered footnotesize text with [larger span]{.large} and [hidden]{.phantom} phantom width.
:::

::: {.noindent}
Left text[]{.hfill}Right text
:::

::: {.vspace size="smallskip"}
:::

```{=latex}
% Raw LaTeX comment line
\noindent\emph{Second line of multi-line ERT}
```

```{=context}
\starttext
```

::: {.multicol cols="2"}
When the `+multicol` extension is disabled, this div degrades cleanly to standard paragraphs without emitting an undefined LyX inset.
:::
