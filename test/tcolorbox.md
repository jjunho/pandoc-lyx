---
title: "Opt-in Module: tcolorbox"
documentclass: article
lang: en
papersize: a4
geometry: margin=2cm
---

# Color Box

::: {.colorbox}
**Note:** This block renders as a native LyX `Flex Color Box` inset when the
`+tcolorbox` extension is enabled.

- Bullet inside the box
- Second item
:::

::: {.tcolorbox}
The `.tcolorbox` class is an alias for `.colorbox`.
:::

::: {.colorbox title="Example Box" options="colback=gray!10"}
A color box can also take `title="..."` and raw `options="..."` passed through `Argument 1`.
:::

::: {.colorbox title="Special [1] {a} C:\path & 100%" opts="colback=blue!5"}
Titles with brackets, braces, backslashes, and LaTeX specials are escaped safely.
:::
