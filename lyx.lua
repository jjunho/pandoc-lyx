-- lyx.lua -- Idiomatic Pandoc custom Lua writer for LyX 2.5 (format 643)
--
-- Usage:
--   pandoc -s -t lyx.lua input.md -o output.lyx
--   pandoc -s -t lyx.lua+multicol+tcolorbox+enumitem input.md -o output.lyx
--   pandoc -t lyx.lua input.md                         # body fragment only
--
-- Requires Pandoc 3.0+ (tested with Pandoc 3.11 and LyX 2.5, format 643).

local layout = pandoc.layout
local literal = layout.literal
local cr = layout.cr
local blankline = layout.blankline
local concat = layout.concat

-- ═══════════════════════════════════════════════════════════════════════
-- OPT-IN EXTENSIONS (mirroring LyX Document -> Settings -> Modules)
-- All disabled by default; enable via: -t lyx.lua+multicol+tcolorbox+enumitem
-- ═══════════════════════════════════════════════════════════════════════

Extensions = {
  multicol = false, -- LyX 'multicol' module: Div .multicol (cols, .ragged) & Span .columnbreak
  tcolorbox = false, -- LyX 'tcolorbox' module: Div .colorbox / .tcolorbox
  enumitem = false, -- LyX 'enumitem' module: OrderedList UpperAlpha/LowerAlpha, Div .compact, list-opts
}

local MODULE_EXTENSIONS = { 'multicol', 'tcolorbox', 'enumitem' }

-- ═══════════════════════════════════════════════════════════════════════
-- DEFAULT STANDALONE TEMPLATE (-s / --standalone, overridable via --template)
-- ═══════════════════════════════════════════════════════════════════════

function Template()
  return [[#LyX $lyx-version$ created this file. For more info see https://www.lyx.org/
\lyxformat 643
\begin_document
\begin_header
\save_transient_properties true
\origin unavailable
\textclass $lyx-textclass$
$if(lyx-preamble)$
\begin_preamble
$for(lyx-preamble)$$lyx-preamble$
$endfor$\end_preamble
$endif$
\use_default_options true
$if(lyx-modules)$
\begin_modules
$for(lyx-modules)$$lyx-modules$
$endfor$\end_modules
$endif$
\maintain_unincluded_children no
\language $lyx-language$
\language_package $lyx-language-package$
\inputencoding utf8
\fontencoding auto
\font_roman $lyx-font-roman$
\font_sans $lyx-font-sans$
\font_typewriter $lyx-font-typewriter$
\font_math "auto" "auto"
\font_default_family default
\use_non_tex_fonts $lyx-non-tex-fonts$
\font_sc false
\font_roman_osf false
\font_sans_osf false
\font_typewriter_osf false
\font_sf_scale 100 100
\font_tt_scale 100 100
\use_microtype false
\use_dash_ligatures true
\graphics default
\default_output_format default
\output_sync 0
\bibtex_command default
\index_command default
\float_placement class
\float_alignment class
\paperfontsize $lyx-paperfontsize$
$if(lyx-spacing)$
\spacing $lyx-spacing$
$endif$
\use_hyperref $lyx-use-hyperref$
$if(lyx-hyperref-opts)$
$for(lyx-hyperref-opts)$$lyx-hyperref-opts$
$endfor$$endif$
\papersize $lyx-papersize$
\use_geometry $lyx-use-geometry$
\use_package amsmath 1
\use_package amssymb 1
\use_package cancel 1
\use_package esint 1
\use_package mathdots 1
\use_package mathtools 1
\use_package mhchem 1
\use_package stackrel 1
\use_package stmaryrd 1
\use_package undertilde 1
\cite_engine $lyx-cite-engine$
\cite_engine_type $lyx-cite-engine-type$
$if(lyx-biblio-style)$
\biblio_style $lyx-biblio-style$
$endif$
$if(lyx-biblatex-bibstyle)$
\biblatex_bibstyle $lyx-biblatex-bibstyle$
$endif$
$if(lyx-biblatex-citestyle)$
\biblatex_citestyle $lyx-biblatex-citestyle$
$endif$
\use_bibtopic false
\use_indices false
\paperorientation portrait
\suppress_date false
\justification default
\crossref_package refstyle
\use_formatted_ref 0
\use_minted 0
\use_lineno 0
\backgroundcolor none
\fontcolor none
\notefontcolor lightgray
\boxbgcolor red
\table_border_color default
\table_odd_row_color default
\table_even_row_color default
\table_alt_row_colors_start 1
\index Index
\shortcut idx
\color #008000
\end_index
$for(lyx-margins)$
$lyx-margins$
$endfor$
\secnumdepth $lyx-secnumdepth$
\tocdepth $lyx-tocdepth$
\paragraph_separation $lyx-paragraph-separation$
\paragraph_indentation default
\is_math_indent 0
\math_numbering_side default
\quotes_style $lyx-quotes-style$
\dynamic_quotes 1
\papercolumns 1
\papersides 1
\paperpagestyle default
\tablestyle default
\tracking_changes false
\output_changes false
\change_bars false
\postpone_fragile_content true
\html_math_output 0
\html_css_as_file 0
\html_be_strict false
\docbook_table_output 0
\docbook_mathml_prefix 1
\docbook_mathml_version 0
\end_header

\begin_body
$if(title)$
\begin_layout Title
$title$
\end_layout
$endif$
$if(author)$
\begin_layout Author
$for(author)$$author$$sep$, $endfor$
\end_layout
$endif$
$if(date)$
\begin_layout Date
$date$
\end_layout
$endif$
$if(lyx-abstract)$
$lyx-abstract$
$endif$
$if(toc)$
\begin_layout Standard
\begin_inset CommandInset toc
LatexCommand tableofcontents

\end_inset
\end_layout
$endif$
$body$
$if(lyx-bibtex)$
$lyx-bibtex$
$endif$
\end_body
\end_document
]]
end

-- ═══════════════════════════════════════════════════════════════════════
-- LOW-LEVEL LYX 643 PRIMITIVES
-- ═══════════════════════════════════════════════════════════════════════

local function lyx_escape(s)
  -- In LyX format 643, only '\' needs escaping; \backslash must be on its own line at col 0.
  s = s:gsub('\\', '\n\\backslash\n')
  s = s:gsub('^\n', '')
  s = s:gsub('\n\n\\backslash\n', '\n\\backslash\n')
  return s
end

local function T(s)
  return literal(s)
end
local function E(s)
  return literal(lyx_escape(s))
end
local function render_doc(d)
  return tostring(d:render(200))
end

local function LAY_OPTS(name, content, opts)
  opts = opts or {}
  local d = T('\\begin_layout ' .. name)
  if opts.noindent then
    d = d .. cr .. T('\\noindent')
  end
  if opts.align and opts.align ~= '' then
    d = d .. cr .. T('\\align ' .. opts.align)
  end
  if opts.spacing and opts.spacing ~= '' then
    d = d .. cr .. T('\\paragraph_spacing ' .. opts.spacing)
  end
  if opts.size and opts.size ~= '' then
    d = d .. cr .. T('\\size ' .. opts.size)
  end
  return d .. cr .. content .. cr .. T('\\end_layout')
end

local function LAY(name, content)
  return LAY_OPTS(name, content, nil)
end

local function INS(inset_type, annotation, params, content, no_leading_cr)
  local ann = (annotation and annotation ~= '') and (' ' .. annotation) or ''
  local out = (no_leading_cr and T('') or cr) .. T('\\begin_inset ' .. inset_type .. ann) .. cr
  for _, p in ipairs(params or {}) do
    out = out .. T(p.key .. ' ' .. p.val) .. cr
  end
  if content ~= nil then
    out = out .. content .. cr
  end
  return out .. T('\\end_inset') .. cr
end

local function CMD(cmd, params)
  local out = cr .. T('\\begin_inset CommandInset ' .. cmd) .. cr
  for _, p in ipairs(params or {}) do
    if p.key == 'LatexCommand' then
      out = out .. T('LatexCommand ' .. p.val) .. cr
    else
      local val = tostring(p.val):gsub('\\', '\\\\'):gsub('"', '\\"')
      out = out .. T(p.key .. ' "' .. val .. '"') .. cr
    end
  end
  return out .. T('\\end_inset') .. cr
end

local function is_latex_format(fmt)
  return fmt == 'latex' or fmt == 'tex'
end

local function ERT(latex_str)
  local s = tostring(latex_str or ''):gsub('\n$', '')
  local lines = {}
  for line in (s .. '\n'):gmatch('([^\n]*)\n') do
    table.insert(lines, LAY('Plain Layout', E(line)))
  end
  return INS('ERT', '', { { key = 'status', val = 'open' } }, concat(lines, cr))
end

local function SEPARATOR_BLOCK()
  return LAY('Plain Layout', INS('Separator', 'plain', nil, nil, true))
end

local function normalize_lyx_length(val)
  if not val or val == '' then
    return nil
  end
  local s = tostring(val):match('^%s*(.-)%s*$')
  local pct = s:match('^([%d%.]+)%%$')
  if pct then
    return pct .. 'col%'
  end
  local px = s:match('^([%d%.]+)px$')
  if px then
    local pt = tonumber(px) * 0.75
    if pt then
      local formatted = string.format('%.2f', pt):gsub('%.?0+$', '')
      return formatted .. 'pt'
    end
  end
  return s
end

