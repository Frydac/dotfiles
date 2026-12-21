-- wav-info.yazi: preview WAV files with their duration (human-readable and in
-- samples) plus stream and file metadata, using soxi(1) from SoX.

local M = {}

local function trim(s)
  return (s:gsub("^%s+", ""):gsub("%s+$", ""))
end

local function row(label, value)
  return ui.Line { ui.Span(label):bold(), ui.Span("  " .. tostring(value)) }
end

-- Parse soxi's aligned "Key : value" lines into a map.
local function parse_soxi(text)
  local info = {}
  for line in text:gmatch("[^\r\n]+") do
    local k, v = line:match("^%s*(.-)%s*:%s*(.-)%s*$")
    if k and v and v ~= "" then
      info[trim(k)] = v
    end
  end
  return info
end

function M:peek(job)
  local lines = {
    ui.Line { ui.Span(job.file.name):bold() },
    ui.Line {},
  }

  local output, err = Command("soxi"):arg(tostring(job.file.url)):output()

  if not output then
    table.insert(lines, ui.Line("soxi could not be run: " .. tostring(err)))
  elseif not output.status.success then
    table.insert(lines, ui.Line("soxi could not read this file: " .. trim(output.stderr)))
  else
    local info = parse_soxi(output.stdout)

    -- Duration looks like: 00:00:01.00 = 48000 samples ~ 75 CDDA sectors
    local duration, samples = (info["Duration"] or ""):match("^(.-)%s*=%s*(%d+)%s*samples")
    if duration then
      table.insert(lines, row("Duration", duration))
      table.insert(lines, row("Samples", samples))
    elseif info["Duration"] then
      table.insert(lines, row("Duration", info["Duration"]))
    end

    if info["Sample Rate"] then
      table.insert(lines, row("Sample Rate", info["Sample Rate"] .. " Hz"))
    end
    if info["Channels"] then
      table.insert(lines, row("Channels", info["Channels"]))
    end
    if info["Precision"] then
      table.insert(lines, row("Bit Depth", info["Precision"]))
    end
    if info["Sample Encoding"] then
      table.insert(lines, row("Encoding", info["Sample Encoding"]))
    end
    if info["Bit Rate"] then
      table.insert(lines, row("Bit Rate", info["Bit Rate"]))
    end
  end

  local cha = job.file.cha
  if cha.len then
    table.insert(lines, row("File Size", cha.len .. " bytes"))
  end
  local mtime = cha.mtime and tonumber(cha.mtime)
  if mtime and os and os.date then
    mtime = math.floor(mtime)
    if mtime > 100000000000 then mtime = math.floor(mtime / 1000) end -- milliseconds
    local ok, formatted = pcall(os.date, "%Y-%m-%d %H:%M", mtime)
    if ok then
      table.insert(lines, row("Modified", formatted))
    end
  end

  local text = ui.Text(lines):area(job.area):wrap(ui.Wrap.YES)
  ya.preview_widget(job, { text })
end

return M
