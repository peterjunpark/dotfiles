.DEFAULT_GOAL := test

UV_RUN := uv run --with fonttools==4.69.1
TTF_DIR ?= unifont-ttf
BDF_DIR ?= unifont-variants
FONT_DIR ?= $(HOME)/.local/share/fonts/unifont-variants
BOLD_PIXELS ?= 1
SHEAR ?= 3

.PHONY: test test-bdf check-source ttf bdf install

test:
	$(UV_RUN) python -m unittest -v \
		test_unifont_variants.py test_unifont_ttf.py

test-bdf:
	python3 -m unittest -v test_unifont_variants.py

check-source:
	@if [ -z "$(SOURCE)" ]; then \
		printf 'Error: SOURCE must be specified for TTF or BDF generation.\n' >&2; \
		printf 'Example: make ttf SOURCE=/path/to/font.bdf.gz\n' >&2; \
		exit 1; \
	fi
	@test -f "$(SOURCE)" || { \
		printf 'Error: source BDF not found: %s\n' "$(SOURCE)" >&2; \
		printf 'Use SOURCE=/path/to/font.bdf or SOURCE=/path/to/font.bdf.gz\n' >&2; \
		exit 1; \
	}

ttf: check-source
	$(UV_RUN) python unifont_ttf.py "$(SOURCE)" \
		--output-dir "$(TTF_DIR)" \
		--bold-pixels "$(BOLD_PIXELS)" --shear "$(SHEAR)" --force

bdf: check-source
	python3 unifont_variants.py "$(SOURCE)" \
		--output-dir "$(BDF_DIR)" --bold-pixels "$(BOLD_PIXELS)" \
		--shear "$(SHEAR)" --preview --force

install:
	mkdir -p "$(FONT_DIR)"
	cp "$(TTF_DIR)"/*.ttf "$(FONT_DIR)/"
	fc-cache -f "$(HOME)/.local/share/fonts"
