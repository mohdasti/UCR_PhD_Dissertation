-- table-list-entries.lua (runs at post-render, LaTeX only)
--
-- 1. A table float whose content is a bare Pandoc table is captioned by
--    Pandoc, which takes the List of Tables title from caption.short.
--    Quarto rebuilds such tables after pre-quarto (tbl-colwidths drops
--    caption.short), so the short title set by short-captions.lua as the
--    fig-scap attribute is copied into caption.short here.
--
-- 2. For a table float whose content is wrapped (e.g. R output in a div),
--    Quarto writes the longtable caption above the header in the \endhead
--    block and emits no \endfirsthead. The caption is then repeated on every
--    continuation page and each repeat adds another List of Tables entry.
--    This splits the head: the first page keeps the caption, and
--    continuation pages repeat it with an empty short caption
--    (\caption[]{...}), which adds no entry.

if not quarto.doc.is_format("latex") then
  return {}
end

local function latex_of(block)
  if block.t == "RawBlock" then
    return block.format:match("latex") and block.text or nil
  end
  return pandoc.write(pandoc.Pandoc({ block }), "latex")
end

-- Index just past the balanced group that opens at position i ("{" or "[").
local function group_end(s, i)
  local open = s:sub(i, i)
  local close = open == "{" and "}" or "]"
  local depth = 0
  for j = i, #s do
    local c = s:sub(j, j)
    if c == open then
      depth = depth + 1
    elseif c == close then
      depth = depth - 1
      if depth == 0 then
        return j + 1
      end
    end
  end
  return nil
end

-- "\caption[]{<long caption without its \label>}" from a rendered caption.
local function continued_caption(cap)
  local i = cap:find("\\caption", 1, true)
  if i == nil then
    return nil
  end
  i = i + #"\\caption"
  if cap:sub(i, i) == "[" then
    i = group_end(cap, i)
  end
  if i == nil or cap:sub(i, i) ~= "{" then
    return nil
  end
  local j = group_end(cap, i)
  if j == nil then
    return nil
  end
  local long = cap:sub(i, j - 1)
  long = long:gsub("{\\label{[^}]*}}", ""):gsub("\\label{[^}]*}", "")
  return "\\caption[]" .. long
end

return {
  {
    Table = function(tbl)
      local scap = tbl.attributes["fig-scap"]
      if scap == nil then
        return nil
      end
      tbl.attributes["fig-scap"] = nil
      if tbl.caption.short == nil or #tbl.caption.short == 0 then
        local blocks = pandoc.read(scap, "markdown").blocks
        tbl.caption.short = blocks[1] and blocks[1].content or pandoc.Inlines({})
      end
      return tbl
    end,
    Blocks = function(blocks)
      local changed = false
      for i, block in ipairs(blocks) do
        local text = block.t == "RawBlock" and block.format:match("latex") and block.text
        if text and text:find("\\endhead", 1, true) and not text:find("\\endfirsthead", 1, true) then
          for k = i - 1, math.max(1, i - 3), -1 do
            local cap = latex_of(blocks[k])
            if cap and cap:find("\\begin{longtable}", 1, true) then
              break
            end
            local cont = cap and continued_caption(cap)
            if cont then
              local s, e = text:find("\\endhead", 1, true)
              local head = text:sub(1, s - 1)
              block.text = head .. "\\endfirsthead\n" .. cont .. "\\tabularnewline\n"
                .. head:gsub("^%s+", "") .. "\\endhead" .. text:sub(e + 1)
              changed = true
              break
            end
          end
        end
      end
      if changed then
        return blocks
      end
    end,
  },
}
