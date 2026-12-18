# Сборка документации. Нужны Pandoc и XeLaTeX (XeLaTeX только для PDF).
# Команды одинаковы в Windows, macOS и Linux.

PANDOC ?= pandoc
NAME   := output/metodologiya-upravleniya-produktom-kis

COMMON := pandoc.yaml metadata.yaml references.bib scripts/document.lua \
          styles/gost-numeric.csl $(wildcard docs/*.md) $(wildcard images/*.png)

.PHONY: all pdf docx html check clean help

all: pdf docx html

pdf: $(NAME).pdf
docx: $(NAME).docx
html: $(NAME).html

$(NAME).pdf: $(COMMON) styles/preamble.tex
	$(PANDOC) --defaults=pandoc.yaml --pdf-engine=xelatex --include-in-header=styles/preamble.tex --output=$@

$(NAME).docx: $(COMMON) styles/reference.docx
	$(PANDOC) --defaults=pandoc.yaml --toc=false --reference-doc=styles/reference.docx --output=$@

$(NAME).html: $(COMMON) styles/site.css
	$(PANDOC) --defaults=pandoc.yaml --to=html5 --mathml --embed-resources --css=styles/site.css --output=$@

check:
	$(PANDOC) lua scripts/check.lua

clean:
	$(PANDOC) lua scripts/clean.lua

help:
	@echo make pdf    - PDF
	@echo make docx   - Word
	@echo make html   - web page
	@echo make all    - PDF, Word, web page
	@echo make check  - check files and references
	@echo make clean  - delete built files
