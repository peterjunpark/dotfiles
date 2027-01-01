# Synthetic Unifont variants

Two scripts transform [GNU Unifont](https://unifoundry.com/unifont/index.html):

- `unifont_ttf.py` creates scalable TrueType outlines for Kitty and desktop use.
- `unifont_variants.py` creates intermediate bitmap BDF variants using only the
  Python standard library.

## Quick start

| Target | Purpose |
| --- | --- |
| `make`, `make test` | Run the complete test suite. |
| `make test-bdf` | Run only the dependency-free BDF tests. |
| `make ttf` | Generate Regular, Bold, Italic, and Bold Italic TTFs. |
| `make bdf` | Generate the three BDF variants and an SVG preview. |
| `make install` | Copy the currently generated TTFs to the user font directory and refresh Fontconfig. |

The following variables can be overridden on the command line:

| Variable | Default | Purpose |
| --- | --- | --- |
| `SOURCE` | **Required; no default** | Input BDF or BDF.GZ file. |
| `TTF_DIR` | `unifont-ttf` | TrueType output directory. |
| `BDF_DIR` | `unifont-variants` | BDF and preview output directory. |
| `FONT_DIR` | `~/.local/share/fonts/unifont-variants` | Installation directory. |
| `BOLD_PIXELS` | `1` | Horizontal bold thickness in source pixels. |
| `SHEAR` | `3` | Total italic shear in source pixels. |

For example:

```sh
make ttf SOURCE=~/Downloads/unifont-18.0.02.bdf.gz \
  BOLD_PIXELS=1 SHEAR=4
```

## TrueType fonts (recommended)

TTF generation writes these files to `TTF_DIR`:

- `Unifont-Regular.ttf`
- `Unifont-Bold.ttf`
- `Unifont-Italic.ttf`
- `Unifont-BoldItalic.ttf`

These are real `glyf` outline fonts, not bitmap fonts wrapped in a TTF/OTB
container. Adjacent pixels are merged into non-overlapping rectangular contours
to reduce file sizes. All 57,086 Unicode mappings and advance widths match the
BDF source; each TTF also has a `.notdef` glyph. Fontconfig reports the files as
scalable outline fonts with dual-width monospace spacing.

The converter also accepts `--variants`, `--bold-pixels`, and `--shear` directly
when run without Make. Generation through Make uses `--force` and replaces the
corresponding generated files.

## Bitmap BDF files

BDF generation writes these files to `BDF_DIR`:

- `Unifont-Bold.bdf`
- `Unifont-Italic.bdf`
- `Unifont-BoldItalic.bdf`
- `preview.svg`

The BDF generator supports additional command-line options including `--gzip`,
`--variants`, and `--preview-text`. BDFs are useful as intermediate bitmap
files; Kitty requires the scalable TTF versions.

## Installation

After generating the TTFs:

```sh
make install
```

This copies `TTF_DIR/*.ttf` to `FONT_DIR` and refreshes the Fontconfig cache.
The install target does not regenerate the fonts first. Verify style selection
with:

```sh
fc-match 'Unifont:style=Bold'
fc-match 'Unifont:style=Italic'
```

A Kitty configuration using `font_family family="Unifont"` and `auto` for its
bold and italic faces should then select the generated styles automatically.
`kitten choose-fonts` can also verify that Kitty sees them.

## Tests and validation

```sh
make test
make test-bdf
```

To inspect generated TTF metadata directly:

```sh
fc-scan --format '%{family}: %{style}, outline=%{outline}, scalable=%{scalable}\n' \
  unifont-ttf/*.ttf
```

Dense glyphs can become muddy with synthetic boldening, and slanted glyphs can
overhang their original character cells. The 16-pixel source grid looks
cleanest at pixel-aligned sizes. These BDF-derived TTFs do not include the
official Unifont OTF's GSUB/GPOS shaping tables. Original copyright and license
information is retained in the generated fonts.
