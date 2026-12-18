-- Фильтр Pandoc: нумерация и перекрёстные ссылки, титульный лист.
--
-- Метки в Markdown:
--   рисунок   ![Подпись](images/x.png){#fig:x}     ссылка @fig:x
--   таблица   : Подпись {#tbl:x}                   ссылка @tbl:x
--   формула   $$ ... $$ {#eq:x}                    ссылка @eq:x
--   раздел    # Заголовок {#sec:x}                 ссылка @sec:x
--
-- Фильтр сам считает номера и подставляет их вместо ссылок.
-- Если метки не существует, сборка останавливается с ошибкой.

local numbers = {}
local counts = { fig = 0, tbl = 0, eq = 0 }
local is_latex = FORMAT:match('latex') ~= nil
local is_docx = FORMAT:match('docx') ~= nil

local function kind_of(id)
  local kind = id:match('^(%a+):')
  if kind == 'fig' or kind == 'tbl' or kind == 'eq' or kind == 'sec' then
    return kind
  end
end

local function register(id, number)
  if numbers[id] then
    error('Метка повторяется: ' .. id)
  end
  numbers[id] = number
end

local function next_number(kind, id)
  counts[kind] = counts[kind] + 1
  local number = tostring(counts[kind])
  if id ~= '' then register(id, number) end
  return number
end

-- Добавляет «Рисунок 1 – » или «Таблица 1 – » перед подписью.
local function label_caption(caption, word, number)
  local prefix = pandoc.Inlines { pandoc.Str(word .. '\u{00A0}' .. number .. ' –'), pandoc.Space() }
  local first = caption.long[1]
  if first then
    first.content = prefix .. first.content
  else
    caption.long = pandoc.Blocks { pandoc.Plain(prefix) }
  end
  return caption
end

-- Заголовки: номера 1, 1.1 и буква приложения.
local contents = {}
local levels = { 0, 0, 0 }
local function levels_shown(h) return not h.classes:includes('unnumbered') end

local function number_header(h)
  local number = h.attributes.number
  h.attributes.number = nil
  if not number and not h.classes:includes('unnumbered') then
    levels[h.level] = levels[h.level] + 1
    for i = h.level + 1, #levels do levels[i] = 0 end
    number = table.concat(levels, '.', 1, h.level)
  end
  if kind_of(h.identifier) then register(h.identifier, number or '') end
  if h.level <= 2 then
    local text = pandoc.utils.stringify(h.content)
    if levels_shown(h) then text = number .. ' ' .. text end
    contents[#contents + 1] = { level = h.level, text = text }
  end
  return h
end

local function number_figure(fig)
  fig.caption = label_caption(fig.caption, 'Рисунок', next_number('fig', fig.identifier))
  return fig
end

local function map_cells(rows, change)
  return pandoc.List(rows):map(function(row)
    row.cells = pandoc.List(row.cells):map(function(cell)
      cell.contents = pandoc.Blocks { change(pandoc.utils.blocks_to_inlines(cell.contents)) }
      return cell
    end)
    return row
  end)
end

-- Шапка таблицы выделяется. В Word у ячеек свои стили:
-- «Table Head» для шапки, «Table Text» для остальных строк.
local function style_cells(tbl)
  local function word_style(name)
    return function(text) return pandoc.Div({ pandoc.Para(text) }, { ['custom-style'] = name }) end
  end
  local function bold(text) return pandoc.Plain { pandoc.Strong(text) } end

  local head = tbl.head
  head.rows = map_cells(head.rows, is_docx and word_style('Table Head') or bold)
  tbl.head = head
  if is_docx then
    tbl.bodies = pandoc.List(tbl.bodies):map(function(body)
      body.body = map_cells(body.body, word_style('Table Text'))
      return body
    end)
  end
  return tbl
end

local function number_table(tbl)
  tbl.caption = label_caption(tbl.caption, 'Таблица', next_number('tbl', tbl.identifier))
  if is_docx or is_latex then tbl = style_cells(tbl) end
  return tbl
end

-- Формула: абзац из $$...$$ и метки {#eq:x}.
local function number_equation(p)
  local math = p.content[1]
  local last = p.content[#p.content]
  if not math or math.t ~= 'Math' or math.mathtype ~= 'DisplayMath' then return nil end
  local id = last.t == 'Str' and last.text:match('^{#(eq:[%w%-]+)}$')
  if not id then return nil end
  local number = next_number('eq', id)
  local body = math.text:gsub('^%s+', ''):gsub('%s+$', '')
  if is_latex then
    return pandoc.Para { pandoc.Span({ pandoc.Math('DisplayMath', body .. ' \\tag{' .. number .. '}') }, { id = id }) }
  end
  local numbered = body .. ' \\qquad (' .. number .. ')'
  return pandoc.Para { pandoc.Span({ pandoc.Math('DisplayMath', numbered) }, { id = id }) }
end

-- Ссылка @fig:x превращается в номер. Ссылки на литературу не трогаем.
local function resolve(cite)
  local id = cite.citations[1].id
  if not kind_of(id) then return nil end
  local number = numbers[id]
  if not number or number == '' then
    error('Ссылка на несуществующую метку: @' .. id)
  end
  return pandoc.Link(number, '#' .. id)
end

-- Титульный лист: блок {#title-page} переносится перед оглавлением.
local function style_title(div)
  local out = pandoc.Blocks {}
  local classes = div.classes
  if is_latex then
    local env = classes:includes('right') and 'flushright' or 'center'
    if classes:includes('big') or classes:includes('bottom') or classes:includes('right') then
      out:insert(pandoc.RawBlock('latex', '\\vfill'))
    end
    out:insert(pandoc.RawBlock('latex', '\\begin{' .. env .. '}' .. (classes:includes('big') and '\\large' or '')))
    out:extend(div.content)
    out:insert(pandoc.RawBlock('latex', '\\end{' .. env .. '}'))
    return out
  end
  local style = 'Title Page'
  if classes:includes('right') then style = 'Title Page Right' end
  if classes:includes('big') then style = 'Title Page Big' end
  if classes:includes('bottom') then style = 'Title Page Bottom' end
  div.attributes['custom-style'] = style
  return div
end

local function build_title(doc)
  local body = pandoc.Blocks {}
  local title
  for _, block in ipairs(doc.blocks) do
    if block.t == 'Div' and block.identifier == 'title-page' then title = block else body:insert(block) end
  end
  if not title then return doc end

  local front = pandoc.Blocks {}
  for _, block in ipairs(title.content) do
    if block.t == 'Figure' or block.t == 'Para' then
      local image = pandoc.Blocks { pandoc.Para(pandoc.utils.blocks_to_inlines { block }) }
      if block.t == 'Figure' then image = pandoc.Blocks { pandoc.Para(block.content[1].content) } end
      block = pandoc.Div(image, { class = 'center' })
    end
    local styled = block.t == 'Div' and style_title(block) or block
    if pandoc.utils.type(styled) == 'Blocks' then front:extend(styled) else front:insert(styled) end
  end

  if is_latex then
    front:insert(1, pandoc.RawBlock('latex', '\\begin{titlepage}\\singlespacing'))
    front:insert(pandoc.RawBlock('latex', '\\end{titlepage}\\setcounter{page}{2}'))
  elseif is_docx then
    front:insert(pandoc.RawBlock('openxml', '<w:p><w:r><w:br w:type="page"/></w:r></w:p>'))
  else
    front = pandoc.Blocks { pandoc.Div(front, { id = 'title-page' }) }
  end
  doc.meta['include-before'] = pandoc.MetaBlocks(front)
  doc.blocks = body
  return doc
end

-- Оглавление Word. Строки видны сразу в любой программе, а номера страниц
-- Word подставляет при обновлении поля (при открытии он сам это предлагает).
local function word_contents(title)
  local function run(xml) return '<w:r>' .. xml .. '</w:r>' end
  local function field(kind, extra) return run('<w:fldChar w:fldCharType="' .. kind .. '"' .. (extra or '') .. '/>') end
  local function escape(text) return (text:gsub('&', '&amp;'):gsub('<', '&lt;'):gsub('>', '&gt;')) end
  local out = { '<w:p><w:pPr><w:pStyle w:val="TOCHeading"/></w:pPr>' .. run('<w:t>' .. escape(title) .. '</w:t>') .. '</w:p>' }
  for i, item in ipairs(contents) do
    local open = i == 1 and field('begin', ' w:dirty="true"')
      .. run('<w:instrText xml:space="preserve"> TOC \\o "1-2" \\h \\z \\u </w:instrText>') .. field('separate') or ''
    local close = i == #contents and field('end') or ''
    out[#out + 1] = '<w:p><w:pPr><w:pStyle w:val="TOC' .. item.level .. '"/></w:pPr>' .. open
      .. run('<w:t xml:space="preserve">' .. escape(item.text) .. '</w:t>') .. close .. '</w:p>'
  end
  return pandoc.RawBlock('openxml', table.concat(out))
end

function Pandoc(doc)
  doc = build_title(doc)
  doc.blocks = doc.blocks:walk {
    traverse = 'topdown',
    Header = number_header,
    Figure = number_figure,
    Table = number_table,
    Para = number_equation,
  }
  doc.blocks = doc.blocks:walk { Cite = resolve }
  if is_docx then
    local front = pandoc.Blocks(doc.meta['include-before'] or {})
    front:insert(word_contents(pandoc.utils.stringify(doc.meta['toc-title'])))
    doc.meta['include-before'] = pandoc.MetaBlocks(front)
  end
  return doc
end
