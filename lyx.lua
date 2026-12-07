-- lyx.lua -- Idiomatic Pandoc custom Lua writer for LyX 2.5 (format 643)
--
-- Usage:
--   pandoc -s -t lyx.lua input.md -o output.lyx
--   pandoc -s -t lyx.lua+multicol+tcolorbox+enumitem input.md -o output.lyx
--   pandoc -t lyx.lua input.md                         # body fragment only
--
-- Requires Pandoc 2.17.2+ (tested with Pandoc 3.11 and LyX 2.5, format 643).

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
  multicol  = false, -- LyX 'multicol' module: Div .multicol (cols, .ragged) & Span .columnbreak
  tcolorbox = false, -- LyX 'tcolorbox' module: Div .colorbox / .tcolorbox
  enumitem  = false, -- LyX 'enumitem' module: OrderedList UpperAlpha/LowerAlpha, Div .compact, list-opts
}

local MODULE_EXTENSIONS = {'multicol', 'tcolorbox', 'enumitem'}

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
\language_package default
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
\cite_engine basic
\cite_engine_type default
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
\dynamic_quotes 0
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
$if(abstract)$
\begin_layout Abstract
$abstract$
\end_layout
$endif$
$if(toc)$
\begin_layout Standard
\begin_inset CommandInset toc
LatexCommand tableofcontents

\end_inset
\end_layout
$endif$
$body$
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

local function T(s) return literal(s) end
local function E(s) return literal(lyx_escape(s)) end
local function render_doc(d) return tostring(d:render(200)) end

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

local function ERT(latex_str)
  return INS('ERT', '', {{key = 'status', val = 'open'}}, LAY('Plain Layout', E(latex_str)))
end

local function INLINE_SWITCH(on_cmd, off_cmd, content)
  return cr .. T(on_cmd) .. cr .. content .. cr .. T(off_cmd) .. cr
end

local function GRAPHICS(path, attrs)
  attrs = attrs or {}
  local out = cr .. T('\\begin_inset Graphics') .. cr .. T('\tfilename ' .. path) .. cr
  if attrs.lyxscale and attrs.lyxscale ~= '' then
    out = out .. T('\tlyxscale ' .. attrs.lyxscale) .. cr
  end
  if attrs.width and attrs.width ~= '' then
    out = out .. T('\twidth ' .. attrs.width) .. cr
  end
  if attrs.height and attrs.height ~= '' then
    out = out .. T('\theight ' .. attrs.height) .. cr
  end
  if attrs.scale and attrs.scale ~= '' then
    out = out .. T('\tscale ' .. attrs.scale) .. cr
  elseif not (attrs.width and attrs.width ~= '') and not (attrs.height and attrs.height ~= '') then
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

