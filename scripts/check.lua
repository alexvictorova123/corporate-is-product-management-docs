-- Проверка проекта без сборки: все главы включены, рисунки на месте,
-- метки и источники существуют и используются.
local problems = {}
local function problem(text) problems[#problems + 1] = text end

local function read(path)
  local file = io.open(path, 'rb')
  if not file then problem('нет файла ' .. path) return '' end
  local text = file:read('a')
  file:close()
  return text
end

local config = read('pandoc.yaml')
local labels, uses, images = {}, {}, {}
local chapters = 0

for _, name in ipairs(pandoc.system.list_directory('docs')) do
  if name:match('%.md$') then
    chapters = chapters + 1
    if not config:find('docs/' .. name, 1, true) then problem('глава не включена в pandoc.yaml: ' .. name) end
    local text = read('docs/' .. name)
    for id in text:gmatch('{#(%a+:[%w%-]+)') do
      if labels[id] then problem('метка повторяется: ' .. id) end
      labels[id] = name
    end
    for id in text:gmatch('@([%a][%w:%-]*)') do uses[id] = name end
    for path in text:gmatch('!%[[^%]]*%]%(([^)]+)%)') do images[path] = name end
  end
end

for path in config:gmatch('docs/[%w%-]+%.md') do read(path) end

local sources = {}
for key in read('references.bib'):gmatch('@%a+{([%w%-]+),') do sources[key] = true end

for id, name in pairs(uses) do
  if not labels[id] and not sources[id] then problem(name .. ': ссылка на несуществующую метку @' .. id) end
end
for id, name in pairs(labels) do
  if (id:match('^fig:') or id:match('^tbl:')) and not uses[id] then problem(name .. ': нет ссылки в тексте на ' .. id) end
end
for key in pairs(sources) do
  if not uses[key] then problem('источник не используется в тексте: ' .. key) end
end
for path in pairs(images) do read(path) end

if #problems > 0 then
  table.sort(problems)
  io.stderr:write('Найдены ошибки:\n  ' .. table.concat(problems, '\n  ') .. '\n')
  os.exit(1)
end

local function size(t) local n = 0 for _ in pairs(t) do n = n + 1 end return n end
print(string.format('OK: chapters %d, images %d, labels %d, sources %d', chapters, size(images), size(labels), size(sources)))
