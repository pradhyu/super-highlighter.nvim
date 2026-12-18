local config = require("smart_highlighter.config")

local M = {}

M._buf = nil
M._win = nil
M._line_actions = {}
M._ns = vim.api.nvim_create_namespace("smart_highlighter_help")
M._augroup = vim.api.nvim_create_augroup("SmartHighlighterCheatsheet", { clear = true })

local function hl_fg(name, fallback)
  local ok, hl = pcall(vim.api.nvim_get_hl, 0, { name = name, link = false })
  return (ok and hl and hl.fg) or fallback
end

function M.setup_highlights()
  local normal_fg = hl_fg("NormalFloat", hl_fg("Normal", nil))
  local defs = {
    SmartHighlightHelpIcon = { fg = hl_fg("Keyword", 0xbe95ff), bold = true },
    SmartHighlightHelpTitle = { fg = hl_fg("Title", 0x8cb6ff), bold = true },
    SmartHighlightHelpRule = { fg = hl_fg("FloatBorder", hl_fg("Comment", 0x6e6f70)) },
    SmartHighlightHelpSec1 = { fg = hl_fg("DiagnosticInfo", 0x78a9ff), bold = true },
    SmartHighlightHelpSec2 = { fg = hl_fg("DiagnosticOk", 0x25be6a), bold = true },
    SmartHighlightHelpSec3 = { fg = hl_fg("DiagnosticWarn", 0xe0af68), bold = true },
    SmartHighlightHelpSec4 = { fg = hl_fg("DiagnosticError", 0xee5396), bold = true },
    SmartHighlightHelpSec5 = { fg = hl_fg("DiagnosticHint", 0x3ddbd9), bold = true },
    SmartHighlightHelpKey = { fg = hl_fg("Identifier", 0x33b1ff), bold = true },
    SmartHighlightHelpSpecialKey = { fg = hl_fg("Constant", 0x5ae0df), bold = true },
    SmartHighlightHelpCmd = { fg = hl_fg("Keyword", 0xbe95ff), bold = true },
    SmartHighlightHelpSep = { fg = hl_fg("Comment", 0x6e6f70) },
    SmartHighlightHelpDesc = { fg = normal_fg },
    SmartHighlightHelpNote = { fg = hl_fg("Comment", 0x8890a0), italic = true },
    SmartHighlightHelpFooterKey = { fg = hl_fg("DiagnosticOk", 0x25be6a), bold = true },
    SmartHighlightHelpFooterText = { fg = hl_fg("Comment", 0x8890a0) },
  }
  for group, spec in pairs(defs) do
    pcall(vim.api.nvim_set_hl, 0, group, spec)
  end
end

vim.api.nvim_create_autocmd("ColorScheme", {
  group = M._augroup,
  callback = M.setup_highlights,
})

local function add_hl(buf, row0, cs, ce, group)
  if ce > cs then
    pcall(vim.api.nvim_buf_set_extmark, buf, M._ns, row0, cs, { end_row = row0, end_col = ce, hl_group = group })
  end
end

local function highlight_key(buf, row0, start_col, key_str)
  local ke = start_col + #key_str
  if key_str:sub(1, 1) == ":" then
    add_hl(buf, row0, start_col, ke, "SmartHighlightHelpCmd")
    return
  end
  add_hl(buf, row0, start_col, ke, "SmartHighlightHelpKey")
  local pos = 1
  while true do
    local s, e = key_str:find("<[^>]+>", pos)
    if not s then break end
    add_hl(buf, row0, start_col + s - 1, start_col + e, "SmartHighlightHelpSpecialKey")
    pos = e + 1
  end
  pos = 1
  while true do
    local s, e = key_str:find(" / ", pos, true)
    if not s then break end
    add_hl(buf, row0, start_col + s - 1, start_col + e, "SmartHighlightHelpSep")
    pos = e + 1
  end
end

