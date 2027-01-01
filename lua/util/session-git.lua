local M = {}

---@class SessionSnapshot
---@field id integer
---@field ts integer
---@field lines string[]

---@class SessionHistory
---@field snapshots SessionSnapshot[]
---@field index integer

---@type table<string, SessionHistory>
M.histories = {}

local MAX_SNAPSHOTS = 100

local function get_display_path(buf)
  local name = vim.api.nvim_buf_get_name(buf)
  if name == "" then
    return "buf:" .. tostring(buf)
  end
  local rel = vim.fn.fnamemodify(name, ":.")
  return rel ~= "" and rel or name
end

local function get_key(buf)
  local name = vim.api.nvim_buf_get_name(buf)
  if name ~= "" then
    return vim.fn.fnamemodify(name, ":p")
  end
  return "buf:" .. tostring(buf)
end

local function ensure_history(key)
  if not M.histories[key] then
    M.histories[key] = { snapshots = {}, index = 0 }
  end
  return M.histories[key]
end

local function lines_equal(a, b)
  if #a ~= #b then
    return false
  end
  for i = 1, #a do
    if a[i] ~= b[i] then
      return false
    end
  end
  return true
end

local function to_text(lines)
  if #lines == 0 then
    return ""
  end
  return table.concat(lines, "\n") .. "\n"
end

local function diff_stats(diff_text)
  local added, removed = 0, 0
  for _, line in ipairs(vim.split(diff_text, "\n", { plain = true })) do
    if vim.startswith(line, "+") and not vim.startswith(line, "+++") then
      added = added + 1
    elseif vim.startswith(line, "-") and not vim.startswith(line, "---") then
      removed = removed + 1
    end
  end
  return added, removed
end

---@param prev_lines string[]
---@param next_lines string[]
---@param old_label string
---@param new_label string
---@return string[]
local function build_diff_lines(prev_lines, next_lines, old_label, new_label)
  local raw = vim.text.diff(to_text(prev_lines), to_text(next_lines), {
    result_type = "unified",
    ctxlen = 3,
    ignore_cr_at_eol = true,
  })

  if not raw or raw == "" then
    return { string.format("# %s (no line differences)", new_label) }
  end

  local lines = {
    "--- " .. old_label,
    "+++ " .. new_label,
  }

  for _, chunk in ipairs(vim.split(raw, "\n", { plain = true })) do
    for _, l in ipairs(vim.split(chunk, "\r", { plain = true })) do
      if l ~= "" then
        table.insert(lines, l)
      end
    end
  end

  return lines
end

local function render_diff_preview(ctx, item)
  local lines = item.preview_lines or {}
  local ok_diff, diff_preview = pcall(function()
    return require("snacks.picker.preview").diff
  end)

  if ok_diff and type(diff_preview) == "function" then
    item.diff = table.concat(lines, "\n") .. "\n"
    local ok = pcall(diff_preview, ctx)
    if ok then
      return true
    end
  end

  ctx.preview:set_lines(lines)
  local pbuf = ctx.preview.buf
  if pbuf and vim.api.nvim_buf_is_valid(pbuf) then
    vim.bo[pbuf].filetype = "diff"
    if ctx.preview.win and vim.api.nvim_win_is_valid(ctx.preview.win) then
      vim.wo[ctx.preview.win].wrap = false
      vim.wo[ctx.preview.win].number = false
      vim.wo[ctx.preview.win].relativenumber = false
    end
  end
  return true
end

