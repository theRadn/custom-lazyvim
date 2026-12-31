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

---@param prev_lines string[]
---@param next_lines string[]
---@param label string
---@return string
local function make_diff(prev_lines, next_lines, label)
  local diff = vim.diff(to_text(prev_lines), to_text(next_lines), {
    result_type = "unified",
    ctxlen = 3,
    ignore_cr_at_eol = true,
  })
  if not diff or diff == "" then
    return string.format("# %s\n(no line differences)\n", label)
  end
  return string.format("--- previous\n+++ %s\n%s", label, diff)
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
  buf = buf or vim.api.nvim_get_current_buf()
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
  buf = buf or vim.api.nvim_get_current_buf()
  local hist = M.histories[get_key(buf)]
  if not hist or hist.index <= 1 then
    vim.notify("At oldest session snapshot", vim.log.levels.INFO)
    return
  end
  M.apply(buf, hist.index - 1)
end

function M.next(buf)
  buf = buf or vim.api.nvim_get_current_buf()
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
  buf = buf or vim.api.nvim_get_current_buf()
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
  local items = {}

  -- Newest first makes traversal feel natural; keep `snap_index` for linear apply
  for i = #hist.snapshots, 1, -1 do
    local snap = hist.snapshots[i]
    local prev_lines = (i > 1 and hist.snapshots[i - 1].lines) or {}
    local time_str = os.date("%H:%M:%S", math.floor(snap.ts / 1000))
    local marker = (i == hist.index) and "*" or " "

    table.insert(items, {
      text = string.format("#%d %s %dL", snap.id, time_str, #snap.lines),
      snap_index = i,
      snap = snap,
      prev_lines = prev_lines,
      live_lines = live_lines,
      marker = marker,
      time_str = time_str,
    })
  end

  local compare_mode = opts.compare_mode or "prev"

  Snacks.picker({
    title = "Session VCS (linear)",
    items = items,
    layout = { preset = "default" },
    format = function(item)
      return {
        { item.marker, item.marker == "*" and "DiagnosticInfo" or "Comment" },
        { " " },
        { string.format("#%d", item.snap.id), "Number" },
        { " " },
        { item.time_str, "Comment" },
        { " " },
        { string.format("(%d lines)", #item.snap.lines), "NonText" },
      }
    end,
    preview = function(ctx)
      local item = ctx.item
      if not item then
        return false
      end

      local diff_text
      if compare_mode == "buffer" then
        diff_text = make_diff(item.snap.lines, item.live_lines, "current buffer")
      else
        local label = string.format("snapshot #%d (index %d/%d)", item.snap.id, item.snap_index, #hist.snapshots)
        diff_text = make_diff(item.prev_lines, item.snap.lines, label)
      end

      ctx.preview:set_lines(vim.split(diff_text, "\n", { plain = true }))
      if ctx.preview.buf and vim.api.nvim_buf_is_valid(ctx.preview.buf) then
        vim.bo[ctx.preview.buf].filetype = "diff"
      end
      return true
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
