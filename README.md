# Методология управления продуктом КИС

Документация по дисциплине «Документирование и управление версиями программного обеспечения».
Арабаджийска А. В., ИКМО-03-25, РТУ МИРЭА.

Основа: отчёт о НИР «Исследование и разработка методологии управления продуктом корпоративных информационных систем» (2025 г.). Текст написан в Markdown, а PDF, DOCX и HTML собирает Pandoc.

## Сборка

Нужны Git, GNU Make, Pandoc 3.9 или новее и XeLaTeX (он нужен только для PDF).

```
make all      # PDF, DOCX и HTML в папке output
make pdf      # один формат, так же работают docx и html
make check    # проверка глав, рисунков и ссылок без сборки
make clean    # удалить собранные файлы
```

## Что где лежит

- `docs/` главы в Markdown
- `images/` схемы в PNG, исходники в `images/src`
- `references.bib` список литературы
- `metadata.yaml`, `pandoc.yaml` оформление документа и порядок глав
- `scripts/` фильтр для нумерации и ссылок, проверка, очистка
- `styles/` шаблон Word, настройки PDF и веб-страницы
- `output/` сюда попадает результат, в Git он не хранится

## Установка

Windows, в PowerShell:

```powershell
winget install --id Git.Git -e
winget install --id JohnMacFarlane.Pandoc -e
winget install --id ezwinports.make -e
winget install --id MiKTeX.MiKTeX -e
initexmf "--set-config-value=[MPM]AutoInstall=1"
```

После установки PowerShell нужно открыть заново. Первая сборка PDF долгая, потому что MiKTeX скачивает пакеты.

macOS:

```bash
brew install pandoc make
brew install --cask mactex-no-gui
```

Ubuntu и Debian:

```bash
sudo apt install make texlive-xetex texlive-latex-extra texlive-lang-cyrillic texlive-fonts-recommended lmodern fonts-liberation
```

Pandoc лучше взять со страницы [релизов](https://github.com/jgm/pandoc/releases), в репозитории дистрибутива он бывает старый.

## Заметки

- Рисунки, таблицы, формулы и разделы получают метки `{#fig:name}`, `{#tbl:name}`, `{#eq:name}`, `{#sec:name}`. В тексте на них ссылаются через `@fig:name` и так далее, источники указываются как `[@key]`. Номера ставятся при сборке.
- Если метки не существует, сборка остановится с ошибкой.
- Новую главу нужно добавить в `input-files` в `pandoc.yaml`.
- Word при открытии спросит про обновление полей. Нужно ответить «Да», тогда в оглавлении появятся номера страниц.
- При каждом push GitHub Actions собирает все три формата. Файлы лежат на странице запуска, раздел Artifacts.
