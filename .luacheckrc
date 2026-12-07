-- Luacheck configuration for pandoc-lyx (Pandoc 3.0+ custom Lua writer)
std = 'lua54'
max_line_length = 120

-- Pandoc runtime globals (pandoc is read-only except scaffolding.Writer hooks)
read_globals = {
  'PANDOC_VERSION',
  pandoc = {
    other_fields = true,
    fields = {
      scaffolding = {
        other_fields = true,
        fields = {
          Writer = {
            read_only = false,
            other_fields = true,
          },
        },
      },
    },
  },
}

-- Pandoc custom writer entry points
globals = {
  'Extensions',
  'Template',
  'Writer',
}
