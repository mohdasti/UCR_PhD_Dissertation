-- short-captions.lua (runs at pre-quarto, before crossref)
--
-- Gives every figure and table float a short title for the List of Figures
-- and List of Tables: the caption up to and including its first
-- sentence-ending period. Periods inside parentheses or brackets, inside
-- numbers ("0.5"), and in abbreviations ("e.g.", "et al.") do not end a
-- sentence. An explicit fig-scap or tbl-scap always wins.
--
-- Quarto reads the LaTeX short caption from the fig-scap attribute for
-- figures and tables alike (it has no tbl-scap), so the result is stored
-- there. A float whose content is a bare Pandoc table is captioned by Pandoc
-- instead; table-list-entries.lua copies fig-scap into caption.short after
-- Quarto has finished rebuilding such tables (tbl-colwidths drops it).

local ABBREVIATIONS = {
  ["e.g."] = true, ["i.e."] = true, ["al."] = true, ["vs."] = true,
  ["cf."] = true, ["Fig."] = true, ["Figs."] = true, ["Eq."] = true,
  ["No."] = true, ["approx."] = true, ["ca."] = true, ["etc."] = true,
}

local REF_NAMES = { fig = "Figure", tbl = "Table", sec = "Section" }

local function is_break(el)
  return el == nil or el.t == "Space" or el.t == "SoftBreak" or el.t == "LineBreak"
end

local function ends_sentence(word, next_el)
  if not is_break(next_el) then
    return false
  end
  if ABBREVIATIONS[word] then
    return false
  end
  -- initials ("A.") and dotted abbreviations ("U.S.")
  if word:match("^%u%.$") or word:match("^%a%.%a%.$") then
    return false
  end
  return true
end

local function paren_delta(text)
  local d = 0
  for c in text:gmatch("[%(%)%[%]]") do
    d = d + ((c == "(" or c == "[") and 1 or -1)
  end
  return d
end

-- Inlines up to and including the first sentence-ending period, or nil if
-- the caption has no such period (it is then its own short title).
local function first_sentence(inlines)
  local depth = 0
  for i, el in ipairs(inlines) do
    if el.t == "Str" then
      local s = el.text
      for j = 1, #s do
        local c = s:sub(j, j)
        if c == "(" or c == "[" then
          depth = depth + 1
        elseif c == ")" or c == "]" then
          depth = math.max(0, depth - 1)
        elseif c == "." and depth == 0 and j == #s and ends_sentence(s, inlines[i + 1]) then
          local out = pandoc.Inlines({})
          for k = 1, i - 1 do
            out:insert(inlines[k])
          end
          out:insert(pandoc.Str(s))
          return out
        end
      end
    elseif el.t ~= "Math" and el.t ~= "Code" and el.t ~= "RawInline" then
      depth = math.max(0, depth + paren_delta(pandoc.utils.stringify(el)))
    end
  end
  return nil
end

-- Cross-references are resolved after this filter runs, and the short title
-- is re-read from markdown at render time, so write them as LaTeX refs.
local function latex_refs(inlines)
  return inlines:walk({
    Cite = function(cite)
      local id = cite.citations[1].id
      local kind = id:match("^(%a+)%-")
      if #cite.citations == 1 and REF_NAMES[kind] then
        return pandoc.RawInline("latex", REF_NAMES[kind] .. "~\\ref{" .. id .. "}")
      end
    end,
  })
end

local function to_markdown(inlines)
  local doc = pandoc.Pandoc({ pandoc.Plain(inlines) })
  local md = pandoc.write(doc, "markdown", { wrap_text = "wrap-none" })
  return (md:gsub("%s+$", ""))
end

local function caption_inlines(float)
  local cap = float.caption_long
  if cap == nil then
    return nil
  end
  if cap.content ~= nil then
    return pandoc.Inlines(cap.content)
  end
  return pandoc.Inlines(cap)
end

return {
  {
    FloatRefTarget = function(float)
      local kind = float.identifier:match("^(%a+)%-")
      if kind ~= "fig" and kind ~= "tbl" then
        return nil
      end
      local attrs = float.attributes
      local scap = attrs["fig-scap"]
      if kind == "tbl" and attrs["tbl-scap"] then
        scap = attrs["tbl-scap"]
        attrs["tbl-scap"] = nil
      end
      if scap == nil then
        local inlines = caption_inlines(float)
        local short = inlines and first_sentence(inlines)
        if short == nil then
          return nil
        end
        scap = to_markdown(latex_refs(short))
      end
      attrs["fig-scap"] = scap
      float.attributes = attrs
      return float
    end,
  },
}
