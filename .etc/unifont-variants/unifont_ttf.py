#!/usr/bin/env python3
"""Convert Unifont BDF bitmaps to scalable TrueType outline fonts.

Each transformed bitmap is decomposed into non-overlapping rectangles and
stored as actual TrueType contours, not as an embedded bitmap font.

FontTools is required. One way to run it without installing system packages is:
    uv run --with fonttools python unifont_ttf.py INPUT.bdf.gz
"""

from __future__ import annotations

import argparse
import math
import os
from dataclasses import dataclass
from pathlib import Path
from typing import Iterator, Sequence

try:
    from fontTools.fontBuilder import FontBuilder
    from fontTools.pens.ttGlyphPen import TTGlyphPen
    from fontTools.ttLib.tables._g_l_y_f import Glyph as TrueTypeGlyph
except ImportError as error:  # pragma: no cover - exercised without the dependency
    raise SystemExit(
        "FontTools is required. Run: uv run --with fonttools python unifont_ttf.py ..."
    ) from error

from unifont_variants import (
    VARIANTS,
    BdfError,
    Glyph as BitmapGlyph,
    Variant,
    expected_glyph_count,
    iter_glyphs,
    nonnegative_integer,
    open_bdf,
    property_value,
    read_header,
)


TTF_VARIANTS = {
    "regular": Variant("regular", "Regular", bold=False, italic=False),
    **VARIANTS,
}
UNITS_PER_EM = 1024
UNIFONT_PIXEL_SIZE = 16


@dataclass
class Outline:
    glyph: TrueTypeGlyph
    left_side_bearing: int
    contour_count: int


def horizontal_runs(glyph: BitmapGlyph, row: int) -> list[tuple[int, int]]:
    """Return contiguous pixels as half-open (left, right) x ranges."""
    runs = []
    start = None
    for column in range(glyph.box.width):
        mask = 1 << (glyph.box.width - column - 1)
        if row & mask:
            if start is None:
                start = column
        elif start is not None:
            runs.append((glyph.box.left + start, glyph.box.left + column))
            start = None
    if start is not None:
        runs.append((glyph.box.left + start, glyph.box.right))
    return runs


def bitmap_rectangles(glyph: BitmapGlyph) -> Iterator[tuple[int, int, int, int]]:
    """Yield non-overlapping (left, bottom, right, top) pixel rectangles.

    Horizontal runs are merged vertically when identical runs occur on adjacent
    rows. This substantially reduces contour and point counts for vertical stems
    and solid blocks without changing any pixels.
    """
    # A run maps to the topmost row index on which it is still active.
    active: dict[tuple[int, int], int] = {}
    for row_index in range(glyph.box.height + 1):
        current_runs = (
            horizontal_runs(glyph, glyph.rows[row_index])
            if row_index < glyph.box.height
            else []
        )
        current = set(current_runs)
        for run, start_row in list(active.items()):
            if run not in current:
                left, right = run
                yield (
                    left,
                    glyph.box.top - row_index,
                    right,
                    glyph.box.top - start_row,
                )
                del active[run]
        for run in current_runs:
            if run not in active:
                active[run] = row_index


def make_outline(glyph: BitmapGlyph, scale: int) -> Outline:
    pen = TTGlyphPen(None)
    left_side_bearing = None
    contour_count = 0
    for left, bottom, right, top in bitmap_rectangles(glyph):
        # Clockwise outer contours, in font units, with no curves.
        pen.moveTo((left * scale, bottom * scale))
        pen.lineTo((left * scale, top * scale))
        pen.lineTo((right * scale, top * scale))
        pen.lineTo((right * scale, bottom * scale))
        pen.closePath()
        contour_count += 1
        if left_side_bearing is None or left < left_side_bearing:
            left_side_bearing = left
    return Outline(
        pen.glyph(),
        (left_side_bearing or 0) * scale,
        contour_count,
    )


def glyph_name(codepoint: int) -> str:
    if codepoint <= 0xFFFF:
        return f"uni{codepoint:04X}"
    return f"u{codepoint:06X}"


def header_integer(header: Sequence[str], name: str, default: int) -> int:
    value = property_value(header, name)
    return int(value) if value is not None else default


def display_style(variant: Variant) -> str:
    return "Bold Italic" if variant.key == "bold-italic" else variant.style


def style_flags(variant: Variant) -> tuple[int, int]:
    mac_style = (1 if variant.bold else 0) | (2 if variant.italic else 0)
    # USE_TYPO_METRICS and WWS are set for every face. REGULAR is set only when
    # neither BOLD nor ITALIC applies, as required by the OpenType specification.
    fs_selection = (1 << 7) | (1 << 8)
    if variant.bold:
        fs_selection |= 1 << 5
    if variant.italic:
        fs_selection |= 1 << 0
    if not variant.bold and not variant.italic:
        fs_selection |= 1 << 6
    return mac_style, fs_selection