local function GRAPHICS(path, attrs)
  attrs = attrs or {}
  local width = normalize_lyx_length(attrs.width)
  local height = normalize_lyx_length(attrs.height)
  local out = cr .. T('\\begin_inset Graphics') .. cr .. T('\tfilename ' .. path) .. cr
  if attrs.lyxscale and attrs.lyxscale ~= '' then
    out = out .. T('\tlyxscale ' .. attrs.lyxscale) .. cr
  end
  if width then
    out = out .. T('\twidth ' .. width) .. cr
  end
  if height then
    out = out .. T('\theight ' .. height) .. cr
  end
  if attrs.scale and attrs.scale ~= '' then
    out = out .. T('\tscale ' .. attrs.scale) .. cr
  elseif not width and not height then
    out = out .. T('\tscale 100') .. cr
  end
  if attrs.keepAspectRatio == 'true' or attrs.keepAspectRatio == '' then
    out = out .. T('\tkeepAspectRatio') .. cr
  end
  if attrs.special and attrs.special ~= '' then
    out = out .. T('\tspecial ' .. attrs.special) .. cr
  end
  return out .. T('\\end_inset') .. cr
end

local function FLOAT(float_type, content, caption, label, caption_top)
  local label_doc = label
      and CMD('label', {
        { key = 'LatexCommand', val = 'label' },
        { key = 'name', val = label },
      })
    or nil
  local parts = {}
  local content_part = LAY('Plain Layout', content)
  local caption_part = nil
  if caption then
    local cap_body = label_doc and (label_doc .. caption) or caption
    caption_part = LAY('Plain Layout', INS('Caption', 'Standard', nil, LAY('Plain Layout', cap_body), true))
  end
  if caption_top and caption_part then
    table.insert(parts, caption_part)
    table.insert(parts, content_part)
  else
    table.insert(parts, content_part)
    if caption_part then
      table.insert(parts, caption_part)
    elseif label_doc then
      table.insert(parts, LAY('Plain Layout', label_doc))
    end
  end
  return INS('Float', float_type, {
    { key = 'placement', val = 'document' },
    { key = 'alignment', val = 'document' },
    { key = 'wide', val = 'false' },
    { key = 'sideways', val = 'false' },
    { key = 'status', val = 'open' },
  }, concat(parts, cr), true)
end

-- ═══════════════════════════════════════════════════════════════════════
-- METADATA & STANDARD PANDOC VARIABLE MAPPINGS
-- ═══════════════════════════════════════════════════════════════════════

local LANG_MAP = {
  ar = 'arabic_arabi',
  ca = 'catalan',
  cs = 'czech',
  da = 'danish',
  de = 'ngerman',
  el = 'greek',
  en = 'english',
  ['en-gb'] = 'british',
  ['en-us'] = 'american',
  eo = 'esperanto',
  es = 'spanish',
  eu = 'basque',
  fi = 'finnish',
  fr = 'french',
  gl = 'galician',
  he = 'hebrew',
  hu = 'magyar',
  it = 'italian',
  ja = 'japanese',
  ko = 'korean',
  la = 'latin',
  nb = 'norsk',
  nl = 'dutch',
  no = 'norsk',
  pl = 'polish',
  pt = 'portuguese',
  ['pt-br'] = 'brazilian',
  ['pt-pt'] = 'portuguese',
  ro = 'romanian',
  ru = 'russian',
  sv = 'swedish',
  tr = 'turkish',
  uk = 'ukrainian',
  zh = 'chinese-simplified',
  ['zh-cn'] = 'chinese-simplified',
  ['zh-tw'] = 'chinese-traditional',
}

local QUOTES_STYLE_MAP = {
  french = 'french',
  ngerman = 'german',
  german = 'german',
  polish = 'polish',
  russian = 'russian',
  swedish = 'swedish',
}

local SECTION_MAP = {
  article = { 'Section', 'Subsection', 'Subsubsection', 'Paragraph', 'Subparagraph' },
  scrartcl = { 'Section', 'Subsection', 'Subsubsection', 'Paragraph', 'Subparagraph' },
  report = { 'Chapter', 'Section', 'Subsection', 'Subsubsection', 'Paragraph' },
  scrreprt = { 'Chapter', 'Section', 'Subsection', 'Subsubsection', 'Paragraph' },
  book = { 'Chapter', 'Section', 'Subsection', 'Subsubsection', 'Paragraph' },
  scrbook = { 'Chapter', 'Section', 'Subsection', 'Subsubsection', 'Paragraph' },
  memoir = { 'Chapter', 'Section', 'Subsection', 'Subsubsection', 'Paragraph' },
}

local PART_SECTION_MAP = { 'Part', 'Chapter', 'Section', 'Subsection', 'Subsubsection', 'Paragraph' }

local SIZE_CLASSES = { 'tiny', 'footnotesize', 'small', 'normal', 'large', 'larger', 'largest' }

local ALIGN_MAP = {
  AlignLeft = 'left',
  AlignRight = 'right',
  AlignCenter = 'center',
  AlignDefault = 'left',
}

local function find_size_class(classes)
  if not classes then
    return nil
  end
  for _, sz in ipairs(SIZE_CLASSES) do
    if classes:includes(sz) then
      return sz
    end
  end
  return nil
end

local function is_doc(v)
  return pandoc.utils.type(v) == 'Doc'
end

local function meta_str(m)
  if m == nil then
    return ''
  end
  if type(m) == 'string' then
    return m
  end
  if type(m) == 'boolean' then
    return m and 'true' or 'false'
  end
  if type(m) == 'number' then
    return tostring(m)
  end
  if is_doc(m) then
    return render_doc(m)
  end
  return tostring(pandoc.utils.stringify(m))
end

local function raw_meta_str(m)
  if m == nil then
    return ''
  end
  if type(m) == 'string' then
    return m
  end
  if type(m) == 'number' or type(m) == 'boolean' then
    return tostring(m)
  end
  if is_doc(m) then
    return render_doc(m)
  end
  if m.t == 'MetaString' or m.t == 'RawBlock' or m.t == 'RawInline' or m.t == 'CodeBlock' or m.t == 'Code' then
    return m.text or ''
  end
  local buf = {}
  local function walk(el)
    local et = type(el)
    if et == 'string' then
      table.insert(buf, el)
      return
    end
    if is_doc(el) then
      table.insert(buf, render_doc(el))
      return
    end
    if et ~= 'table' and et ~= 'userdata' then
      return
    end
    local t = el.t
    if t == 'Str' or t == 'Code' or t == 'RawInline' or t == 'RawBlock' or t == 'CodeBlock' then
      table.insert(buf, el.text or '')
    elseif t == 'Space' or t == 'SoftBreak' then
      table.insert(buf, ' ')
    elseif t == 'LineBreak' then
      table.insert(buf, '\n')
    elseif el.content then
      for _, c in ipairs(el.content) do
        walk(c)
      end
    else
      for _, c in ipairs(el) do
        walk(c)
      end
    end
  end
  if
    m.t == 'MetaInlines'
    or m.t == 'MetaBlocks'
    or pandoc.utils.type(m) == 'Inlines'
    or pandoc.utils.type(m) == 'Blocks'
    or pandoc.utils.type(m) == 'List'
  then
    walk(m.c or m)
    return table.concat(buf)
  end
  return meta_str(m)
end