local function FLOAT(float_type, content, caption, label)
  local parts = {LAY('Plain Layout', content)}
  if label then
    table.insert(parts, LAY('Plain Layout', CMD('label', {
      {key = 'LatexCommand', val = 'label'},
      {key = 'name', val = label},
    })))
  end
  if caption then
    table.insert(parts, LAY('Plain Layout',
      INS('Caption', 'Standard', nil, LAY('Plain Layout', caption), true)
    ))
  end
  return INS('Float', float_type, {
    {key = 'placement', val = 'document'},
    {key = 'alignment', val = 'document'},
    {key = 'wide', val = 'false'},
    {key = 'sideways', val = 'false'},
    {key = 'status', val = 'open'},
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
  article = {'Section', 'Subsection', 'Subsubsection', 'Paragraph', 'Subparagraph'},
  scrartcl = {'Section', 'Subsection', 'Subsubsection', 'Paragraph', 'Subparagraph'},
  report = {'Chapter', 'Section', 'Subsection', 'Subsubsection', 'Paragraph'},
  scrreprt = {'Chapter', 'Section', 'Subsection', 'Subsubsection', 'Paragraph'},
  book = {'Chapter', 'Section', 'Subsection', 'Subsubsection', 'Paragraph'},
  scrbook = {'Chapter', 'Section', 'Subsection', 'Subsubsection', 'Paragraph'},
  memoir = {'Chapter', 'Section', 'Subsection', 'Subsubsection', 'Paragraph'},
}

local PART_SECTION_MAP = {'Part', 'Chapter', 'Section', 'Subsection', 'Subsubsection'}

local SIZE_CLASSES = {'tiny', 'footnotesize', 'small', 'normal', 'large', 'larger', 'largest'}

local ALIGN_MAP = {
  AlignLeft    = 'left',
  AlignRight   = 'right',
  AlignCenter  = 'center',
  AlignDefault = 'left',
}

local function find_size_class(classes)
  if not classes then return nil end
  for _, sz in ipairs(SIZE_CLASSES) do
    if classes:includes(sz) then return sz end
  end
  return nil
end

local function is_doc(v)
  return pandoc.utils.type(v) == 'Doc'
end

local function meta_str(m)
  if m == nil then return '' end
  if type(m) == 'string' then return m end
  if type(m) == 'boolean' then return m and 'true' or 'false' end
  if type(m) == 'number' then return tostring(m) end
  if is_doc(m) then return render_doc(m) end
  return tostring(pandoc.utils.stringify(m))
end

local function raw_meta_str(m)
  if m == nil then return '' end
  if type(m) == 'string' then return m end
  if type(m) == 'number' or type(m) == 'boolean' then return tostring(m) end
  if is_doc(m) then return render_doc(m) end
  if m.t == 'MetaString' then return m.text or '' end
  local buf = {}
  local function walk(el)
    local et = type(el)
    if et == 'string' then table.insert(buf, el); return end
    if is_doc(el) then table.insert(buf, render_doc(el)); return end
    if et ~= 'table' and et ~= 'userdata' then return end
    local t = el.t
    if t == 'Str' or t == 'Code' or t == 'RawInline' or t == 'RawBlock' or t == 'CodeBlock' then
      table.insert(buf, el.text or '')
    elseif t == 'Space' or t == 'SoftBreak' then
      table.insert(buf, ' ')
    elseif t == 'LineBreak' then
      table.insert(buf, '\n')
    elseif el.content then
      for _, c in ipairs(el.content) do walk(c) end
    else
      for _, c in ipairs(el) do walk(c) end
    end
  end
  if m.t == 'MetaInlines' or m.t == 'MetaBlocks'
     or pandoc.utils.type(m) == 'Inlines' or pandoc.utils.type(m) == 'List' then
    walk(m.c or m)
    return table.concat(buf)
  end
  return meta_str(m)
end

local function meta_lines(m)
  if m == nil then return {} end
  local out = {}
  local pt = pandoc.utils.type(m)
  if pt == 'List' or (type(m) == 'table' and m.t == nil and #m > 0) then
    for _, item in ipairs(m) do
      local s = raw_meta_str(item)
      for ln in (s .. '\n'):gmatch('([^\n]*)\n') do
        if ln ~= '' then table.insert(out, ln) end
      end
    end
  elseif type(m) == 'table' and m.t == 'MetaBlocks' then
    for _, blk in ipairs(m) do
      local s = blk.text or raw_meta_str(blk)
      for ln in (s .. '\n'):gmatch('([^\n]*)\n') do
        if ln ~= '' then table.insert(out, ln) end
      end
    end
  else
    local s = raw_meta_str(m)
    for ln in (s .. '\n'):gmatch('([^\n]*)\n') do
      if ln ~= '' then table.insert(out, ln) end
    end
  end
  return out
end

local function resolve_lang(raw)
  if not raw or raw == '' then return 'english' end
  local norm = raw:lower():gsub('_', '-')
  if LANG_MAP[norm] then return LANG_MAP[norm] end
  local base = norm:match('^([a-z]+)%-')
  if base and LANG_MAP[base] then return LANG_MAP[base] end
  return raw
end

local function resolve_papersize(raw)
  if not raw or raw == '' then return 'default' end
  local s = raw:lower():gsub('%s+', ''):gsub('paper$', '')
  if s == '' then return 'default' end
  return s
end

local function resolve_fontsize(raw)
  if not raw or raw == '' then return 'default' end
  local num = raw:lower():gsub('%s+', ''):match('^(%d+)pt?$')
  return num or raw
end

local function resolve_spacing(raw)
  if not raw or raw == '' then return nil end
  local s = raw:lower():gsub('%s+', '')
  if s == 'single' or s == '1' or s == '1.0' then return 'single' end
  if s == 'onehalf' or s == '1.25' or s == '1.5' then return 'onehalf' end
  if s == 'double' or s == '2' or s == '2.0' then return 'double' end
  local n = tonumber(s)
  if n then return 'other ' .. tostring(n) end
  return raw
end

local function parse_geometry(raw)
  local margin_keys = {'leftmargin', 'topmargin', 'rightmargin', 'bottommargin', 'headheight', 'headsep', 'footskip'}
  local vals = {}
  local function set_key(k, v)
    if v and v ~= '' then vals[k] = v end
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
      if v ~= '' then return v end
    end
    if meta and meta[k] ~= nil then
      local v = meta_str(meta[k])
      if v ~= '' then return v end
    end
  end
  return ''
end

local function get_opt_bool(meta, vars, ...)
  for i = 1, select('#', ...) do
    local k = select(i, ...)
    local raw = (vars and vars[k] ~= nil) and vars[k] or (meta and meta[k])
    if raw ~= nil then
      if type(raw) == 'boolean' then return raw end
      local s = meta_str(raw):lower()
      if s == 'true' or s == 'yes' or s == '1' then return true end
      if s == 'false' or s == 'no' or s == '0' then return false end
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
  extensions = nil,
}

local function ext_enabled(name)
  return state.extensions ~= nil and state.extensions:includes(name)
end

local function section_name(level)
  if state.top_level_division == 'part' then
    return PART_SECTION_MAP[level] or 'Subparagraph'
  elseif state.top_level_division == 'chapter' then
    return SECTION_MAP.book[level] or 'Paragraph'
  elseif state.top_level_division == 'section' then
    return SECTION_MAP.article[level] or 'Subparagraph'
  end
  local map = SECTION_MAP[state.textclass] or SECTION_MAP.article
  return map[level] or 'Subparagraph'
end

-- ── Inlines ────────────────────────────────────────────────────────────

local function is_line_break_inline(il)
  if not il then return false end
  if il.t == 'LineBreak' then return true end
  if il.t == 'Span' and il.classes then
    if il.classes:includes('newline') then return true end
    if ext_enabled('multicol') and il.classes:includes('columnbreak') then return true end
  end
  return false
end

S.Inlines = function(ils, opts)
  if not ils or #ils == 0 then return T('') end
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
      if fn then table.insert(parts, fn(il, opts)) end
    end
  end
  return concat(parts)
end

S.Inline.Str = function(il)
  return E(il.text)
end

S.Inline.Space = function()
  return T(' ')
end

S.Inline.SoftBreak = function()
  return T(' ')
end

S.Inline.LineBreak = function()
  return INS('Newline', 'newline', nil, nil)
end

S.Inline.Emph = function(il, opts)
  return INLINE_SWITCH('\\emph on', '\\emph default', S.Inlines(il.content, opts))
end

S.Inline.Strong = function(il, opts)
  return INLINE_SWITCH('\\series bold', '\\series default', S.Inlines(il.content, opts))
end

S.Inline.SmallCaps = function(il, opts)
  return INLINE_SWITCH('\\noun on', '\\noun default', S.Inlines(il.content, opts))
end

S.Inline.Underline = function(il, opts)
  return INLINE_SWITCH('\\bar under', '\\bar default', S.Inlines(il.content, opts))
end

S.Inline.Strikeout = function(il, opts)
  return INLINE_SWITCH('\\strikeout on', '\\strikeout default', S.Inlines(il.content, opts))
end

S.Inline.Superscript = function(il, opts)
  return INS('script', 'superscript', nil, LAY('Plain Layout', S.Inlines(il.content, opts)))
end

S.Inline.Subscript = function(il, opts)
  return INS('script', 'subscript', nil, LAY('Plain Layout', S.Inlines(il.content, opts)))
end

S.Inline.Code = function(il)
  return INLINE_SWITCH('\\family typewriter', '\\family default', E(il.text))
end

S.Inline.Math = function(il)
  local open_d = (il.mathtype == 'InlineMath') and '$' or '\\['
  local close_d = (il.mathtype == 'InlineMath') and '$' or '\\]'
  return INS('Formula', '', nil, T(open_d .. il.text .. close_d))
end

S.Inline.Cite = function(il)
  local keys = {}
  for _, c in ipairs(il.citations) do
    table.insert(keys, c.id)
  end
  return CMD('citation', {
    {key = 'LatexCommand', val = 'cite'},
    {key = 'key', val = table.concat(keys, ',')},
  })
end

S.Inline.Link = function(il)
  local text = pandoc.utils.stringify(il.content)
  if il.target:match('^#') then
    return CMD('ref', {
      {key = 'LatexCommand', val = 'ref'},
      {key = 'reference', val = il.target:sub(2)},
    })
  end
  return CMD('href', {
    {key = 'LatexCommand', val = 'href'},
    {key = 'name', val = text},
    {key = 'target', val = il.target},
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
      table.insert(pars, S.Blocks({b}, opts))
    end
  end
  return INS('Foot', '', {{key = 'status', val = 'open'}}, concat(pars, cr))
end

S.Inline.Quoted = function(il, opts)
  local st = (il.quotetype == 'SingleQuote') and 's' or 'd'
  return INS('Quotes', 'el' .. st, nil, nil)
      .. S.Inlines(il.content, opts)
      .. INS('Quotes', 'er' .. st, nil, nil)
end

S.Inline.RawInline = function(il)
  if il.format == 'lyx' then
    return T(il.text)
  end
  if il.format:match('tex') or il.format:match('latex') then
    return ERT(il.text)
  end
  return T('')
end

S.Inline.Span = function(il, opts)
  local content = S.Inlines(il.content, opts)
  if il.classes:includes('phantom') then
    return INS('Phantom', 'Phantom', {{key = 'status', val = 'open'}}, LAY('Plain Layout', content))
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
  if sz then
    content = INLINE_SWITCH('\\size ' .. sz, '\\size default', content)
  end
  if il.identifier and il.identifier ~= '' then
    return CMD('label', {
      {key = 'LatexCommand', val = 'label'},
      {key = 'name', val = il.identifier},
    }) .. content
  end
  return content
end

-- ── Tables ─────────────────────────────────────────────────────────────

local function table_cell_attr(align, is_last_col, is_first_row, is_last_row, is_header_last_row, style)
  local parts = {
    'alignment="' .. align .. '"',
    'valignment="top"',
  }
  if style == 'booktabs' then
    if is_first_row then table.insert(parts, 'topline="true"') end
    if is_header_last_row or is_last_row then table.insert(parts, 'bottomline="true"') end
  elseif style == 'grid' then
    table.insert(parts, 'topline="true"')
    if is_last_row then table.insert(parts, 'bottomline="true"') end
    table.insert(parts, 'leftline="true"')
    if is_last_col then table.insert(parts, 'rightline="true"') end
  end
  table.insert(parts, 'usebox="none"')
  return table.concat(parts, ' ')
end

local function parse_colwidths(spec)
  if not spec or spec == '' then return nil end
  local out = {}
  for tok in tostring(spec):gmatch('[^,%s]+') do
    local num = tonumber(tok)
    if num then
      table.insert(out, {pct = num})
    elseif tok == '-' or tok == 'auto' then
      table.insert(out, {})
    else
      table.insert(out, {raw = tok})
    end
  end
  return out
end

local function render_cell(cell, opts)
  local parts = {}
  for _, blk in ipairs(cell.content) do
    if blk.t == 'Para' or blk.t == 'Plain' then
      table.insert(parts, LAY('Plain Layout', S.Inlines(blk.content, opts)))
    else
      table.insert(parts, S.Blocks({blk}, opts))
    end
  end
  if #parts == 0 then
    return LAY('Plain Layout', T(''))
  end
  return concat(parts, cr)
end

local function render_table(tbl, opts, forced_style, col_widths_spec)
  local ncols = #tbl.colspecs
  local head_rows = #tbl.head.rows
  local total_rows = head_rows
  for _, body in ipairs(tbl.bodies) do
    total_rows = total_rows + #body.body
  end
  if tbl.foot and tbl.foot.rows then
    total_rows = total_rows + #tbl.foot.rows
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
    table.insert(col_specs, {align = align, pct = pct, raw = raw_w})
  end

  if has_pct then
    local max_total = math.max(50, 100 - 4 * ncols)
    local scale = (pct_sum > max_total) and (max_total / pct_sum) or 1.0
    for _, spec in ipairs(col_specs) do
      if spec.pct then
        local adj = math.max(5, math.floor(spec.pct * scale + 0.5))
        spec.width = tostring(adj) .. 'col%'
      elseif spec.raw then
        spec.width = spec.raw
      end
    end
  else
    for _, spec in ipairs(col_specs) do
      if spec.raw then spec.width = spec.raw end
    end
  end

  local lines = {
    T('\\begin_inset Tabular'),
    T('<lyxtabular version="3" rows="' .. total_rows .. '" columns="' .. ncols .. '">'),
    booktabs and T('<features booktabs="true" tabularvalignment="middle">')
              or T('<features tabularvalignment="middle">'),
  }

  for _, spec in ipairs(col_specs) do
    local col_line = '<column alignment="' .. spec.align .. '" valignment="top"'
    if spec.width then
      col_line = col_line .. ' width="' .. spec.width .. '"'
    end
    table.insert(lines, T(col_line .. '>'))
  end

  local row_idx = 0
  local function render_row(row)
    row_idx = row_idx + 1
    local is_first_row = (row_idx == 1)
    local is_last_row = (row_idx == total_rows)
    local is_header_last_row = (head_rows > 0 and row_idx == head_rows)
    table.insert(lines, T('<row>'))
    for col_idx, cell in ipairs(row.cells) do
      local align = (col_specs[col_idx] and col_specs[col_idx].align) or 'left'
      local attr = table_cell_attr(align, col_idx == ncols, is_first_row, is_last_row, is_header_last_row, style)
      table.insert(lines, T('<cell ' .. attr .. '>'))
      table.insert(lines, T('\\begin_inset Text'))
      table.insert(lines, render_cell(cell, opts))
      table.insert(lines, T('\\end_inset'))
      table.insert(lines, T('</cell>'))
    end
    table.insert(lines, T('</row>'))
  end

  for _, row in ipairs(tbl.head.rows) do render_row(row) end
  for _, body in ipairs(tbl.bodies) do
    for _, row in ipairs(body.body) do render_row(row) end
  end
  if tbl.foot and tbl.foot.rows then
    for _, row in ipairs(tbl.foot.rows) do render_row(row) end
  end

  table.insert(lines, T('</lyxtabular>'))
  table.insert(lines, T('\\end_inset'))
  return concat(lines, cr)
end

-- ── Blocks ─────────────────────────────────────────────────────────────

local function clone_opts(t)
  local copy = {}
  if t then
    for k, v in pairs(t) do copy[k] = v end
  end
  return copy
end

local function table_default_align(blk, align)
  if align and align ~= '' then return align end
  if blk.classes then
    if blk.classes:includes('left') then return 'left' end
    if blk.classes:includes('right') then return 'right' end
    if blk.classes:includes('center') then return 'center' end
  end
  if state.center_tables then return 'center' end
  return nil
end

local function wrap_arraystretch(tbl_doc, stretch)
  if stretch and stretch ~= '' then
    return ERT('{\\renewcommand{\\arraystretch}{' .. stretch .. '}') .. tbl_doc .. ERT('}')
  end
  return tbl_doc
end

local function render_list(blk, layout_name, depth, opts, list_opts)
  depth = depth or 1
  local items = {}
  local use_enumitem = ext_enabled('enumitem')
  local list_style = (blk.t == 'OrderedList' and blk.listAttributes) and blk.listAttributes.style or nil
  for idx, item in ipairs(blk.content) do
    local head_inlines = nil
    local deeper = {}
    for _, b in ipairs(item) do
      if not head_inlines and (b.t == 'Para' or b.t == 'Plain') then
        head_inlines = S.Inlines(b.content, opts)
      elseif b.t == 'BulletList' then
        table.insert(deeper, render_list(b, 'Itemize', depth + 1, opts, nil))
      elseif b.t == 'OrderedList' then
        table.insert(deeper, render_list(b, 'Enumerate', depth + 1, opts, nil))
      elseif b.t == 'Para' or b.t == 'Plain' then
        table.insert(deeper, LAY('Standard', S.Inlines(b.content, opts)))
      else
        table.insert(deeper, S.Blocks({b}, opts))
      end
    end
    local arg = T('')
    if idx == 1 and use_enumitem then
      local arg_parts = {}
      if blk.t == 'OrderedList' then
        if list_style == 'UpperAlpha' then
          table.insert(arg_parts, 'label=\\Alph*.')
        elseif list_style == 'LowerAlpha' and depth == 1 then
          table.insert(arg_parts, 'label=\\alph*.')
        elseif list_style == 'UpperRoman' then
          table.insert(arg_parts, 'label=\\Roman*.')
        elseif list_style == 'LowerRoman' then
          table.insert(arg_parts, 'label=\\roman*.')
        end
      end
      if list_opts and list_opts ~= '' then
        table.insert(arg_parts, list_opts)
      end
      if #arg_parts > 0 then
        arg = INS('Argument', '1', {{key = 'status', val = 'open'}},
          LAY('Plain Layout', ERT(table.concat(arg_parts, ',')))) .. cr
      end
    end
    local entry = LAY(layout_name, arg .. (head_inlines or T('')))
    if #deeper > 0 then
      entry = entry .. cr ..
              T('\\begin_deeper') .. cr ..
              concat(deeper, cr) .. cr ..
              T('\\end_deeper')
    end
    table.insert(items, entry)
  end
  return concat(items, cr)
end

local function merge_div_opts(blk, base_opts, opts)
  local o = clone_opts(base_opts)
  local cls = blk.classes
  if cls then
    if cls:includes('center') then o.align = 'center'
    elseif cls:includes('left') then o.align = 'left'
    elseif cls:includes('right') then o.align = 'right'
    end
    if cls:includes('noindent') then o.noindent = true end
    if cls:includes('doublespace') then o.spacing = 'double'
    elseif cls:includes('onehalf') then o.spacing = 'onehalf'
    elseif cls:includes('singlespace') then o.spacing = 'single'
    end
    local sz = find_size_class(cls)
    if sz then o.size = sz end
    if ext_enabled('enumitem') and cls:includes('compact') then
      o.list_opts = (blk.attributes and blk.attributes['list-opts']) or 'noitemsep,nosep'
    end
    if cls:includes('borderless') then o.table_style = 'borderless'
    elseif cls:includes('grid') then o.table_style = 'grid'
    elseif cls:includes('booktabs') then o.table_style = 'booktabs'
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
  ['{']  = '\\{',
  ['}']  = '\\}',
  ['[']  = '\\lbrack{}',
  [']']  = '\\rbrack{}',
}

local function escape_tcolorbox_title(s)
  return s:gsub('[\\{}%[%]]', TCOLORBOX_TITLE_ESCAPES)
end

local render_div

local function render_div_content(blks, div_opts, opts, leading_inset)
  div_opts = div_opts or {}
  local inside_inset = div_opts.inside_inset
  local parts = {}
  local sep = inside_inset and cr or blankline
  local consumed_leading = false
  if blks and #blks > 0 then
    for idx, b in ipairs(blks) do
      local prefix = T('')
      if idx == 1 and leading_inset ~= nil and (b.t == 'Para' or b.t == 'Plain') then
        prefix = leading_inset
        consumed_leading = true
      end
      if b.t == 'Para' then
        table.insert(parts, LAY_OPTS(inside_inset and 'Plain Layout' or 'Standard', prefix .. S.Inlines(b.content, opts), div_opts))
      elseif b.t == 'Plain' then
        table.insert(parts, LAY_OPTS('Plain Layout', prefix .. S.Inlines(b.content, opts), div_opts))
      elseif b.t == 'Table' then
        local t_opts = clone_opts(div_opts)
        t_opts.align = table_default_align(b, div_opts.align)
        if not t_opts.align or t_opts.align == '' then t_opts.noindent = true end
        local cw = (b.attributes and b.attributes.colwidths) or t_opts.colwidths
        local stretch = (b.attributes and b.attributes.arraystretch) or t_opts.arraystretch
        local rendered = wrap_arraystretch(render_table(b, opts, t_opts.table_style, cw), stretch)
        table.insert(parts, LAY_OPTS(inside_inset and 'Plain Layout' or 'Standard', rendered, t_opts))
      elseif b.t == 'BulletList' then
        table.insert(parts, render_list(b, 'Itemize', 1, opts, div_opts.list_opts))
      elseif b.t == 'OrderedList' then
        table.insert(parts, render_list(b, 'Enumerate', 1, opts, div_opts.list_opts))
      elseif b.t == 'Div' then
        table.insert(parts, render_div(b, div_opts, opts))
      elseif b.t == 'RawBlock' and (b.format:match('tex') or b.format:match('latex')) then
        table.insert(parts, LAY(inside_inset and 'Plain Layout' or 'Standard', ERT(b.text)))
      else
        table.insert(parts, S.Blocks({b}, opts))
      end
    end
  end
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
  local div_opts = merge_div_opts(blk, base_opts, opts)
  local inside_inset = div_opts.inside_inset
  local wrap_layout = inside_inset and 'Plain Layout' or 'Standard'

  if blk.classes:includes('pagebreak') or blk.classes:includes('newpage') then
    return LAY(wrap_layout, INS('Newpage', 'pagebreak', nil, nil))
  end
  if blk.classes:includes('vspace') then
    local sz = blk.attributes.size or 'smallskip'
    return LAY(wrap_layout, INS('VSpace', sz, nil, nil))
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
      leading = INS('Argument', '1', {{key = 'status', val = 'open'}},
        LAY('Plain Layout', E(table.concat(opt_items, ', '))), true)
    end
    local body = render_inset_blocks(blk.content, div_opts, opts, leading)
    local inner = INS('Flex', 'Color Box', {{key = 'status', val = 'open'}}, body)
    return LAY_OPTS(wrap_layout, inner, div_opts)
  end
  if ext_enabled('multicol') and blk.classes:includes('multicol') then
    local lead_parts = {}
    local cols = blk.attributes.cols
    if cols and cols ~= '' then
      table.insert(lead_parts, INS('Argument', '1', {{key = 'status', val = 'open'}},
        LAY('Plain Layout', T(cols)), true))
    end
    local is_ragged = blk.classes:includes('ragged') or blk.attributes.ragged == 'true'
    if is_ragged then
      table.insert(lead_parts, ERT('\\raggedcolumns{}'))
    end
    local leading = (#lead_parts > 0) and concat(lead_parts) or nil
    local body = render_inset_blocks(blk.content, div_opts, opts, leading)
    local inner = INS('Flex', 'Multiple Columns', {{key = 'status', val = 'open'}}, body)
    return LAY_OPTS(wrap_layout, inner, div_opts)
  end
  if inside_inset or div_opts.align or div_opts.noindent or div_opts.spacing or div_opts.size
     or div_opts.list_opts or div_opts.table_style or div_opts.colwidths or div_opts.arraystretch then
    return render_div_content(blk.content, div_opts, opts)
  end
  return S.Blocks(blk.content, opts)
end

S.Blocks = function(blks, opts)
  if not blks or #blks == 0 then return T('') end
  local parts = {}
  for _, b in ipairs(blks) do
    local fn = S.Block[b.t]
    if fn then table.insert(parts, fn(b, opts)) end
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
      {key = 'LatexCommand', val = 'label'},
      {key = 'name', val = blk.identifier},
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
  for _, pair in ipairs(blk.content) do
    local term = S.Inlines(pair[1], opts)
    for _, def in ipairs(pair[2]) do
      local def_parts = {}
      for _, b in ipairs(def) do
        if b.content then
          table.insert(def_parts, S.Inlines(b.content, opts))
        end
      end
      table.insert(parts, LAY('Description', term .. T(' ') .. concat(def_parts, cr)))
    end
  end
  return concat(parts, cr)
end

S.Block.CodeBlock = function(blk)
  local parts = {}
  for line in (blk.text .. '\n'):gmatch('([^\n]*)\n') do
    table.insert(parts, LAY('LyX-Code', E(line)))
  end
  return concat(parts, cr)
end

S.Block.BlockQuote = function(blk, opts)
  local parts = {}
  for _, b in ipairs(blk.content) do
    if b.t == 'Para' or b.t == 'Plain' then
      table.insert(parts, LAY('Quote', S.Inlines(b.content, opts)))
    else
      table.insert(parts, S.Blocks({b}, opts))
    end
  end
  return concat(parts, blankline)
end

S.Block.Div = function(blk, opts)
  return render_div(blk, nil, opts)
end

S.Block.Figure = function(blk, opts)
  local img_parts = {}
  for _, b in ipairs(blk.content) do
    if b.t == 'Para' or b.t == 'Plain' then
      for _, il in ipairs(b.content) do
        if il.t == 'Image' then
          table.insert(img_parts, S.Inline.Image(il, opts))
        end
      end
    end
  end
  local cap_inlines = {}
  if blk.caption and blk.caption.long then
    for _, b in ipairs(blk.caption.long) do
      if b.content then
        for _, il in ipairs(b.content) do
          table.insert(cap_inlines, il)
        end
      end
    end
  end
  local cap = (#cap_inlines > 0) and S.Inlines(cap_inlines, opts) or nil
  local label = (blk.identifier and blk.identifier ~= '') and blk.identifier or nil
  return LAY('Standard', FLOAT('figure', concat(img_parts, cr), cap, label))
end

S.Block.Table = function(blk, opts)
  local cw = blk.attributes and blk.attributes.colwidths
  local stretch = blk.attributes and blk.attributes.arraystretch
  local rendered = wrap_arraystretch(render_table(blk, opts, nil, cw), stretch)
  local align = table_default_align(blk, nil)
  return LAY_OPTS('Standard', rendered, {align = align, noindent = (not align or align == '')})
end

S.Block.HorizontalRule = function()
  return LAY('Standard', INS('Separator', 'plain', nil, nil))
end

S.Block.LineBlock = function(blk, opts)
  local parts = {}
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
      rendered = ERT('\\hspace*{' .. tostring(leading) .. 'em}') .. rendered
    end
    table.insert(parts, LAY('Standard', rendered))
  end
  return concat(parts, blankline)
end

S.Block.RawBlock = function(blk)
  if blk.format == 'lyx' then
    return T(blk.text)
  end
  if blk.format:match('tex') or blk.format:match('latex') then
    return LAY('Standard', ERT(blk.text))
  end
  return T('')
end

-- ═══════════════════════════════════════════════════════════════════════
-- ENTRY POINT
-- ═══════════════════════════════════════════════════════════════════════

local function prepare_template_vars(doc, opts)
  local meta = doc.meta or {}
  local vars = opts.variables

  local tc = get_opt_str(meta, vars, 'documentclass', 'textclass')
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

  if not opts.template then return end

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
    for _, ln in ipairs(meta_lines(meta['header-includes'])) do table.insert(preamble, ln) end
  end
  if vars['header-includes'] ~= nil then
    for _, ln in ipairs(meta_lines(vars['header-includes'])) do table.insert(preamble, ln) end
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
    if ext_enabled(ext) then add_mod(ext) end
  end
  if meta['lyx-modules'] ~= nil then
    for _, m in ipairs(meta_lines(meta['lyx-modules'])) do add_mod(m) end
  end
  if vars['lyx-modules'] ~= nil then
    for _, m in ipairs(meta_lines(vars['lyx-modules'])) do add_mod(m) end
  end

  local hyperref = get_opt_bool(meta, vars, 'hyperref', 'colorlinks') == true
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

  vars['lyx-version'] = tostring(PANDOC_VERSION or '2.5')
  vars['lyx-textclass'] = state.textclass
  vars['lyx-language'] = lyx_lang
  vars['lyx-non-tex-fonts'] = non_tex and 'true' or 'false'
  vars['lyx-font-roman'] = format_font_pair(font_roman, non_tex)
  vars['lyx-font-sans'] = format_font_pair(font_sans, non_tex)
  vars['lyx-font-typewriter'] = format_font_pair(font_tt, non_tex)
  vars['lyx-paperfontsize'] = fontsize
  if spacing then vars['lyx-spacing'] = spacing end
  vars['lyx-papersize'] = papersize
  vars['lyx-use-geometry'] = (#margins > 0) and 'true' or 'false'
  if #margins > 0 then vars['lyx-margins'] = margins end
  if #preamble > 0 then vars['lyx-preamble'] = preamble end
  if #mods > 0 then vars['lyx-modules'] = mods end
  vars['lyx-use-hyperref'] = hyperref and 'true' or 'false'
  vars['lyx-secnumdepth'] = (secnumdepth ~= '') and secnumdepth or '3'
  vars['lyx-tocdepth'] = (tocdepth ~= '') and tocdepth or '3'
  vars['lyx-paragraph-separation'] = para_sep
  vars['lyx-quotes-style'] = quotes_style
  if opts.table_of_contents or get_opt_bool(meta, vars, 'toc') == true then
    vars['toc'] = true
  end
end

function Writer(doc, opts)
  prepare_template_vars(doc, opts)
  return S(doc, opts)
end