def name_strings(
    header: Sequence[str], variant: Variant, source_path: Path
) -> dict[str, str]:
    family = property_value(header, "FAMILY_NAME") or "Unifont"
    version = property_value(header, "FONT_VERSION") or "1.0"
    style = display_style(variant)
    full_name = f"{family} {style}"
    ps_name = f"{family}-{variant.style}"
    copyright_text = property_value(header, "COPYRIGHT") or ""
    return {
        "copyright": copyright_text,
        "familyName": family,
        "styleName": style,
        "uniqueFontIdentifier": f"GNU {full_name} {version} synthetic TTF",
        "fullName": full_name,
        "version": f"Version {version}",
        "psName": ps_name,
        "manufacturer": "GNU",
        "vendorURL": "https://unifoundry.com/",
        "description": (
            f"Scalable TrueType outline conversion of {source_path.name}; "
            f"synthetic {style.lower()} face generated from Unifont bitmaps."
        ),
        "licenseDescription": (
            "Dual license: SIL Open Font License version 1.1, and GNU GPL "
            "version 2 or later with the GNU Font Embedding Exception."
        ),
        "licenseInfoURL": "https://gnu.org/licenses/gpl.html, https://scripts.sil.org/OFL",
        "typographicFamily": family,
        "typographicSubfamily": style,
        "wwsFamilyName": family,
        "wwsSubfamilyName": style,
    }


def build_ttf(
    source_path: Path,
    output_path: Path,
    variant: Variant,
    bold_pixels: int = 1,
    shear: int = 3,
) -> tuple[int, int]:
    bold = bold_pixels if variant.bold else 0
    slant = shear if variant.italic else 0
    glyphs: dict[str, TrueTypeGlyph] = {}
    metrics: dict[str, tuple[int, int]] = {}
    cmap: dict[int, str] = {}
    glyph_order = [".notdef"]
    notdef_source = None
    contour_count = 0

    with open_bdf(source_path) as source:
        header = read_header(source)
        pixel_size = header_integer(header, "PIXEL_SIZE", UNIFONT_PIXEL_SIZE)
        if UNITS_PER_EM % pixel_size:
            raise BdfError(
                f"{UNITS_PER_EM} units/em is not divisible by pixel size {pixel_size}"
            )
        scale = UNITS_PER_EM // pixel_size

        # Start with an empty .notdef; U+FFFD replaces it below when available.
        glyphs[".notdef"] = TTGlyphPen(None).glyph()
        metrics[".notdef"] = (UNITS_PER_EM, 0)
        count = 0
        for source_glyph in iter_glyphs(source):
            count += 1
            codepoint = source_glyph.encoding
            if not 0 <= codepoint <= 0x10FFFF:
                raise BdfError(f"Unsupported Unicode encoding: {codepoint}")
            if codepoint in cmap:
                raise BdfError(f"Duplicate Unicode encoding: U+{codepoint:04X}")
            transformed = source_glyph.transform(bold, slant)
            name = glyph_name(codepoint)
            outline = make_outline(transformed, scale)
            glyphs[name] = outline.glyph
            metrics[name] = (
                source_glyph.advance_width * scale,
                outline.left_side_bearing,
            )
            cmap[codepoint] = name
            glyph_order.append(name)
            contour_count += outline.contour_count
            if codepoint == 0xFFFD:
                notdef_source = source_glyph

        if count != expected_glyph_count(header):
            raise BdfError(
                f"CHARS declares {expected_glyph_count(header)} glyphs, found {count}"
            )

    if notdef_source is not None:
        transformed = notdef_source.transform(bold, slant)
        outline = make_outline(transformed, scale)
        glyphs[".notdef"] = outline.glyph
        metrics[".notdef"] = (
            notdef_source.advance_width * scale,
            outline.left_side_bearing,
        )
        contour_count += outline.contour_count

    ascent = header_integer(header, "FONT_ASCENT", 14) * scale
    descent = -header_integer(header, "FONT_DESCENT", 2) * scale
    underline_position = header_integer(header, "UNDERLINE_POSITION", -2) * scale
    underline_thickness = header_integer(header, "UNDERLINE_THICKNESS", 1) * scale
    x_height = header_integer(header, "X_HEIGHT", 8) * scale
    cap_height = header_integer(header, "CAP_HEIGHT", 10) * scale
    mac_style, fs_selection = style_flags(variant)
    italic_angle = (
        -math.degrees(math.atan2(slant, pixel_size)) if variant.italic else 0.0
    )

    builder = FontBuilder(UNITS_PER_EM, isTTF=True)
    builder.font.recalcTimestamp = False
    builder.setupGlyphOrder(glyph_order)
    builder.setupCharacterMap(cmap)
    builder.setupGlyf(glyphs)
    builder.setupHorizontalMetrics(metrics)
    builder.setupHorizontalHeader(
        ascent=ascent,
        descent=descent,
        lineGap=0,
        caretSlopeRise=pixel_size if variant.italic else 1,
        caretSlopeRun=slant if variant.italic else 0,
    )
    builder.setupNameTable(name_strings(header, variant, source_path))
    bmp_codepoints = [codepoint for codepoint in cmap if codepoint <= 0xFFFF]
    builder.setupOS2(
        version=4,
        usWeightClass=700 if variant.bold else 400,
        usWidthClass=5,
        fsType=0,
        ySubscriptXSize=5 * scale,
        ySubscriptYSize=7 * scale,
        ySubscriptXOffset=0,
        ySubscriptYOffset=1 * scale,
        ySuperscriptXSize=5 * scale,
        ySuperscriptYSize=7 * scale,
        ySuperscriptXOffset=0,
        ySuperscriptYOffset=4 * scale,
        yStrikeoutSize=1 * scale,
        yStrikeoutPosition=5 * scale,
        sFamilyClass=2058,
        achVendID="GNU ",
        fsSelection=fs_selection,
        usFirstCharIndex=min(bmp_codepoints, default=0),
        usLastCharIndex=max(bmp_codepoints, default=0xFFFF),
        sTypoAscender=ascent,
        sTypoDescender=descent,
        sTypoLineGap=0,
        usWinAscent=ascent,
        usWinDescent=-descent,
        sxHeight=x_height,
        sCapHeight=cap_height,
        usDefaultChar=0,
        usBreakChar=32,
    )
    builder.setupPost(
        keepGlyphNames=False,
        italicAngle=italic_angle,
        underlinePosition=underline_position,
        underlineThickness=underline_thickness,
        isFixedPitch=1,
    )
    builder.font["head"].macStyle = mac_style
    builder.font["head"].lowestRecPPEM = 8

    temporary = output_path.with_name(f".{output_path.name}.{os.getpid()}.tmp")
    try:
        builder.save(temporary)
        temporary.replace(output_path)
    except BaseException:
        temporary.unlink(missing_ok=True)
        raise
    return len(glyph_order), contour_count


