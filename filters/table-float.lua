-- table-float.lua (runs at post-render, after table-list-entries.lua; LaTeX only)
--
-- Quarto writes every Pandoc table as a longtable, which can break across
-- pages, and ignores tbl-pos. A table float that sets tbl-pos (e.g.
-- ::: {#tbl-x tbl-pos="t"}) is written instead as a tabular inside a table
-- environment at that position, so it cannot split.
--
-- Optional tbl-fontsize="footnotesize" (on the same div) sets the tabular
-- body smaller after \\caption so the caption stays at the usual size.
-- Only footnotesize is accepted (matches Chapter 4 / Appendix C dense tables).
--
-- Optional tbl-capskip="2pt" wraps caption + tabular in a group with
-- \\captionsetup{skip=...} to shrink the caption-to-table gap for that float only.
-- Optional tbl-floatsep="0pt" zeros float vertical skips and adds
-- \\enlargethispage{14pt} immediately before the table (this float only).

if not quarto.doc.is_format("latex") then
  return {}
end

local FONT_SIZES = {
  footnotesize = "\\footnotesize\\setlength{\\tabcolsep}{2.5pt}",
}

local function group_end(s, i)
  local depth = 0
  for j = i, #s do
    local c = s:sub(j, j)
    if c == "{" then
      depth = depth + 1
    elseif c == "}" then
      depth = depth - 1
      if depth == 0 then
        return j + 1
      end
    end
  end
  return nil
end

local function as_float(tex, pos, tbl_fontsize, tbl_capskip, tbl_floatsep)
  local b = tex:find("\\begin{longtable}[]", 1, true)
  if b == nil then
    return nil
  end
  local spec_start = b + #"\\begin{longtable}[]"
  local spec_end = group_end(tex, spec_start)
  local close = tex:find("\\end{longtable}", 1, true)
  if spec_end == nil or close == nil then
    return nil
  end
  local spec = tex:sub(spec_start, spec_end - 1)
  local body = tex:sub(spec_end, close - 1)

  local caption = ""
  local cap_end = body:find("\\tabularnewline", 1, true)
  local first_rule = body:find("\\toprule", 1, true)
  if cap_end and first_rule and cap_end < first_rule then
    caption = body:sub(1, cap_end - 1):gsub("^%s+", ""):gsub("%s+$", "")
    body = body:sub(cap_end + #"\\tabularnewline")
  end
  local head_end = body:find("\\endfirsthead", 1, true) or body:find("\\endhead", 1, true)
  local foot = body:find("\\endlastfoot", 1, true)
  if head_end == nil or foot == nil then
    return nil
  end
  local head = body:sub(1, head_end - 1):gsub("^%s+", "")
  local rows = body:sub(foot + #"\\endlastfoot"):gsub("^%s+", "")
  local body_size = FONT_SIZES[tbl_fontsize] or "\\small\\setlength{\\tabcolsep}{4pt}"
  local cap_setup = ""
  local cap_end = ""
  if tbl_capskip and tbl_capskip ~= "" then
    cap_setup = "\\begingroup\\captionsetup{skip=" .. tbl_capskip .. "}"
    cap_end = "\\endgroup"
  end
  local floatsep = ""
  local enlarge = ""
  if tbl_floatsep == "0pt" or tbl_floatsep == "0" then
    floatsep = "\\makeatletter\\setlength{\\textfloatsep}{0pt}\\setlength{\\intextsep}{0pt}\\setlength{\\@fptop}{0pt}\\makeatother"
    enlarge = "\\enlargethispage{14pt}"
  end
  return table.concat({
    enlarge,
    "\\begin{table}[" .. pos .. "]",
    "\\singlespacing",
    floatsep,
    cap_setup,
    caption,
    body_size,
    "\\begin{tabular}" .. spec,
    head .. rows .. "\\bottomrule\\noalign{}",
    "\\end{tabular}",
    cap_end,
    "\\end{table}",
  }, "\n")
end

local function convert_table(tbl, pos, tbl_fontsize, tbl_capskip, tbl_floatsep)
  local has_cite = false
  tbl:walk({ Cite = function() has_cite = true end })
  if has_cite then
    return nil
  end
  tbl.attributes["tbl-pos"] = nil
  tbl.attributes["tbl-fontsize"] = nil
  tbl.attributes["tbl-capskip"] = nil
  tbl.attributes["tbl-floatsep"] = nil
  local float = as_float(
    pandoc.write(pandoc.Pandoc({ tbl }), "latex"),
    pos,
    tbl_fontsize,
    tbl_capskip,
    tbl_floatsep
  )
  if float == nil then
    return nil
  end
  return pandoc.RawBlock("latex", float)
end

return {
  {
    FloatRefTarget = function(float)
      local pos = float.attributes["tbl-pos"]
      if pos == nil then
        return nil
      end
      local fs = float.attributes["tbl-fontsize"]
      local capskip = float.attributes["tbl-capskip"]
      local floatsep = float.attributes["tbl-floatsep"]
      float.attributes["tbl-pos"] = nil
      float.attributes["tbl-fontsize"] = nil
      float.attributes["tbl-capskip"] = nil
      float.attributes["tbl-floatsep"] = nil
      if float.content == nil or float.content.t ~= "Table" then
        return nil
      end
      local raw = convert_table(float.content, pos, fs, capskip, floatsep)
      if raw == nil then
        return nil
      end
      return raw
    end,
    Table = function(tbl)
      local pos = tbl.attributes["tbl-pos"]
      if pos == nil then
        return nil
      end
      return convert_table(
        tbl,
        pos,
        tbl.attributes["tbl-fontsize"],
        tbl.attributes["tbl-capskip"],
        tbl.attributes["tbl-floatsep"]
      )
    end,
  },
}