local function highlight_desc(buf, row0, start_col, desc_str)
  add_hl(buf, row0, start_col, start_col + #desc_str, "SmartHighlightHelpDesc")
  local pos = 1
  while true do
    local s, e = desc_str:find("%b()", pos)
    if not s then break end
    add_hl(buf, row0, start_col + s - 1, start_col + e, "SmartHighlightHelpNote")
    pos = e + 1
  end
end

function M.close()
  if M._win and vim.api.nvim_win_is_valid(M._win) then
    pcall(vim.api.nvim_win_close, M._win, true)
  end
  M._win = nil
  if M._buf and vim.api.nvim_buf_is_valid(M._buf) then
    pcall(vim.api.nvim_buf_delete, M._buf, { force = true })
  end
  M._buf = nil
  M._line_actions = {}
end

function M.open()
  M.close()
  M.setup_highlights()

  local km = config.options.keymaps or {}
  local sh = require("smart_highlighter")

  local sections = {
    {
      title = "Multi-Color Highlighting & Scopes",
      icon = "󰸱",
      hl = "SmartHighlightHelpSec1",
      items = {
        { key = (km.toggle or "<leader>hh") .. " / " .. (km.alt_toggle_highlight or "<M-h>"), desc = "Toggle Highlight Under Cursor / Selection (Default Scope)", run = function() sh.toggle() end },
        { key = km.toggle_buffer or "<leader>hb", desc = "Toggle Highlight in Current Buffer Only", run = function() sh.toggle_current_buffer() end },
        { key = km.toggle_scope_mode or "<leader>hB", desc = "Switch Default Scope (All Open Buffers ↔ Current)", run = function() sh.toggle_buffer_scope() end },
        { key = km.toggle_treesitter or "<leader>hs", desc = "Highlight Symbol in Enclosing Treesitter Scope", run = function() sh.toggle_scope() end },
        { key = km.add_regex or "<leader>hH", desc = "Add Custom Regex Highlight Pattern", run = function() sh.add_regex_interactive() end },
        { key = km.select_preset or "<leader>hp", desc = "Load Highlight Preset (Logs/HTTP/SQL/JSON)", run = function() sh.select_preset() end },
        { key = km.toggle_terminal or "<leader>hT", desc = "Toggle Highlighting in Active Terminal Buffer", run = function() sh.toggle_terminal() end },
        { key = km.clear_all or "<leader>hc", desc = "Clear All Highlight Slots", run = function() sh.clear_all() end },
      },
    },
    {
      title = "Smart Bookmarks (Branch-Scoped)",
      icon = "󰃀",
      hl = "SmartHighlightHelpSec2",
      items = {
        { key = (km.add_bookmark or "<leader>hk") .. " / " .. (km.alt_toggle_bookmark or "<M-b>"), desc = "Add / Edit Bookmark with Note & Tag", run = function() sh.add_bookmark() end },
        { key = (km.quick_add_bookmark or "<leader>hK") .. " / " .. (km.alt_quick_bookmark or "<M-B>"), desc = "Quick Bookmark Line Without Prompt", run = function() sh.quick_add_bookmark() end },
        { key = km.toggle_global_bookmarks or "<leader>hx", desc = "Toggle Global Bookmarks Visibility (Show/Hide)", run = function() sh.toggle_global_bookmarks() end },
        { key = km.delete_bookmark or "<leader>hd", desc = "Delete Bookmark on Current Line", run = function() sh.delete_bookmark() end },
        { key = km.search_bookmarks or "<leader>hl", desc = "Search All Bookmarks (Picker)", run = function() sh.search_bookmarks({ scope = "all" }) end },
        { key = km.bottom_bookmarks or "<leader>hL", desc = "Open Bottom Pane Bookmarks List", run = function() sh.bottom_pane_bookmarks("all") end },
        { key = km.filter_bookmarks or "<leader>ht", desc = "Filter Bookmarks by Tag (TODO/FIXME/WARN/NOTE)", run = function() sh.filter_bookmarks(function(tag) sh.search_bookmarks({ scope = "all", tag = tag }) end) end },
        { key = km.clear_bookmarks or "<leader>hD", desc = "Clear All Project Bookmarks", run = function() sh.clear_bookmarks() end },
      },
    },
    {
      title = "Navigation, Search & HUD",
      icon = "󰍉",
      hl = "SmartHighlightHelpSec3",
      items = {
        { key = (km.open_hud or "<leader>hm") .. " / " .. (km.alt_open_hud or "<M-m>"), desc = "Open Floating HUD Manager (Highlights & Bookmarks)", run = function() sh.open_hud() end },
        { key = (km.jump_next or "]h") .. " / " .. (km.jump_prev or "[h"), desc = "Jump Next / Prev Match in Current Slot", run = function() sh.jump_next() end },
        { key = (km.jump_any_next or "]H") .. " / " .. (km.jump_any_prev or "[H"), desc = "Jump Next / Prev Match Across Any Slot", run = function() sh.jump_any_next() end },
        { key = (km.jump_bookmark_next or "]k") .. " / " .. (km.jump_bookmark_prev or "[k"), desc = "Jump Next / Prev Bookmark", run = function() sh.jump_bookmark_next() end },
        { key = km.search_matches or "<leader>hf", desc = "Search Highlighted Matches (All Buffers)", run = function() sh.search_matches({ scope = "all" }) end },
        { key = km.search_matches_buffer or "<leader>hF", desc = "Search Highlighted Matches (Current Buffer)", run = function() sh.search_matches({ scope = "current" }) end },
        { key = km.export_quickfix or "<leader>hq", desc = "Export All Highlighted Matches to Quickfix", run = function() sh.export_quickfix("all") end },
      },
    },
    {
      title = "Persistence & Session Control",
      icon = "󰆓",
      hl = "SmartHighlightHelpSec4",
      items = {
        { key = km.toggle_auto_persist or "<leader>hP", desc = "Toggle Auto-Persist (Git Branch Local Storage)", run = function() sh.toggle_auto_persist() end },
        { key = km.save_session or "<leader>hS", desc = "Save Highlights & Bookmarks Session", run = function() sh.save_session(nil, false) end },
        { key = km.load_session or "<leader>hR", desc = "Reload Highlights & Bookmarks Session", run = function() sh.load_session(nil, false) end },
        { key = (km.export_session or "<leader>he") .. " / " .. (km.import_session or "<leader>hE"), desc = "Export / Import Repo Session File", run = function() sh.save_session(nil, false) end },
        { key = (km.help or "<leader>h?") .. " / :SmartHighlightHelp", desc = "Open This Colorful Cheatsheet Anywhere", run = function() M.open() end },
      },
    },
  }

  local lines = {}
  local hl_ops = {}
  local first_action_row = nil
  M._line_actions = {}

  local icon = "󰸱"
  local header = "  " .. icon .. "  SuperHighlighter (SmartHighlight) Interactive Cheatsheet"
  table.insert(lines, header)
  table.insert(hl_ops, { kind = "header", row0 = #lines - 1, icon_end = 2 + #icon, len = #header })

  local rule = "  " .. string.rep("═", 78)
  table.insert(lines, rule)
  table.insert(hl_ops, { kind = "rule", row0 = #lines - 1, len = #rule })

  local key_col_w = 28
  local bullet = "•"
  local prefix = "    " .. bullet .. " "

  for _, sec in ipairs(sections) do
    table.insert(lines, "")
    local sec_line = string.format("  ▸ %s  %s", sec.icon, sec.title)
    table.insert(lines, sec_line)
    table.insert(hl_ops, { kind = "section", row0 = #lines - 1, hl = sec.hl, len = #sec_line })

    for _, item in ipairs(sec.items) do
      local pad = string.rep(" ", math.max(0, key_col_w - #item.key))
      local row_line = prefix .. item.key .. pad .. "  " .. item.desc
      table.insert(lines, row_line)
      local row1 = #lines
      if item.run then
        M._line_actions[row1] = item.run
        if not first_action_row then first_action_row = row1 end
      end
      table.insert(hl_ops, {
        kind = "item",
        row0 = row1 - 1,
        sec_hl = sec.hl,
        bullet_start = 4,
        bullet_end = 4 + #bullet,
        key_start = #prefix,
        key = item.key,
        desc_start = #prefix + #item.key + #pad + 2,
        desc = item.desc,
      })
    end
  end

  table.insert(lines, "")
  local bot_rule = "  " .. string.rep("─", 78)
  table.insert(lines, bot_rule)
  table.insert(hl_ops, { kind = "rule", row0 = #lines - 1, len = #bot_rule })

  local footer = "  <CR> Execute Selected Action  │  j/k Navigate  │  q / ? / <Esc> Close"
  table.insert(lines, footer)
  table.insert(hl_ops, { kind = "footer", row0 = #lines - 1, line = footer })

  local buf = vim.api.nvim_create_buf(false, true)
  vim.bo[buf].buftype = "nofile"
  vim.bo[buf].bufhidden = "wipe"
  vim.bo[buf].swapfile = false
  vim.bo[buf].filetype = "smart_highlighter_help"
  vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)

  for _, op in ipairs(hl_ops) do
    if op.kind == "header" then
      add_hl(buf, op.row0, 2, op.icon_end, "SmartHighlightHelpIcon")
      add_hl(buf, op.row0, op.icon_end, op.len, "SmartHighlightHelpTitle")
    elseif op.kind == "rule" then
      add_hl(buf, op.row0, 2, op.len, "SmartHighlightHelpRule")
    elseif op.kind == "section" then
      add_hl(buf, op.row0, 2, op.len, op.hl)
    elseif op.kind == "item" then
      add_hl(buf, op.row0, op.bullet_start, op.bullet_end, op.sec_hl)
      highlight_key(buf, op.row0, op.key_start, op.key)
      highlight_desc(buf, op.row0, op.desc_start, op.desc)
    elseif op.kind == "footer" then
      add_hl(buf, op.row0, 2, #op.line, "SmartHighlightHelpFooterText")
      for _, pat in ipairs({ "<CR>", "j/k", " q ", " ? ", "<Esc>" }) do
        local s, e = op.line:find(pat, 1, true)
        if s then
          local trim = (pat == " q " or pat == " ? ")
          add_hl(buf, op.row0, trim and s or (s - 1), trim and (e - 1) or e, "SmartHighlightHelpFooterKey")
        end
      end
      local pos = 1
      while true do
        local s, e = op.line:find("│", pos, true)
        if not s then break end
        add_hl(buf, op.row0, s - 1, e, "SmartHighlightHelpRule")
        pos = e + 1
      end
    end
  end

  vim.bo[buf].modifiable = false
  M._buf = buf

  local cols = vim.o.columns
  local rows = vim.o.lines - vim.o.cmdheight
  local width = math.min(98, math.max(84, math.floor(cols * 0.80)))
  local height = math.min(#lines + 1, math.max(18, math.floor(rows * 0.86)))

  M._win = vim.api.nvim_open_win(buf, true, {
    relative = "editor",
    width = width,
    height = height,
    row = math.floor((rows - height) / 2),
    col = math.floor((cols - width) / 2),
    style = "minimal",
    border = "rounded",
    title = " 󰸱 SuperHighlighter Help & Cheatsheet ",
    title_pos = "center",
  })
  vim.wo[M._win].cursorline = true

  if first_action_row then
    pcall(vim.api.nvim_win_set_cursor, M._win, { first_action_row, 0 })
  end

  local mopts = { buffer = buf, silent = true, nowait = true }
  vim.keymap.set("n", "q", M.close, mopts)
  vim.keymap.set("n", "?", M.close, mopts)
  vim.keymap.set("n", "<Esc>", M.close, mopts)
  vim.keymap.set("n", "<CR>", function()
    local row = vim.api.nvim_win_get_cursor(M._win)[1]
    local fn = M._line_actions[row]
    if fn then
      M.close()
      pcall(fn)
    end
  end, mopts)

  return M._win
end

function M.toggle()
  if M._win and vim.api.nvim_win_is_valid(M._win) then
    M.close()
    return nil
  end
  return M.open()
end

return M
