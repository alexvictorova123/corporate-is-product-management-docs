-- Удаляет собранные файлы из output/. Работает одинаково во всех ОС.
for _, name in ipairs(pandoc.system.list_directory('output')) do
  if name:match('%.pdf$') or name:match('%.docx$') or name:match('%.html$') then
    local ok, err = os.remove('output/' .. name)
    if not ok then
      io.stderr:write('Не удалось удалить ' .. name .. '. Закройте файл и повторите. ' .. tostring(err) .. '\n')
      os.exit(1)
    end
    print('deleted: output/' .. name)
  end
end