def generate_ttf_fonts(
    source_path: Path,
    output_directory: Path,
    variant_keys: Sequence[str] = tuple(TTF_VARIANTS),
    bold_pixels: int = 1,
    shear: int = 3,
    force: bool = False,
) -> list[Path]:
    variants = [TTF_VARIANTS[key] for key in variant_keys]
    family = "Unifont"
    with open_bdf(source_path) as source:
        header = read_header(source)
        family = property_value(header, "FAMILY_NAME") or family
    safe_family = "".join(
        character for character in family if character.isalnum() or character in "-_"
    )
    paths = [
        output_directory / f"{safe_family or 'Unifont'}-{variant.style}.ttf"
        for variant in variants
    ]
    if not force:
        existing = [str(path) for path in paths if path.exists()]
        if existing:
            raise FileExistsError(
                "Refusing to overwrite existing output: " + ", ".join(existing)
            )
    output_directory.mkdir(parents=True, exist_ok=True)
    for variant, path in zip(variants, paths):
        glyph_count, contours = build_ttf(
            source_path, path, variant, bold_pixels, shear
        )
        print(
            f"Wrote {path} ({glyph_count:,} glyphs, {contours:,} contours, "
            f"{path.stat().st_size:,} bytes)",
            flush=True,
        )
    return paths


def build_argument_parser() -> argparse.ArgumentParser:
    parser = argparse.ArgumentParser(
        description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter
    )
    parser.add_argument("source", type=Path, help="input .bdf or .bdf.gz file")
    parser.add_argument(
        "-o",
        "--output-dir",
        type=Path,
        default=Path("unifont-ttf"),
        help="output directory (default: %(default)s)",
    )
    parser.add_argument(
        "--variants",
        nargs="+",
        choices=tuple(TTF_VARIANTS),
        default=tuple(TTF_VARIANTS),
        help="faces to generate (default: regular and all three styles)",
    )
    parser.add_argument(
        "--bold-pixels",
        type=nonnegative_integer,
        default=1,
        help="pixels added to the right of each set pixel (default: %(default)s)",
    )
    parser.add_argument(
        "--shear",
        type=nonnegative_integer,
        default=3,
        help="total italic shear in pixels (default: %(default)s)",
    )
    parser.add_argument(
        "--force", action="store_true", help="overwrite existing output files"
    )
    return parser


def main() -> int:
    arguments = build_argument_parser().parse_args()
    generate_ttf_fonts(
        arguments.source,
        arguments.output_dir,
        arguments.variants,
        arguments.bold_pixels,
        arguments.shear,
        arguments.force,
    )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