function M.record(buf)
  buf = buf or vim.api.nvim_get_current_buf()
  if not vim.api.nvim_buf_is_valid(buf) or vim.bo[buf].buftype ~= "" then
    return
  end

  local key = get_key(buf)
  local hist = ensure_history(key)
  local lines = vim.api.nvim_buf_get_lines(buf, 0, -1, false)

  local current = hist.snapshots[hist.index]
  if current and lines_equal(current.lines, lines) then
    return
  end

  if hist.index < #hist.snapshots then
    for i = #hist.snapshots, hist.index + 1, -1 do
      table.remove(hist.snapshots, i)
    end
  end

  local next_id = (#hist.snapshots > 0 and hist.snapshots[#hist.snapshots].id + 1) or 1
  table.insert(hist.snapshots, {
    id = next_id,
    ts = vim.uv.now(),
    lines = lines,
  })

  if #hist.snapshots > MAX_SNAPSHOTS then
    table.remove(hist.snapshots, 1)
  end

  hist.index = #hist.snapshots
end

function M.apply(buf, target_index)
  if not buf or buf == 0 then
    buf = vim.api.nvim_get_current_buf()
  end
  local key = get_key(buf)
  local hist = M.histories[key]
  if not hist or #hist.snapshots == 0 then
    vim.notify("No session VCS snapshots for this buffer", vim.log.levels.WARN)
    return
  end

  target_index = math.max(1, math.min(target_index, #hist.snapshots))
  local snap = hist.snapshots[target_index]
  hist.index = target_index

  vim.api.nvim_buf_set_lines(buf, 0, -1, false, vim.deepcopy(snap.lines))
  vim.notify(string.format("Restored snapshot #%d (%d/%d)", snap.id, hist.index, #hist.snapshots), vim.log.levels.INFO)
end

function M.prev(buf)
  if not buf or buf == 0 then
    buf = vim.api.nvim_get_current_buf()
  end
  local hist = M.histories[get_key(buf)]
  if not hist or hist.index <= 1 then
    vim.notify("At oldest session snapshot", vim.log.levels.INFO)
    return
  end
  M.apply(buf, hist.index - 1)
end

function M.next(buf)
  if not buf or buf == 0 then
    buf = vim.api.nvim_get_current_buf()
  end
  local hist = M.histories[get_key(buf)]
  if not hist or hist.index >= #hist.snapshots then
    vim.notify("At latest session snapshot", vim.log.levels.INFO)
    return
  end
  M.apply(buf, hist.index + 1)
end

---@param buf? integer
---@param opts? { compare_mode?: "prev" | "buffer" }
function M.picker(buf, opts)
  if not buf or buf == 0 then
    buf = vim.api.nvim_get_current_buf()
  end
  opts = opts or {}
  local key = get_key(buf)
  local hist = M.histories[key]
  if not hist or #hist.snapshots == 0 then
    vim.notify("No session VCS snapshots", vim.log.levels.INFO)
    return
  end

  if not (package.loaded.snacks or pcall(require, "snacks")) then
    vim.notify("snacks.nvim is not available", vim.log.levels.WARN)
    return
  end

  local live_lines = vim.api.nvim_buf_get_lines(buf, 0, -1, false)
  local compare_mode = opts.compare_mode or "prev"
  local items = {}

  -- Newest first makes traversal feel natural; keep `snap_index` for linear apply
  for i = #hist.snapshots, 1, -1 do
    local snap = hist.snapshots[i]
    local prev_lines = (i > 1 and hist.snapshots[i - 1].lines) or {}
    local time_str = os.date("%H:%M:%S", math.floor(snap.ts / 1000))
    local marker = (i == hist.index) and "*" or " "
    local raw_prev = vim.text.diff(to_text(prev_lines), to_text(snap.lines), {
      result_type = "unified",
      ctxlen = 0,
      ignore_cr_at_eol = true,
    }) or ""
    local added, removed = diff_stats(raw_prev)

    local display_path = get_display_path(buf)
    local prev_time = (i > 1 and os.date("%H:%M:%S", math.floor(hist.snapshots[i - 1].ts / 1000))) or "initial"
    local snap_label = string.format("%s (%s)", display_path, time_str)
    local prev_label = string.format("%s (%s)", display_path, prev_time)

    local preview_lines
    if compare_mode == "buffer" then
      preview_lines = build_diff_lines(snap.lines, live_lines, snap_label, display_path .. " (current)")
    else
      preview_lines = build_diff_lines(prev_lines, snap.lines, prev_label, snap_label)
    end

    local diff_text = table.concat(preview_lines, "\n")

    table.insert(items, {
      text = string.format("#%d %s %dL +%d -%d", snap.id, time_str, #snap.lines, added, removed),
      snap_index = i,
      snap = snap,
      marker = marker,
      time_str = time_str,
      added = added,
      removed = removed,
      preview_lines = preview_lines,
      diff_text = diff_text,
    })
  end

  Snacks.picker({
    title = "Session VCS",
    items = items,
    layout = {
      layout = {
        box = "horizontal",
        width = 0.92,
        height = 0.85,
        {
          box = "vertical",
          width = 0.32,
          { win = "input", height = 1, border = "rounded" },
          { win = "list", border = "rounded" },
        },
        { win = "preview", title = "Diff", border = "rounded", width = 0.68 },
      },
    },
    format = function(item)
      return {
        { item.marker, item.marker == "*" and "DiagnosticInfo" or "Comment" },
        { " " },
        { string.format("#%d", item.snap.id), "Number" },
        { " " },
        { item.time_str, "Comment" },
        { " " },
        { string.format("+%d", item.added), "DiffAdd" },
        { " " },
        { string.format("-%d", item.removed), "DiffDelete" },
      }
    end,
    preview = function(ctx)
      local item = ctx.item
      if not item then
        return false
      end
      return render_diff_preview(ctx, item)
    end,
    confirm = function(picker, item)
      picker:close()
      if item then
        M.apply(buf, item.snap_index)
      end
    end,
  })
end

function M.list(buf)
  M.picker(buf, { compare_mode = "prev" })
end

function M.clear_all()
  M.histories = {}
end

return M