local function meta_lines(m)
  if m == nil then
    return {}
  end
  local out = {}
  local pt = pandoc.utils.type(m)
  if pt == 'Blocks' or (type(m) == 'table' and m.t == 'MetaBlocks') then
    for _, blk in ipairs(m) do
      local s = blk.text or raw_meta_str(blk)
      for ln in (s .. '\n'):gmatch('([^\n]*)\n') do
        if ln ~= '' then
          table.insert(out, ln)
        end
      end
    end
  elseif pt == 'List' or (type(m) == 'table' and m.t == nil and #m > 0) then
    for _, item in ipairs(m) do
      local s = raw_meta_str(item)
      for ln in (s .. '\n'):gmatch('([^\n]*)\n') do
        if ln ~= '' then
          table.insert(out, ln)
        end
      end
    end
  else
    local s = raw_meta_str(m)
    for ln in (s .. '\n'):gmatch('([^\n]*)\n') do
      if ln ~= '' then
        table.insert(out, ln)
      end
    end
  end
  return out
end

local function resolve_lang(raw)
  if not raw or raw == '' then
    return 'english'
  end
  local norm = raw:lower():gsub('_', '-')
  if LANG_MAP[norm] then
    return LANG_MAP[norm]
  end
  local base = norm:match('^([a-z]+)%-')
  if base and LANG_MAP[base] then
    return LANG_MAP[base]
  end
  return raw
end

local function resolve_papersize(raw)
  if not raw or raw == '' then
    return 'default'
  end
  local s = raw:lower():gsub('%s+', ''):gsub('paper$', '')
  if s == '' then
    return 'default'
  end
  return s
end

local function resolve_fontsize(raw)
  if not raw or raw == '' then
    return 'default'
  end
  local num = raw:lower():gsub('%s+', ''):match('^(%d+)pt?$')
  return num or raw
end

local function resolve_spacing(raw)
  if not raw or raw == '' then
    return nil
  end
  local s = raw:lower():gsub('%s+', '')
  if s == 'single' or s == '1' or s == '1.0' then
    return 'single'
  end
  if s == 'onehalf' or s == '1.25' or s == '1.5' then
    return 'onehalf'
  end
  if s == 'double' or s == '2' or s == '2.0' then
    return 'double'
  end
  local n = tonumber(s)
  if n then
    return 'other ' .. tostring(n)
  end
  return raw
end

local function parse_geometry(raw)
  local margin_keys = { 'leftmargin', 'topmargin', 'rightmargin', 'bottommargin', 'headheight', 'headsep', 'footskip' }
  local vals = {}
  local function set_key(k, v)
    if v and v ~= '' then
      vals[k] = v
    end
  end
  for _, line in ipairs(meta_lines(raw)) do
    for part in line:gmatch('[^,]+') do
      local k, v = part:match('^%s*([%w_%-]+)%s*=%s*(.-)%s*$')
      if k and v and v ~= '' then
        k = k:lower()
        if k == 'margin' then
          set_key('leftmargin', v)
          set_key('rightmargin', v)
          set_key('topmargin', v)
          set_key('bottommargin', v)
        elseif k == 'hmargin' then
          set_key('leftmargin', v)
          set_key('rightmargin', v)
        elseif k == 'vmargin' then
          set_key('topmargin', v)
          set_key('bottommargin', v)
        elseif k == 'left' or k == 'lmargin' or k == 'inner' then
          set_key('leftmargin', v)
        elseif k == 'right' or k == 'rmargin' or k == 'outer' then
          set_key('rightmargin', v)
        elseif k == 'top' or k == 'tmargin' then
          set_key('topmargin', v)
        elseif k == 'bottom' or k == 'bmargin' then
          set_key('bottommargin', v)
        elseif k == 'headheight' or k == 'headsep' or k == 'footskip' then
          set_key(k, v)
        end
      end
    end
  end
  local out = {}
  for _, k in ipairs(margin_keys) do
    if vals[k] then
      table.insert(out, '\\' .. k .. ' ' .. vals[k])
    end
  end
  return out
end

local function format_font_pair(name, non_tex)
  local f = (name and name ~= '') and name or 'default'
  if non_tex then
    return '"default" "' .. f .. '"'
  end
  return '"' .. f .. '" "default"'
end

local function get_opt_str(meta, vars, ...)
  for i = 1, select('#', ...) do
    local k = select(i, ...)
    if vars and vars[k] ~= nil then
      local v = raw_meta_str(vars[k])
      if v ~= '' then
        return v
      end
    end
    if meta and meta[k] ~= nil then
      local v = meta_str(meta[k])
      if v ~= '' then
        return v
      end
    end
  end
  return ''
end

local function get_opt_bool(meta, vars, ...)
  for i = 1, select('#', ...) do
    local k = select(i, ...)
    local raw = (vars and vars[k] ~= nil) and vars[k] or (meta and meta[k])
    if raw ~= nil then
      if type(raw) == 'boolean' then
        return raw
      end
      local s = meta_str(raw):lower()
      if s == 'true' or s == 'yes' or s == '1' then
        return true
      end
      if s == 'false' or s == 'no' or s == '0' then
        return false
      end
    end
  end
  return nil
end

-- ═══════════════════════════════════════════════════════════════════════
-- SCAFFOLDING WRITER (core LyX 643 + opt-in extension hooks)
-- ═══════════════════════════════════════════════════════════════════════

local S = pandoc.scaffolding.Writer
local state = {
  textclass = 'article',
  top_level_division = 'default',
  table_style = 'booktabs',
  center_tables = false,
  use_hyperref = false,
  cite_engine = 'basic',
  bibtex_doc = nil,
  protect_spaces = false,
  inline = {
    emph = false,
    bold = false,
    noun = false,
    underline = false,
    strikeout = false,
    code = false,
    size = nil,
  },
  extensions = nil,
}

local function ext_enabled(name)
  return state.extensions ~= nil and state.extensions:includes(name)
end

local function section_name(level)
  if state.top_level_division == 'part' then
    return PART_SECTION_MAP[level] or 'Subparagraph'
  elseif state.top_level_division == 'chapter' then
    return SECTION_MAP.book[level] or 'Subparagraph'
  elseif state.top_level_division == 'section' then
    return SECTION_MAP.article[level] or 'Subparagraph'
  end
  local map = SECTION_MAP[state.textclass] or SECTION_MAP.article
  return map[level] or 'Subparagraph'
end

local function with_inline_prop(key, new_val, on_cmd, off_cmd_for_prev, render_fn)
  local prev = state.inline[key]
  if prev == new_val then
    return render_fn()
  end
  state.inline[key] = new_val
  local body = render_fn()
  state.inline[key] = prev
  return cr .. T(on_cmd) .. cr .. body .. cr .. T(off_cmd_for_prev(prev)) .. cr
end

-- ── Inlines ────────────────────────────────────────────────────────────

local DISPLAY_MATH_ENVS = {
  align = true,
  ['align*'] = true,
  alignat = true,
  ['alignat*'] = true,
  flalign = true,
  ['flalign*'] = true,
  gather = true,
  ['gather*'] = true,
  multline = true,
  ['multline*'] = true,
  equation = true,
  ['equation*'] = true,
  eqnarray = true,
  ['eqnarray*'] = true,
}

local REF_COMMANDS = {
  'ref',
  'eqref',
  'pageref',
  'vref',
  'vpageref',
  'nameref',
  'formatted',
}

local function is_line_break_inline(il)
  if not il then
    return false
  end
  if il.t == 'LineBreak' then
    return true
  end
  if il.t == 'Span' and il.classes then
    if il.classes:includes('newline') then
      return true
    end
    if ext_enabled('multicol') and il.classes:includes('columnbreak') then
      return true
    end
  end
  return false
end

S.Inlines = function(ils, opts)
  if not ils or #ils == 0 then
    return T('')
  end
  local parts = {}
  local n = #ils
  for i = 1, n do
    local il = ils[i]
    if il.t == 'Space' or il.t == 'SoftBreak' then
      local next_il = ils[i + 1]
      if next_il and not is_line_break_inline(next_il) then
        table.insert(parts, S.Inline[il.t](il, opts))
      end
    elseif i == n and il.t == 'Str' then
      table.insert(parts, E(il.text:gsub('[ \t]+$', '')))
    else
      local fn = S.Inline[il.t]
      if fn then
        table.insert(parts, fn(il, opts))
      end
    end
  end
  return concat(parts)
end

S.Inline.Str = function(il)
  return E(il.text)
end

S.Inline.Space = function()
  if state.protect_spaces then
    return INS('space', '~', nil, nil)
  end
  return T(' ')
end

S.Inline.SoftBreak = function()
  if state.protect_spaces then
    return INS('space', '~', nil, nil)
  end
  return T(' ')
end

S.Inline.LineBreak = function()
  return INS('Newline', 'newline', nil, nil)
end

S.Inline.Emph = function(il, opts)
  local new_val = not state.inline.emph
  local on_cmd = new_val and '\\emph on' or '\\emph default'
  return with_inline_prop('emph', new_val, on_cmd, function(prev)
    return prev and '\\emph on' or '\\emph default'
  end, function()
    return S.Inlines(il.content, opts)
  end)
end

S.Inline.Strong = function(il, opts)
  return with_inline_prop('bold', true, '\\series bold', function(prev)
    return prev and '\\series bold' or '\\series default'
  end, function()
    return S.Inlines(il.content, opts)
  end)
end

S.Inline.SmallCaps = function(il, opts)
  return with_inline_prop('noun', true, '\\noun on', function(prev)
    return prev and '\\noun on' or '\\noun default'
  end, function()
    return S.Inlines(il.content, opts)
  end)
end

S.Inline.Underline = function(il, opts)
  return with_inline_prop('underline', true, '\\bar under', function(prev)
    return prev and '\\bar under' or '\\bar default'
  end, function()
    return S.Inlines(il.content, opts)
  end)
end

S.Inline.Strikeout = function(il, opts)
  return with_inline_prop('strikeout', true, '\\strikeout on', function(prev)
    return prev and '\\strikeout on' or '\\strikeout default'
  end, function()
    return S.Inlines(il.content, opts)
  end)
end

S.Inline.Superscript = function(il, opts)
  return INS('script', 'superscript', nil, LAY('Plain Layout', S.Inlines(il.content, opts)))
end

S.Inline.Subscript = function(il, opts)
  return INS('script', 'subscript', nil, LAY('Plain Layout', S.Inlines(il.content, opts)))
end

S.Inline.Code = function(il)
  return with_inline_prop('code', true, '\\family typewriter', function(prev)
    return prev and '\\family typewriter' or '\\family default'
  end, function()
    return E(il.text)
  end)
end

S.Inline.Math = function(il)
  if il.mathtype == 'DisplayMath' then
    local env = il.text:match('^%s*\\begin%{([^}]+)%}')
    if env and DISPLAY_MATH_ENVS[env] then
      return INS('Formula', '', nil, T(il.text))
    end
    return INS('Formula', '', nil, T('\\[' .. il.text .. '\\]'))
  end
  return INS('Formula', '', nil, T('$' .. il.text .. '$'))
end

local function trim_str(s)
  return (s or ''):match('^%s*(.-)%s*$')
end

local function clean_cite_suffix(ils)
  if not ils or #ils == 0 then
    return ''
  end
  local s = trim_str(pandoc.utils.stringify(ils))
  s = s:gsub('^[,;]%s*', '')
  return trim_str(s)
end

local function clean_cite_prefix(ils)
  if not ils or #ils == 0 then
    return ''
  end
  return trim_str(pandoc.utils.stringify(ils))
end

local function cite_latex_command(mode)
  if state.cite_engine == 'natbib' or state.cite_engine == 'biblatex' then
    if mode == 'AuthorInText' then
      return 'citet'
    end
    if mode == 'SuppressAuthor' then
      return 'citeyearpar'
    end
    return 'citep'
  end
  return 'cite'
end

S.Inline.Cite = function(il)
  local cits = il.citations or {}
  if #cits == 0 then
    return T('')
  end
  local keys = {}
  for _, c in ipairs(cits) do
    table.insert(keys, c.id)
  end
  local first = cits[1]
  local last = cits[#cits]
  local before = clean_cite_prefix(first.prefix)
  local after = clean_cite_suffix(last.suffix)
  local cmd_name = cite_latex_command(first.mode)
  local params = {
    { key = 'LatexCommand', val = cmd_name },
  }
  local lead = T('')
  if before ~= '' then
    if state.cite_engine == 'natbib' or state.cite_engine == 'biblatex' then
      table.insert(params, { key = 'before', val = before })
    else
      lead = E(before .. ' ')
    end
  end
  if after ~= '' then
    table.insert(params, { key = 'after', val = after })
  end
  table.insert(params, { key = 'key', val = table.concat(keys, ',') })
  table.insert(params, { key = 'literal', val = 'false' })
  return lead .. CMD('citation', params)
end

local function find_ref_command(classes)
  if not classes then
    return nil
  end
  for _, name in ipairs(REF_COMMANDS) do
    if classes:includes(name) then
      return name
    end
  end
  return nil
end

S.Inline.Link = function(il, opts)
  local text = pandoc.utils.stringify(il.content)
  if il.target:match('^#') then
    local ref_id = il.target:sub(2)
    local ref_cmd = find_ref_command(il.classes)
    if ref_cmd or text == '' or text == ref_id or text == il.target or not state.use_hyperref then
      local params = {
        { key = 'LatexCommand', val = ref_cmd or 'ref' },
        { key = 'reference', val = ref_id },
      }
      if il.classes then
        if il.classes:includes('plural') then
          table.insert(params, { key = 'plural', val = 'true' })
        end
        if il.classes:includes('caps') then
          table.insert(params, { key = 'caps', val = 'true' })
        end
        if il.classes:includes('noprefix') then
          table.insert(params, { key = 'noprefix', val = 'true' })
        end
        if il.classes:includes('nolink') then
          table.insert(params, { key = 'nolink', val = 'true' })
        end
      end
      return CMD('ref', params)
    end
    return ERT('\\hyperref[' .. ref_id .. ']{') .. S.Inlines(il.content, opts) .. ERT('}')
  end
  if il.target:match('^mailto:') then
    return CMD('href', {
      { key = 'LatexCommand', val = 'href' },
      { key = 'name', val = text },
      { key = 'target', val = il.target:sub(8) },
      { key = 'type', val = 'mailto:' },
      { key = 'literal', val = 'false' },
    })
  end
  return CMD('href', {
    { key = 'LatexCommand', val = 'href' },
    { key = 'name', val = text },
    { key = 'target', val = il.target },
    { key = 'literal', val = 'false' },
  })
end

S.Inline.Image = function(il)
  return GRAPHICS(il.src, il.attributes)
end

S.Inline.Note = function(il, opts)
  local pars = {}
  for _, b in ipairs(il.content) do
    if b.t == 'Para' or b.t == 'Plain' then
      table.insert(pars, LAY('Plain Layout', S.Inlines(b.content, opts)))
    else
      table.insert(pars, S.Blocks({ b }, opts))
    end
  end
  return INS('Foot', '', { { key = 'status', val = 'open' } }, concat(pars, cr))
end

S.Inline.Quoted = function(il, opts)
  local st = (il.quotetype == 'SingleQuote') and 's' or 'd'
  return INS('Quotes', 'xl' .. st, nil, nil) .. S.Inlines(il.content, opts) .. INS('Quotes', 'xr' .. st, nil, nil)
end

S.Inline.RawInline = function(il)
  if il.format == 'lyx' then
    return T(il.text)
  end
  if is_latex_format(il.format) then
    return ERT(il.text)
  end
  return T('')
end

S.Inline.Span = function(il, opts)
  if il.classes:includes('phantom') then
    return INS(
      'Phantom',
      'Phantom',
      { { key = 'status', val = 'open' } },
      LAY('Plain Layout', S.Inlines(il.content, opts))
    )
  elseif il.classes:includes('hrulefill') then
    return INS('space', '\\hrulefill{}', nil, nil)
  elseif il.classes:includes('hfill') then
    return INS('space', '\\hfill{}', nil, nil)
  elseif il.classes:includes('hspacefill') then
    return INS('space', '\\hspace*{\\fill}', nil, nil)
  elseif il.classes:includes('newline') then
    return INS('Newline', 'newline', nil, nil)
  elseif ext_enabled('multicol') and il.classes:includes('columnbreak') then
    return ERT('\\columnbreak{}')
  end
  local sz = find_size_class(il.classes)
  local content
  if sz then
    content = with_inline_prop('size', sz, '\\size ' .. sz, function(prev)
      return prev and ('\\size ' .. prev) or '\\size default'
    end, function()
      return S.Inlines(il.content, opts)
    end)
  else
    content = S.Inlines(il.content, opts)
  end
  if il.identifier and il.identifier ~= '' then
    return CMD('label', {
      { key = 'LatexCommand', val = 'label' },
      { key = 'name', val = il.identifier },
    }) .. content
  end
  return content
end

-- ── Tables ─────────────────────────────────────────────────────────────

local function xml_escape_attr(s)
  return tostring(s):gsub('&', '&amp;'):gsub('"', '&quot;'):gsub('<', '&lt;'):gsub('>', '&gt;')
end

local function extract_caption_inlines(caption_long)
  local inlines = {}
  if not caption_long then
    return inlines
  end
  for _, b in ipairs(caption_long) do
    if b.content and (b.t == 'Para' or b.t == 'Plain') then
      if #inlines > 0 then
        table.insert(inlines, pandoc.Space())
      end
      for _, il in ipairs(b.content) do
        table.insert(inlines, il)
      end
    end
  end
  return inlines
end

local function table_cell_attr(slot, col_idx, ncols, row_idx, total_rows, row_flags, style)
  local parts = {}
  if slot.kind == 'origin' and slot.col_span > 1 then
    table.insert(parts, 'multicolumn="1"')
  elseif slot.kind == 'col_covered' then
    table.insert(parts, 'multicolumn="2"')
  end
  if slot.kind == 'origin' and slot.row_span > 1 then
    table.insert(parts, 'multirow="3"')
  elseif slot.kind == 'row_covered' then
    table.insert(parts, 'multirow="4"')
  end
  table.insert(parts, 'alignment="' .. slot.align .. '"')
  table.insert(parts, 'valignment="top"')

  local is_first_row = (row_idx == 1)
  local is_last_row = (row_idx == total_rows)
  local span_end_row = (slot.kind == 'origin') and (row_idx + slot.row_span - 1) or row_idx
  local span_ends_at_last = (span_end_row == total_rows)
  local span_ends_at_header = row_flags.header_last[span_end_row] == true
  local is_foot_first = row_flags.foot_first[row_idx] == true

  if style == 'booktabs' then
    if (is_first_row or is_foot_first) and slot.kind ~= 'row_covered' then
      table.insert(parts, 'topline="true"')
    end
    if span_ends_at_header or span_ends_at_last or is_last_row then
      if slot.kind ~= 'origin' or slot.row_span == 1 or span_ends_at_header or span_ends_at_last then
        table.insert(parts, 'bottomline="true"')
      end
    end
  elseif style == 'grid' then
    if slot.kind ~= 'row_covered' then
      table.insert(parts, 'topline="true"')
    end
    if is_last_row or (slot.kind == 'origin' and span_ends_at_last) then
      table.insert(parts, 'bottomline="true"')
    end
    if slot.kind ~= 'col_covered' then
      table.insert(parts, 'leftline="true"')
    end
    local span_end_col = (slot.kind == 'origin') and (col_idx + slot.col_span - 1) or col_idx
    if col_idx == ncols or (slot.kind == 'origin' and span_end_col == ncols) then
      table.insert(parts, 'rightline="true"')
    end
  end
  table.insert(parts, 'usebox="none"')
  return table.concat(parts, ' ')
end

local function parse_colwidths(spec)
  if not spec or spec == '' then
    return nil
  end
  local out = {}
  for tok in tostring(spec):gmatch('[^,%s]+') do
    local num = tonumber(tok)
    if num then
      table.insert(out, { pct = num })
    elseif tok == '-' or tok == 'auto' then
      table.insert(out, {})
    else
      table.insert(out, { raw = tok })
    end
  end
  return out
end

local function render_cell(cell, opts)
  if not cell then
    return LAY('Plain Layout', T(''))
  end
  local parts = {}
  for _, blk in ipairs(cell.content) do
    if blk.t == 'Para' or blk.t == 'Plain' then
      table.insert(parts, LAY('Plain Layout', S.Inlines(blk.content, opts)))
    else
      table.insert(parts, S.Blocks({ blk }, opts))
    end
  end
  if #parts == 0 then
    return LAY('Plain Layout', T(''))
  end
  return concat(parts, cr)
end

local function render_table(tbl, opts, forced_style, col_widths_spec, is_long, long_align)
  local ncols = #tbl.colspecs
  local all_rows = {}
  local row_flags = { header_last = {}, foot_first = {} }

  if tbl.head and tbl.head.rows and #tbl.head.rows > 0 then
    for _, row in ipairs(tbl.head.rows) do
      table.insert(all_rows, { row = row, section = 'head' })
    end
    row_flags.header_last[#all_rows] = true
  end
  for _, body in ipairs(tbl.bodies or {}) do
    if body.head and #body.head > 0 then
      for _, row in ipairs(body.head) do
        table.insert(all_rows, { row = row, section = 'body_head' })
      end
      row_flags.header_last[#all_rows] = true
    end
    for _, row in ipairs(body.body or {}) do
      table.insert(all_rows, { row = row, section = 'body' })
    end
  end
  if tbl.foot and tbl.foot.rows and #tbl.foot.rows > 0 then
    if #all_rows > 0 then
      row_flags.foot_first[#all_rows + 1] = true
    end
    for _, row in ipairs(tbl.foot.rows) do
      table.insert(all_rows, { row = row, section = 'foot' })
    end
  end

  local total_rows = #all_rows
  if total_rows == 0 or ncols == 0 then
    return T('')
  end

  local style = forced_style
  if not style then
    if tbl.classes and tbl.classes:includes('borderless') then
      style = 'borderless'
    elseif tbl.classes and tbl.classes:includes('grid') then
      style = 'grid'
    elseif tbl.classes and tbl.classes:includes('booktabs') then
      style = 'booktabs'
    else
      style = state.table_style
    end
  end
  local booktabs = (style == 'booktabs')

  local explicit_widths = parse_colwidths(col_widths_spec)
  local col_specs = {}
  local pct_sum = 0
  local has_pct = false
  for idx, cs in ipairs(tbl.colspecs) do
    local align = ALIGN_MAP[cs[1]] or 'left'
    local pct, raw_w = nil, nil
    if explicit_widths and explicit_widths[idx] then
      pct = explicit_widths[idx].pct
      raw_w = explicit_widths[idx].raw
    elseif type(cs[2]) == 'number' and cs[2] > 0 then
      pct = cs[2] * 100
    end
    if pct then
      has_pct = true
      pct_sum = pct_sum + pct
    end
    table.insert(col_specs, { align = align, pct = pct, raw = raw_w })
  end

  if has_pct then
    local max_total = math.max(50, 100 - 4 * ncols)
    local scale = (pct_sum > max_total) and (max_total / pct_sum) or 1.0
    for _, spec in ipairs(col_specs) do
      if spec.pct then
        local adj = math.max(5, math.floor(spec.pct * scale + 0.5))
        spec.width = tostring(adj) .. 'col%'
      elseif spec.raw then
        spec.width = normalize_lyx_length(spec.raw)
      end
    end
  else
    for _, spec in ipairs(col_specs) do
      if spec.raw then
        spec.width = normalize_lyx_length(spec.raw)
      end
    end
  end

  local grid = {}
  for r = 1, total_rows do
    grid[r] = {}
  end
  for r, entry in ipairs(all_rows) do
    local c = 1
    for _, cell in ipairs(entry.row.cells) do
      while c <= ncols and grid[r][c] ~= nil do
        c = c + 1
      end
      if c > ncols then
        break
      end
      local cs = math.max(1, math.min(cell.col_span or 1, ncols - c + 1))
      local rs = math.max(1, math.min(cell.row_span or 1, total_rows - r + 1))
      local cell_align = (cell.alignment and cell.alignment ~= 'AlignDefault' and ALIGN_MAP[cell.alignment])
        or (col_specs[c] and col_specs[c].align)
        or 'left'
      grid[r][c] = { kind = 'origin', cell = cell, col_span = cs, row_span = rs, align = cell_align }
      for dc = 1, cs - 1 do
        grid[r][c + dc] = { kind = 'col_covered', align = cell_align, col_span = 1, row_span = rs }
      end
      for dr = 1, rs - 1 do
        for dc = 0, cs - 1 do
          grid[r + dr][c + dc] = { kind = 'row_covered', align = cell_align, col_span = 1, row_span = 1 }
        end
      end
      c = c + cs
    end
    for col_i = 1, ncols do
      if grid[r][col_i] == nil then
        local align = (col_specs[col_i] and col_specs[col_i].align) or 'left'
        grid[r][col_i] = { kind = 'empty', align = align, col_span = 1, row_span = 1 }
      end
    end
  end

  local feat_parts = {}
  if booktabs then
    table.insert(feat_parts, 'booktabs="true"')
  end
  if is_long then
    table.insert(feat_parts, 'islongtable="true"')
    table.insert(feat_parts, 'longtabularalignment="' .. (long_align or 'left') .. '"')
  else
    table.insert(feat_parts, 'tabularvalignment="middle"')
  end
  local lines = {
    T('\\begin_inset Tabular'),
    T('<lyxtabular version="3" rows="' .. total_rows .. '" columns="' .. ncols .. '">'),
    T('<features ' .. table.concat(feat_parts, ' ') .. '>'),
  }

  for _, spec in ipairs(col_specs) do
    local col_line = '<column alignment="' .. spec.align .. '" valignment="top"'
    if spec.width then
      col_line = col_line .. ' width="' .. xml_escape_attr(spec.width) .. '"'
    end
    table.insert(lines, T(col_line .. '>'))
  end

  for r = 1, total_rows do
    local row_tag = (is_long and all_rows[r].section == 'head') and '<row endhead="true">' or '<row>'
    table.insert(lines, T(row_tag))
    for c = 1, ncols do
      local slot = grid[r][c]
      local attr = table_cell_attr(slot, c, ncols, r, total_rows, row_flags, style)
      table.insert(lines, T('<cell ' .. attr .. '>'))
      table.insert(lines, T('\\begin_inset Text'))
      table.insert(lines, render_cell(slot.kind == 'origin' and slot.cell or nil, opts))
      table.insert(lines, T('\\end_inset'))
      table.insert(lines, T('</cell>'))
    end
    table.insert(lines, T('</row>'))
  end

  table.insert(lines, T('</lyxtabular>'))
  table.insert(lines, T('\\end_inset'))
  return concat(lines, cr)
end

-- ── Blocks ─────────────────────────────────────────────────────────────

local function clone_opts(t)
  local copy = {}
  if t then
    for k, v in pairs(t) do
      copy[k] = v
    end
  end
  return copy
end

local function table_default_align(blk, align)
  if align and align ~= '' then
    return align
  end
  if blk.classes then
    if blk.classes:includes('left') then
      return 'left'
    end
    if blk.classes:includes('right') then
      return 'right'
    end
    if blk.classes:includes('center') then
      return 'center'
    end
  end
  if state.center_tables then
    return 'center'
  end
  return nil
end

local function wrap_arraystretch(tbl_doc, stretch)
  if stretch and stretch ~= '' then
    return ERT('{\\renewcommand{\\arraystretch}{' .. stretch .. '}') .. tbl_doc .. ERT('}')
  end
  return tbl_doc
end

local ENV_GROUP = {
  BulletList = 'Itemize',
  OrderedList = 'Enumerate',
  DefinitionList = 'Description',
  BlockQuote = 'Quote',
  CodeBlock = 'LyX-Code',
  LineBlock = 'Verse',
}

local function is_transparent_div(blk)
  if blk.t ~= 'Div' then
    return false
  end
  local cls = blk.classes
  if not cls then
    return true
  end
  if cls:includes('pagebreak') or cls:includes('newpage') or cls:includes('vspace') then
    return false
  end
  if ext_enabled('tcolorbox') and (cls:includes('colorbox') or cls:includes('tcolorbox')) then
    return false
  end
  if ext_enabled('multicol') and cls:includes('multicol') then
    return false
  end
  if blk.identifier == 'refs' and state.bibtex_doc then
    return false
  end
  return true
end

local function boundary_env_group(blk, at_end)
  if not blk then
    return nil
  end
  if ENV_GROUP[blk.t] then
    return ENV_GROUP[blk.t]
  end
  if is_transparent_div(blk) and blk.content and #blk.content > 0 then
    local child = at_end and blk.content[#blk.content] or blk.content[1]
    return boundary_env_group(child, at_end)
  end
  return nil
end

local function maybe_insert_separator(parts, prev_blk, cur_blk)
  if not prev_blk or not cur_blk then
    return
  end
  local g1 = boundary_env_group(prev_blk, true)
  local g2 = boundary_env_group(cur_blk, false)
  if g1 and g1 == g2 then
    table.insert(parts, SEPARATOR_BLOCK())
  end
end

local function enumitem_label_cmd(style, delim, depth)
  local fmt = nil
  if style == 'UpperAlpha' then
    fmt = '\\Alph*'
  elseif style == 'LowerAlpha' then
    if depth == 1 or (delim and delim ~= 'Period' and delim ~= 'DefaultDelim') then
      fmt = '\\alph*'
    end
  elseif style == 'UpperRoman' then
    fmt = '\\Roman*'
  elseif style == 'LowerRoman' then
    fmt = '\\roman*'
  elseif style == 'Decimal' and delim and delim ~= 'Period' and delim ~= 'DefaultDelim' then
    fmt = '\\arabic*'
  end
  if not fmt then
    return nil
  end
  if delim == 'TwoParens' then
    return 'label=(' .. fmt .. ')'
  elseif delim == 'OneParen' then
    return 'label=' .. fmt .. ')'
  end
  return 'label=' .. fmt .. '.'
end

local function render_list(blk, layout_name, depth, opts, list_opts)
  depth = depth or 1
  local items = {}
  local use_enumitem = ext_enabled('enumitem')
  local list_attrs = (blk.t == 'OrderedList') and blk.listAttributes or nil
  local list_style = list_attrs and list_attrs.style or nil
  local list_delim = list_attrs and list_attrs.delimiter or nil
  local list_start = list_attrs and list_attrs.start or 1
  local lo = state.inline.size and { size = state.inline.size } or nil
  for idx, item in ipairs(blk.content) do
    local head_inlines = nil
    local deeper = {}
    local prev_deeper_blk = nil
    for _, b in ipairs(item) do
      if not head_inlines and (b.t == 'Para' or b.t == 'Plain') then
        head_inlines = S.Inlines(b.content, opts)
      else
        maybe_insert_separator(deeper, prev_deeper_blk, b)
        if b.t == 'BulletList' then
          table.insert(deeper, render_list(b, 'Itemize', depth + 1, opts, nil))
        elseif b.t == 'OrderedList' then
          table.insert(deeper, render_list(b, 'Enumerate', depth + 1, opts, nil))
        elseif b.t == 'Para' or b.t == 'Plain' then
          table.insert(deeper, LAY_OPTS('Standard', S.Inlines(b.content, opts), lo))
        else
          table.insert(deeper, S.Blocks({ b }, opts))
        end
        prev_deeper_blk = b
      end
    end
    local arg = T('')
    local has_arg = false
    if idx == 1 and use_enumitem then
      local arg_parts = {}
      if blk.t == 'OrderedList' then
        local lbl = enumitem_label_cmd(list_style, list_delim, depth)
        if lbl then
          table.insert(arg_parts, lbl)
        end
        if list_start and list_start ~= 1 then
          table.insert(arg_parts, 'start=' .. tostring(list_start))
        end
      end
      if list_opts and list_opts ~= '' then
        table.insert(arg_parts, list_opts)
      end
      if #arg_parts > 0 then
        has_arg = true
        arg = INS(
          'Argument',
          '1',
          { { key = 'status', val = 'open' } },
          LAY('Plain Layout', ERT(table.concat(arg_parts, ',')))
        ) .. cr
      end
    end
    local entry
    if has_arg and lo then
      entry = LAY(layout_name, arg .. T('\\size ' .. lo.size) .. cr .. (head_inlines or T('')))
    else
      entry = LAY_OPTS(layout_name, arg .. (head_inlines or T('')), lo)
    end
    if #deeper > 0 then
      entry = entry .. cr .. T('\\begin_deeper') .. cr .. concat(deeper, cr) .. cr .. T('\\end_deeper')
    end
    table.insert(items, entry)
  end
  return concat(items, cr)
end

local function merge_div_opts(blk, base_opts)
  local o = clone_opts(base_opts)
  local cls = blk.classes
  if cls then
    if cls:includes('center') then
      o.align = 'center'
    elseif cls:includes('left') then
      o.align = 'left'
    elseif cls:includes('right') then
      o.align = 'right'
    end
    if cls:includes('noindent') then
      o.noindent = true
    end
    if cls:includes('doublespace') then
      o.spacing = 'double'
    elseif cls:includes('onehalf') then
      o.spacing = 'onehalf'
    elseif cls:includes('singlespace') then
      o.spacing = 'single'
    end
    local sz = find_size_class(cls)
    if sz then
      o.size = sz
    end
    if ext_enabled('enumitem') and cls:includes('compact') then
      o.list_opts = (blk.attributes and blk.attributes['list-opts']) or 'noitemsep,nosep'
    end
    if cls:includes('borderless') then
      o.table_style = 'borderless'
    elseif cls:includes('grid') then
      o.table_style = 'grid'
    elseif cls:includes('booktabs') then
      o.table_style = 'booktabs'
    end
    if cls:includes('longtable') then
      o.longtable = true
    end
  end
  if blk.attributes then
    if ext_enabled('enumitem') and blk.attributes['list-opts'] and blk.attributes['list-opts'] ~= '' then
      o.list_opts = blk.attributes['list-opts']
    end
    if blk.attributes.colwidths and blk.attributes.colwidths ~= '' then
      o.colwidths = blk.attributes.colwidths
    end
    if blk.attributes.arraystretch and blk.attributes.arraystretch ~= '' then
      o.arraystretch = blk.attributes.arraystretch
    end
  end
  return o
end

local TCOLORBOX_TITLE_ESCAPES = {
  ['\\'] = '\\textbackslash{}',
  ['{'] = '\\{',
  ['}'] = '\\}',
  ['['] = '\\lbrack{}',
  [']'] = '\\rbrack{}',
}

local function escape_tcolorbox_title(s)
  return s:gsub('[\\{}%[%]]', TCOLORBOX_TITLE_ESCAPES)
end

local function render_table_block(blk, div_opts, opts)
  local t_opts = clone_opts(div_opts)
  local inside_inset = t_opts.inside_inset
  t_opts.align = table_default_align(blk, t_opts.align)
  if not t_opts.align or t_opts.align == '' then
    t_opts.noindent = true
  end
  local cw = (blk.attributes and blk.attributes.colwidths) or t_opts.colwidths
  local stretch = (blk.attributes and blk.attributes.arraystretch) or t_opts.arraystretch
  local is_long = not inside_inset
    and (t_opts.longtable == true or (blk.classes and blk.classes:includes('longtable')) or state.longtables == true)
  local tbl_doc = render_table(blk, opts, t_opts.table_style, cw, is_long, t_opts.align)
  if render_doc(tbl_doc) == '' then
    return T('')
  end
  local rendered = wrap_arraystretch(tbl_doc, stretch)
  local cap_inlines = extract_caption_inlines(blk.caption and blk.caption.long)
  local label = (blk.identifier and blk.identifier ~= '') and blk.identifier or nil
  if #cap_inlines > 0 and not inside_inset and not is_long then
    local cap = S.Inlines(cap_inlines, opts)
    return LAY_OPTS('Standard', FLOAT('table', rendered, cap, label, true), t_opts)
  end
  if label then
    rendered = CMD('label', {
      { key = 'LatexCommand', val = 'label' },
      { key = 'name', val = label },
    }) .. rendered
  end
  if is_long then
    t_opts.align = nil
  end
  return LAY_OPTS(inside_inset and 'Plain Layout' or 'Standard', rendered, t_opts)
end

local render_div

local function render_div_content(blks, div_opts, opts, leading_inset)
  div_opts = div_opts or {}
  local inside_inset = div_opts.inside_inset
  local parts = {}
  local sep = inside_inset and cr or blankline
  local consumed_leading = false
  local prev_size = state.inline.size
  if div_opts.size and div_opts.size ~= '' then
    state.inline.size = div_opts.size
  end
  if blks and #blks > 0 then
    local prev_blk = nil
    for idx, b in ipairs(blks) do
      maybe_insert_separator(parts, prev_blk, b)
      local prefix = T('')
      if idx == 1 and leading_inset ~= nil and (b.t == 'Para' or b.t == 'Plain') then
        prefix = leading_inset
        consumed_leading = true
      end
      if b.t == 'Para' then
        table.insert(
          parts,
          LAY_OPTS(inside_inset and 'Plain Layout' or 'Standard', prefix .. S.Inlines(b.content, opts), div_opts)
        )
      elseif b.t == 'Plain' then
        table.insert(parts, LAY_OPTS('Plain Layout', prefix .. S.Inlines(b.content, opts), div_opts))
      elseif b.t == 'Table' then
        local rendered_tbl = render_table_block(b, div_opts, opts)
        if render_doc(rendered_tbl) ~= '' then
          table.insert(parts, rendered_tbl)
        end
      elseif b.t == 'BulletList' then
        table.insert(parts, render_list(b, 'Itemize', 1, opts, div_opts.list_opts))
      elseif b.t == 'OrderedList' then
        table.insert(parts, render_list(b, 'Enumerate', 1, opts, div_opts.list_opts))
      elseif b.t == 'Div' then
        table.insert(parts, render_div(b, div_opts, opts))
      elseif b.t == 'RawBlock' and is_latex_format(b.format) then
        table.insert(parts, LAY(inside_inset and 'Plain Layout' or 'Standard', ERT(b.text)))
      else
        table.insert(parts, S.Blocks({ b }, opts))
      end
      prev_blk = b
    end
  end
  state.inline.size = prev_size
  if leading_inset ~= nil and not consumed_leading then
    table.insert(parts, 1, LAY('Plain Layout', leading_inset))
  end
  if #parts == 0 then
    return inside_inset and LAY('Plain Layout', T('')) or T('')
  end
  return concat(parts, sep)
end

local function render_inset_blocks(blks, div_opts, opts, leading_inset)
  local o = clone_opts(div_opts)
  o.inside_inset = true
  return render_div_content(blks, o, opts, leading_inset)
end

render_div = function(blk, base_opts, opts)
  local div_opts = merge_div_opts(blk, base_opts)
  local inside_inset = div_opts.inside_inset
  local wrap_layout = inside_inset and 'Plain Layout' or 'Standard'

  if blk.identifier == 'refs' and state.bibtex_doc then
    return state.bibtex_doc
  end

  local label_inset = nil
  if blk.identifier and blk.identifier ~= '' then
    label_inset = CMD('label', {
      { key = 'LatexCommand', val = 'label' },
      { key = 'name', val = blk.identifier },
    })
  end

  if blk.classes:includes('pagebreak') or blk.classes:includes('newpage') then
    return LAY(wrap_layout, (label_inset or T('')) .. INS('Newpage', 'pagebreak', nil, nil))
  end
  if blk.classes:includes('vspace') then
    local sz = blk.attributes.size or 'smallskip'
    return LAY(wrap_layout, (label_inset or T('')) .. INS('VSpace', sz, nil, nil))
  end
  if ext_enabled('tcolorbox') and (blk.classes:includes('colorbox') or blk.classes:includes('tcolorbox')) then
    local opt_items = {}
    local box_title = blk.attributes.title
    if box_title and box_title ~= '' then
      table.insert(opt_items, 'title={' .. escape_tcolorbox_title(box_title) .. '}')
    end
    local box_options = blk.attributes.options or blk.attributes.opts
    if box_options and box_options ~= '' then
      table.insert(opt_items, box_options)
    end
    local leading = nil
    if #opt_items > 0 then
      leading = INS(
        'Argument',
        '1',
        { { key = 'status', val = 'open' } },
        LAY('Plain Layout', E(table.concat(opt_items, ', '))),
        true
      )
    end
    local body = render_inset_blocks(blk.content, div_opts, opts, leading)
    local inner = (label_inset or T('')) .. INS('Flex', 'Color Box', { { key = 'status', val = 'open' } }, body)
    return LAY_OPTS(wrap_layout, inner, div_opts)
  end
  if ext_enabled('multicol') and blk.classes:includes('multicol') then
    local lead_parts = {}
    local cols = blk.attributes.cols
    if cols and cols ~= '' then
      table.insert(
        lead_parts,
        INS('Argument', '1', { { key = 'status', val = 'open' } }, LAY('Plain Layout', T(cols)), true)
      )
    end
    local is_ragged = blk.classes:includes('ragged') or blk.attributes.ragged == 'true'
    if is_ragged then
      table.insert(lead_parts, ERT('\\raggedcolumns{}'))
    end
    local leading = (#lead_parts > 0) and concat(lead_parts) or nil
    local body = render_inset_blocks(blk.content, div_opts, opts, leading)
    local inner = (label_inset or T('')) .. INS('Flex', 'Multiple Columns', { { key = 'status', val = 'open' } }, body)
    return LAY_OPTS(wrap_layout, inner, div_opts)
  end
  if
    inside_inset
    or label_inset
    or div_opts.align
    or div_opts.noindent
    or div_opts.spacing
    or div_opts.size
    or div_opts.list_opts
    or div_opts.table_style
    or div_opts.longtable
    or div_opts.colwidths
    or div_opts.arraystretch
  then
    return render_div_content(blk.content, div_opts, opts, label_inset)
  end
  return S.Blocks(blk.content, opts)
end

S.Blocks = function(blks, opts)
  if not blks or #blks == 0 then
    return T('')
  end
  local parts = {}
  local prev_blk = nil
  for _, b in ipairs(blks) do
    local fn = S.Block[b.t]
    if fn then
      local rendered = fn(b, opts)
      if render_doc(rendered) ~= '' then
        maybe_insert_separator(parts, prev_blk, b)
        table.insert(parts, rendered)
        prev_blk = b
      end
    end
  end
  return concat(parts, blankline)
end

S.Block.Para = function(blk, opts)
  return LAY('Standard', S.Inlines(blk.content, opts))
end

S.Block.Plain = function(blk, opts)
  return LAY('Plain Layout', S.Inlines(blk.content, opts))
end

S.Block.Header = function(blk, opts)
  local name = section_name(blk.level)
  if blk.classes:includes('unnumbered') then
    name = name .. '*'
  end
  local label = T('')
  if blk.identifier and blk.identifier ~= '' then
    label = CMD('label', {
      { key = 'LatexCommand', val = 'label' },
      { key = 'name', val = blk.identifier },
    }) .. cr
  end
  return LAY(name, label .. S.Inlines(blk.content, opts))
end

S.Block.BulletList = function(blk, opts)
  return render_list(blk, 'Itemize', 1, opts, nil)
end

S.Block.OrderedList = function(blk, opts)
  return render_list(blk, 'Enumerate', 1, opts, nil)
end

S.Block.DefinitionList = function(blk, opts)
  local parts = {}
  local lo = state.inline.size and { size = state.inline.size } or nil
  for _, pair in ipairs(blk.content) do
    local prev_protect = state.protect_spaces
    state.protect_spaces = true
    local term = S.Inlines(pair[1], opts)
    state.protect_spaces = prev_protect
    for _, def in ipairs(pair[2]) do
      local head_inlines = nil
      local deeper = {}
      local prev_deeper_blk = nil
      for _, b in ipairs(def) do
        if not head_inlines and (b.t == 'Para' or b.t == 'Plain') then
          head_inlines = S.Inlines(b.content, opts)
        else
          maybe_insert_separator(deeper, prev_deeper_blk, b)
          if b.t == 'Para' or b.t == 'Plain' then
            table.insert(deeper, LAY_OPTS('Standard', S.Inlines(b.content, opts), lo))
          else
            table.insert(deeper, S.Blocks({ b }, opts))
          end
          prev_deeper_blk = b
        end
      end
      local entry = LAY_OPTS('Description', term .. T(' ') .. (head_inlines or T('')), lo)
      if #deeper > 0 then
        entry = entry .. cr .. T('\\begin_deeper') .. cr .. concat(deeper, cr) .. cr .. T('\\end_deeper')
      end
      table.insert(parts, entry)
    end
  end
  return concat(parts, cr)
end

S.Block.CodeBlock = function(blk)
  local sz = find_size_class(blk.classes) or state.inline.size
  local lo = sz and { size = sz } or nil
  local parts = {}
  for line in (blk.text .. '\n'):gmatch('([^\n]*)\n') do
    table.insert(parts, LAY_OPTS('LyX-Code', E(line), lo))
  end
  return concat(parts, cr)
end

S.Block.BlockQuote = function(blk, opts)
  local parts = {}
  local lo = state.inline.size and { size = state.inline.size } or nil
  local i = 1
  local n = #blk.content
  while i <= n do
    local b = blk.content[i]
    if b.t == 'Para' or b.t == 'Plain' then
      table.insert(parts, LAY_OPTS('Quote', S.Inlines(b.content, opts), lo))
      i = i + 1
    else
      local deeper = {}
      local prev_deeper = nil
      while i <= n and blk.content[i].t ~= 'Para' and blk.content[i].t ~= 'Plain' do
        local nb = blk.content[i]
        maybe_insert_separator(deeper, prev_deeper, nb)
        table.insert(deeper, S.Blocks({ nb }, opts))
        prev_deeper = nb
        i = i + 1
      end
      if #parts == 0 then
        table.insert(parts, LAY('Quote', T('')))
      end
      parts[#parts] = parts[#parts] .. cr .. T('\\begin_deeper') .. cr .. concat(deeper, cr) .. cr .. T('\\end_deeper')
    end
  end
  return concat(parts, cr)
end

S.Block.Div = function(blk, opts)
  return render_div(blk, nil, opts)
end

S.Block.Figure = function(blk, opts)
  local body_parts = {}
  for _, b in ipairs(blk.content) do
    if b.t == 'Para' or b.t == 'Plain' then
      table.insert(body_parts, S.Inlines(b.content, opts))
    else
      table.insert(body_parts, S.Blocks({ b }, opts))
    end
  end
  local cap_inlines = extract_caption_inlines(blk.caption and blk.caption.long)
  local cap = (#cap_inlines > 0) and S.Inlines(cap_inlines, opts) or nil
  local label = (blk.identifier and blk.identifier ~= '') and blk.identifier or nil
  return LAY('Standard', FLOAT('figure', concat(body_parts, cr), cap, label, false))
end

S.Block.Table = function(blk, opts)
  return render_table_block(blk, nil, opts)
end

S.Block.HorizontalRule = function()
  return LAY(
    'Standard',
    CMD('line', {
      { key = 'LatexCommand', val = 'rule' },
      { key = 'offset', val = '0.5ex' },
      { key = 'width', val = '100col%' },
      { key = 'height', val = '1pt' },
    })
  )
end

S.Block.LineBlock = function(blk, opts)
  local rendered_lines = {}
  for _, line in ipairs(blk.content) do
    local leading = 0
    local content = {}
    for i, il in ipairs(line) do
      if i == 1 and il.t == 'Str' then
        local sp = il.text:match('^[ \t\194\160]+')
        if sp then
          local nbsps = select(2, sp:gsub('\194\160', ''))
          leading = sp:len() - nbsps
          il = pandoc.Str(il.text:sub(sp:len() + 1))
        end
      end
      table.insert(content, il)
    end
    local rendered = S.Inlines(content, opts)
    if leading > 0 then
      local em = string.format('%.2f', leading * 0.5):gsub('%.?0+$', '') .. 'em'
      rendered = INS('space', '\\hspace*{}', { { key = '\\length', val = em } }, nil) .. rendered
    end
    table.insert(rendered_lines, rendered)
  end
  local lo = state.inline.size and { size = state.inline.size } or nil
  return LAY_OPTS('Verse', concat(rendered_lines, INS('Newline', 'newline', nil, nil)), lo)
end

S.Block.RawBlock = function(blk)
  if blk.format == 'lyx' then
    return T(blk.text)
  end
  if is_latex_format(blk.format) then
    return LAY('Standard', ERT(blk.text))
  end
  return T('')
end

-- ═══════════════════════════════════════════════════════════════════════
-- ENTRY POINT
-- ═══════════════════════════════════════════════════════════════════════

local function has_refs_div(blks)
  for _, b in ipairs(blks or {}) do
    if b.t == 'Div' then
      if b.identifier == 'refs' then
        return true
      end
      if has_refs_div(b.content) then
        return true
      end
    end
  end
  return false
end

local function render_abstract_meta(meta_abs, var_abs, opts)
  if meta_abs ~= nil then
    local pt = pandoc.utils.type(meta_abs)
    if type(meta_abs) == 'string' or meta_abs.t == 'MetaString' then
      return LAY('Abstract', E(raw_meta_str(meta_abs)))
    elseif meta_abs.t == 'MetaInlines' or pt == 'Inlines' then
      return LAY('Abstract', S.Inlines(meta_abs.c or meta_abs, opts))
    elseif meta_abs.t == 'MetaBlocks' or pt == 'Blocks' or pt == 'List' then
      local parts = {}
      local items = meta_abs.c or meta_abs
      for _, b in ipairs(items) do
        if b.t == 'Para' or b.t == 'Plain' then
          table.insert(parts, LAY('Abstract', S.Inlines(b.content, opts)))
        else
          table.insert(parts, S.Blocks({ b }, opts))
        end
      end
      if #parts > 0 then
        return concat(parts, blankline)
      end
    else
      local s = meta_str(meta_abs)
      if s ~= '' then
        return LAY('Abstract', E(s))
      end
    end
  elseif var_abs ~= nil then
    local s = raw_meta_str(var_abs)
    if s ~= '' then
      return LAY('Abstract', E(s))
    end
  end
  return nil
end

local function prepare_template_vars(doc, opts)
  local meta = doc.meta or {}
  local vars = opts.variables

  state.inline = {
    emph = false,
    bold = false,
    noun = false,
    underline = false,
    strikeout = false,
    code = false,
    size = nil,
  }
  state.protect_spaces = false
  state.bibtex_doc = nil

  local tc = get_opt_str(meta, vars, 'lyx-textclass', 'documentclass', 'textclass')
  state.textclass = (tc ~= '') and tc or 'article'
  state.top_level_division = opts.top_level_division or 'default'
  state.extensions = opts.extensions

  local ts = get_opt_str(meta, vars, 'table-style')
  if ts == 'grid' or ts == 'booktabs' or ts == 'borderless' then
    state.table_style = ts
  else
    state.table_style = 'booktabs'
  end
  state.center_tables = get_opt_bool(meta, vars, 'center-tables') == true
  state.longtables = get_opt_bool(meta, vars, 'longtables') == true

  local colorlinks_on = get_opt_bool(meta, vars, 'colorlinks') == true
  local hyperref = (get_opt_bool(meta, vars, 'hyperref') == true) or colorlinks_on
  state.use_hyperref = hyperref

  local cite_engine = get_opt_str(meta, vars, 'cite-engine')
  if cite_engine == '' and opts.cite_method then
    if opts.cite_method == 'natbib' or opts.cite_method == 'biblatex' then
      cite_engine = opts.cite_method
    end
  end
  if cite_engine ~= 'natbib' and cite_engine ~= 'biblatex' then
    cite_engine = 'basic'
  end
  state.cite_engine = cite_engine

  local bib_files = {}
  local raw_bib = (vars and vars.bibliography ~= nil) and vars.bibliography or meta.bibliography
  if raw_bib ~= nil then
    for _, f in ipairs(meta_lines(raw_bib)) do
      local base = f:gsub('%.bib$', '')
      if base ~= '' then
        table.insert(bib_files, base)
      end
    end
  end
  local bib_style = get_opt_str(meta, vars, 'biblio-style')
  if #bib_files > 0 then
    local bib_params = {
      { key = 'LatexCommand', val = 'bibtex' },
      { key = 'btprint', val = 'btPrintCited' },
      { key = 'bibfiles', val = table.concat(bib_files, ',') },
    }
    if cite_engine ~= 'biblatex' then
      table.insert(bib_params, {
        key = 'options',
        val = (bib_style ~= '') and bib_style or (cite_engine == 'natbib' and 'plainnat' or 'plain'),
      })
    end
    state.bibtex_doc = LAY('Standard', CMD('bibtex', bib_params))
  end

  if not opts.template then
    return
  end

  local lang_raw = get_opt_str(meta, vars, 'lyx-language', 'lang')
  local lyx_lang = resolve_lang(lang_raw)

  local non_tex = get_opt_bool(meta, vars, 'use-non-tex-fonts') == true
  local font_roman = get_opt_str(meta, vars, 'mainfont')
  local font_sans = get_opt_str(meta, vars, 'sansfont')
  local font_tt = get_opt_str(meta, vars, 'monofont')

  local fontsize = resolve_fontsize(get_opt_str(meta, vars, 'fontsize'))
  local spacing = resolve_spacing(get_opt_str(meta, vars, 'linestretch'))
  local papersize = resolve_papersize(get_opt_str(meta, vars, 'papersize'))

  local margins = {}
  if vars.geometry ~= nil then
    margins = parse_geometry(vars.geometry)
  elseif meta.geometry ~= nil then
    margins = parse_geometry(meta.geometry)
  end

  local preamble = {}
  if meta['header-includes'] ~= nil then
    for _, ln in ipairs(meta_lines(meta['header-includes'])) do
      table.insert(preamble, ln)
    end
  end
  if vars['header-includes'] ~= nil then
    for _, ln in ipairs(meta_lines(vars['header-includes'])) do
      table.insert(preamble, ln)
    end
  end

  local mods = {}
  local seen = {}
  local function add_mod(m)
    if m and m ~= '' and not seen[m] then
      seen[m] = true
      table.insert(mods, m)
    end
  end
  for _, ext in ipairs(MODULE_EXTENSIONS) do
    if ext_enabled(ext) then
      add_mod(ext)
    end
  end
  if meta['lyx-modules'] ~= nil then
    for _, m in ipairs(meta_lines(meta['lyx-modules'])) do
      add_mod(m)
    end
  end
  if vars['lyx-modules'] ~= nil then
    for _, m in ipairs(meta_lines(vars['lyx-modules'])) do
      add_mod(m)
    end
  end

  local indent = get_opt_bool(meta, vars, 'indent')
  local para_sep = (indent == false) and 'skip' or 'indent'
  local secnumdepth = get_opt_str(meta, vars, 'secnumdepth')
  local tocdepth = get_opt_str(meta, vars, 'toc-depth')
  if tocdepth == '' and opts.toc_depth then
    tocdepth = tostring(opts.toc_depth)
  end
  local quotes_style = get_opt_str(meta, vars, 'lyx-quotes-style')
  if quotes_style == '' then
    quotes_style = QUOTES_STYLE_MAP[lyx_lang] or 'english'
  end

  local lyx_ver = get_opt_str(meta, vars, 'lyx-version')
  local lang_pkg = get_opt_str(meta, vars, 'lyx-language-package')
  vars['lyx-version'] = (lyx_ver ~= '') and lyx_ver or '2.5'
  vars['lyx-textclass'] = state.textclass
  vars['lyx-language'] = lyx_lang
  vars['lyx-language-package'] = (lang_pkg ~= '') and lang_pkg or 'default'
  vars['lyx-non-tex-fonts'] = non_tex and 'true' or 'false'
  vars['lyx-font-roman'] = format_font_pair(font_roman, non_tex)
  vars['lyx-font-sans'] = format_font_pair(font_sans, non_tex)
  vars['lyx-font-typewriter'] = format_font_pair(font_tt, non_tex)
  vars['lyx-paperfontsize'] = fontsize
  if spacing then
    vars['lyx-spacing'] = spacing
  end
  vars['lyx-papersize'] = papersize
  vars['lyx-use-geometry'] = (#margins > 0) and 'true' or 'false'
  if #margins > 0 then
    vars['lyx-margins'] = margins
  end
  if #preamble > 0 then
    vars['lyx-preamble'] = preamble
  end
  if #mods > 0 then
    vars['lyx-modules'] = mods
  end
  vars['lyx-use-hyperref'] = hyperref and 'true' or 'false'
  if hyperref then
    vars['lyx-hyperref-opts'] = {
      '\\pdf_bookmarks true',
      '\\pdf_bookmarksnumbered false',
      '\\pdf_bookmarksopen false',
      '\\pdf_bookmarksopenlevel 1',
      '\\pdf_breaklinks false',
      '\\pdf_pdfborder false',
      '\\pdf_colorlinks ' .. (colorlinks_on and 'true' or 'false'),
      '\\pdf_backref false',
      '\\pdf_pdfusetitle true',
    }
  end
  vars['lyx-cite-engine'] = cite_engine
  local cite_engine_type = get_opt_str(meta, vars, 'cite-engine-type')
  if cite_engine_type == '' then
    cite_engine_type = (cite_engine == 'basic') and 'default' or 'authoryear'
  end
  vars['lyx-cite-engine-type'] = cite_engine_type
  if cite_engine == 'natbib' then
    vars['lyx-biblio-style'] = (bib_style ~= '') and bib_style or 'plainnat'
  elseif cite_engine == 'biblatex' then
    local bl_style = (bib_style ~= '') and bib_style or 'authoryear'
    vars['lyx-biblatex-bibstyle'] = bl_style
    vars['lyx-biblatex-citestyle'] = bl_style
  end
  vars['lyx-secnumdepth'] = (secnumdepth ~= '') and secnumdepth or '3'
  vars['lyx-tocdepth'] = (tocdepth ~= '') and tocdepth or '3'
  vars['lyx-paragraph-separation'] = para_sep
  vars['lyx-quotes-style'] = quotes_style
  if opts.table_of_contents or get_opt_bool(meta, vars, 'toc') == true then
    vars['toc'] = true
  end

  local abs_doc = render_abstract_meta(meta.abstract, vars.abstract, opts)
  if abs_doc then
    vars['lyx-abstract'] = render_doc(abs_doc)
  end
  if state.bibtex_doc and not has_refs_div(doc.blocks) then
    vars['lyx-bibtex'] = render_doc(state.bibtex_doc)
  end
end

function Writer(doc, opts)
  prepare_template_vars(doc, opts)
  return S(doc, opts)
end
