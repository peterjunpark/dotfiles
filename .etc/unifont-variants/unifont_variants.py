#!/usr/bin/env python3
"""Generate synthetic bold and italic (oblique) variants of a Unifont BDF.

The transformation works directly on BDF bitmaps and uses only the Python
standard library. Advance widths and vertical metrics are left unchanged.
"""

from __future__ import annotations

import argparse
import gzip
import html
import os
from dataclasses import dataclass
from pathlib import Path
from typing import Iterator, Mapping, Sequence, TextIO


class BdfError(ValueError):
    """Raised when an input file is not a supported, well-formed BDF."""


@dataclass(frozen=True)
class Box:
    width: int
    height: int
    x_offset: int
    y_offset: int

    @property
    def left(self) -> int:
        return self.x_offset

    @property
    def right(self) -> int:
        return self.x_offset + self.width

    @property
    def bottom(self) -> int:
        return self.y_offset

    @property
    def top(self) -> int:
        return self.y_offset + self.height

    def __str__(self) -> str:
        return f"{self.width} {self.height} {self.x_offset} {self.y_offset}"


@dataclass(frozen=True)
class Variant:
    key: str
    style: str
    bold: bool
    italic: bool


VARIANTS = {
    "bold": Variant("bold", "Bold", bold=True, italic=False),
    "italic": Variant("italic", "Italic", bold=False, italic=True),
    "bold-italic": Variant(
        "bold-italic", "BoldItalic", bold=True, italic=True
    ),
}


@dataclass(frozen=True)
class Glyph:
    # Header contains STARTCHAR through DWIDTH, plus any other pre-BBX fields.
    header: tuple[str, ...]
    box: Box
    # Each integer contains exactly box.width significant bits. Bit zero is
    # the rightmost pixel; rows are stored from top to bottom.
    rows: tuple[int, ...]

    @classmethod
    def parse(cls, lines: Sequence[str]) -> "Glyph":
        if len(lines) < 6 or not lines[0].startswith("STARTCHAR "):
            raise BdfError("Invalid glyph header")
        if lines[-1] != "ENDCHAR":
            raise BdfError(f"Glyph {lines[0]!r} has no ENDCHAR")

        bbx_index = next(
            (i for i, line in enumerate(lines) if line.startswith("BBX ")), None
        )
        bitmap_index = next(
            (i for i, line in enumerate(lines) if line.strip() == "BITMAP"), None
        )
        if bbx_index is None or bitmap_index is None or bitmap_index < bbx_index:
            raise BdfError(f"Glyph {lines[0]!r} has no BBX/BITMAP pair")

        fields = lines[bbx_index].split()
        if len(fields) != 5:
            raise BdfError(f"Invalid BBX in glyph {lines[0]!r}")
        try:
            box = Box(*(int(value) for value in fields[1:]))
        except ValueError as error:
            raise BdfError(f"Invalid BBX in glyph {lines[0]!r}") from error
        if box.width < 0 or box.height < 0:
            raise BdfError(f"Negative bitmap dimensions in glyph {lines[0]!r}")

        row_lines = lines[bitmap_index + 1 : -1]
        if len(row_lines) != box.height:
            raise BdfError(
                f"Glyph {lines[0]!r} has {len(row_lines)} rows; expected {box.height}"
            )

        rows = []
        for row_line in row_lines:
            digits = row_line.strip()
            if not digits or len(digits) % 2:
                raise BdfError(f"Invalid bitmap row in glyph {lines[0]!r}")
            try:
                stored_row = int(digits, 16)
            except ValueError as error:
                raise BdfError(f"Invalid bitmap row in glyph {lines[0]!r}") from error
            storage_bits = len(digits) * 4
            if storage_bits < box.width or storage_bits - box.width >= 8:
                raise BdfError(f"Incorrect bitmap row width in glyph {lines[0]!r}")
            rows.append(stored_row >> (storage_bits - box.width))

        return cls(tuple(lines[:bbx_index]), box, tuple(rows))

    @property
    def encoding(self) -> int:
        return self._first_metric("ENCODING")

    @property
    def advance_width(self) -> int:
        return self._first_metric("DWIDTH")

    def _first_metric(self, name: str) -> int:
        for line in self.header:
            if line.startswith(name + " "):
                return int(line.split()[1])
        raise BdfError(f"Glyph has no {name}: {self.header[0]!r}")

    def transformed_box(self, bold_pixels: int, shear: int) -> Box:
        shifts = row_shifts(self.box.height, shear)
        minimum = min(shifts, default=0)
        maximum = max(shifts, default=0)
        return Box(
            self.box.width + bold_pixels + maximum - minimum,
            self.box.height,
            self.box.x_offset + minimum,
            self.box.y_offset,
        )

    def transform(self, bold_pixels: int, shear: int) -> "Glyph":
        """Embolden to the right, then apply a vertically centered shear."""
        output_box = self.transformed_box(bold_pixels, shear)
        shifts = row_shifts(self.box.height, shear)
        maximum = max(shifts, default=0)
        output_rows = []

        for source_row, shift in zip(self.rows, shifts):
            row = source_row
            # With one extra column at the right, (row << 1) preserves the
            # original pixels and row adds a copy one pixel to their right.
            for _ in range(bold_pixels):
                row = (row << 1) | row
            output_rows.append(row << (maximum - shift))

        return Glyph(self.header, output_box, tuple(output_rows))

    def to_lines(self) -> list[str]:
        storage_bits = (self.box.width + 7) // 8 * 8
        digits = storage_bits // 4
        bitmap = []
        for row in self.rows:
            if row >= 1 << self.box.width:
                raise BdfError("A transformed bitmap row exceeds its BBX width")
            stored_row = row << (storage_bits - self.box.width)
            bitmap.append(f"{stored_row:0{digits}X}")
        return [
            *self.header,
            f"BBX {self.box}",
            "BITMAP",
            *bitmap,
            "ENDCHAR",
        ]

    def pixels(self) -> Iterator[tuple[int, int]]:
        """Yield (x, y) coordinates for all set pixels."""
        for row_index, row in enumerate(self.rows):
            y = self.box.top - row_index - 1
            bit = 0
            while row:
                if row & 1:
                    x = self.box.right - bit - 1
                    yield x, y
                row >>= 1
                bit += 1


def row_shifts(height: int, shear: int) -> tuple[int, ...]:
    """Return top-to-bottom pixel shifts with a centered total shear."""
    if height <= 1 or shear == 0:
        return (0,) * height
    center = shear // 2
    return tuple(
        shear * (height - row_index - 1) // (height - 1) - center
        for row_index in range(height)
    )


def open_bdf(
    path: Path, mode: str = "rt", *, compressed: bool | None = None
) -> TextIO:
    if compressed is None:
        compressed = path.suffix == ".gz"
    if compressed:
        return gzip.open(path, mode, encoding="utf-8", newline="\n")
    return path.open(mode, encoding="utf-8", newline="\n")


def read_header(source: TextIO) -> list[str]:
    header = []
    for raw_line in source:
        line = raw_line.rstrip("\r\n")
        if line.startswith("STARTCHAR "):
            raise BdfError("The BDF header has no CHARS record")
        header.append(line)
        if line.startswith("CHARS "):
            return header
    raise BdfError("Unexpected end of file while reading the BDF header")


def iter_glyphs(source: TextIO) -> Iterator[Glyph]:
    lines: list[str] | None = None
    saw_endfont = False
    for raw_line in source:
        line = raw_line.rstrip("\r\n")
        if line == "ENDFONT":
            if lines is not None:
                raise BdfError("ENDFONT occurs inside a glyph")
            saw_endfont = True
            continue
        if saw_endfont:
            if line.strip():
                raise BdfError("Unexpected content after ENDFONT")
            continue
        if line.startswith("STARTCHAR "):
            if lines is not None:
                raise BdfError("Nested STARTCHAR record")
            lines = [line]
        elif lines is not None:
            lines.append(line)
            if line == "ENDCHAR":
                yield Glyph.parse(lines)
                lines = None
        elif line.strip():
            raise BdfError(f"Unexpected content between glyphs: {line!r}")
    if lines is not None:
        raise BdfError("Unexpected end of file inside a glyph")
    if not saw_endfont:
        raise BdfError("The BDF has no ENDFONT record")


def expected_glyph_count(header: Sequence[str]) -> int:
    for line in header:
        if line.startswith("CHARS "):
            return int(line.split()[1])
    raise BdfError("The BDF header has no CHARS record")


def property_value(header: Sequence[str], name: str) -> str | None:
    prefix = name + " "
    for line in header:
        if line.startswith(prefix):
            value = line[len(prefix) :].strip()
            if len(value) >= 2 and value[0] == value[-1] == '"':
                return value[1:-1]
            return value
    return None


def include_box(
    envelope: list[int] | None, box: Box
) -> list[int]:
    bounds = [box.left, box.right, box.bottom, box.top]
    if envelope is None:
        return bounds
    envelope[0] = min(envelope[0], bounds[0])
    envelope[1] = max(envelope[1], bounds[1])
    envelope[2] = min(envelope[2], bounds[2])
    envelope[3] = max(envelope[3], bounds[3])
    return envelope


def envelope_box(envelope: Sequence[int]) -> Box:
    left, right, bottom, top = envelope
    return Box(right - left, top - bottom, left, bottom)


def analyse_source(
    source_path: Path, variants: Sequence[Variant], bold_pixels: int, shear: int
) -> tuple[list[str], dict[str, Box], int]:
    envelopes: dict[str, list[int] | None] = {variant.key: None for variant in variants}
    with open_bdf(source_path) as source:
        header = read_header(source)
        count = 0
        for glyph in iter_glyphs(source):
            count += 1
            for variant in variants:
                box = glyph.transformed_box(
                    bold_pixels if variant.bold else 0,
                    shear if variant.italic else 0,
                )
                envelopes[variant.key] = include_box(envelopes[variant.key], box)

    expected = expected_glyph_count(header)
    if count != expected:
        raise BdfError(f"CHARS declares {expected} glyphs, but {count} were found")
    if count == 0:
        raise BdfError("The BDF contains no glyphs")
    return header, {key: envelope_box(value) for key, value in envelopes.items() if value}, count


def update_header(
    header: Sequence[str], variant: Variant, bounding_box: Box
) -> list[str]:
    output = []
    for line in header:
        if line.startswith("FONT "):
            fields = line[len("FONT ") :].split("-")
            if len(fields) == 15 and fields[0] == "":
                fields[3] = "Bold" if variant.bold else "Medium"
                fields[4] = "I" if variant.italic else "R"
                line = "FONT " + "-".join(fields)
        elif line.startswith("FONTBOUNDINGBOX "):
            line = f"FONTBOUNDINGBOX {bounding_box}"
        elif line.startswith("WEIGHT_NAME "):
            line = f'WEIGHT_NAME "{"Bold" if variant.bold else "Medium"}"'
        elif line.startswith("SLANT "):
            line = f'SLANT "{"I" if variant.italic else "R"}"'
        output.append(line)
    return output


def write_variant(
    source_path: Path,
    output_path: Path,
    header: Sequence[str],
    variant: Variant,
    bounding_box: Box,
    bold_pixels: int,
    shear: int,
    compress: bool,
) -> None:
    temporary = output_path.with_name(f".{output_path.name}.{os.getpid()}.tmp")
    bold = bold_pixels if variant.bold else 0
    slant = shear if variant.italic else 0
    try:
        with open_bdf(source_path) as source:
            source_header = read_header(source)
            if source_header != list(header):
                raise BdfError("The source changed while variants were being generated")
            with open_bdf(temporary, "wt", compressed=compress) as output:
                for line in update_header(header, variant, bounding_box):
                    output.write(line + "\n")
                for glyph in iter_glyphs(source):
                    for line in glyph.transform(bold, slant).to_lines():
                        output.write(line + "\n")
                output.write("ENDFONT\n")
        temporary.replace(output_path)
    except BaseException:
        temporary.unlink(missing_ok=True)
        raise


def family_name(header: Sequence[str]) -> str:
    return property_value(header, "FAMILY_NAME") or "Unifont"


def output_path_for(
    output_directory: Path, family: str, variant: Variant, compress: bool
) -> Path:
    safe_family = "".join(
        character for character in family if character.isalnum() or character in "-_"
    )
    suffix = ".bdf.gz" if compress else ".bdf"
    return output_directory / f"{safe_family or 'Unifont'}-{variant.style}{suffix}"


def generate_fonts(
    source_path: Path,
    output_directory: Path,
    variant_keys: Sequence[str] = tuple(VARIANTS),
    bold_pixels: int = 1,
    shear: int = 3,
    compress: bool = False,
    force: bool = False,
) -> tuple[list[Path], int]:
    variants = [VARIANTS[key] for key in variant_keys]
    header, boxes, count = analyse_source(source_path, variants, bold_pixels, shear)
    paths = [
        output_path_for(output_directory, family_name(header), variant, compress)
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
        write_variant(
            source_path,
            path,
            header,
            variant,
            boxes[variant.key],
            bold_pixels,
            shear,
            compress,
        )
    return paths, count


def load_selected_glyphs(source_path: Path, codepoints: set[int]) -> dict[int, Glyph]:
    selected = {}
    with open_bdf(source_path) as source:
        read_header(source)
        for glyph in iter_glyphs(source):
            encoding = glyph.encoding
            if encoding in codepoints:
                selected[encoding] = glyph
                if len(selected) == len(codepoints):
                    break
    missing = codepoints - selected.keys()
    if missing:
        names = ", ".join(f"U+{codepoint:04X}" for codepoint in sorted(missing))
        raise BdfError(f"Preview characters missing from {source_path}: {names}")
    return selected


def create_preview(
    font_paths: Mapping[str, Path], output_path: Path, text: str, scale: int = 10
) -> None:
    characters = list(dict.fromkeys(text))
    codepoints = {ord(character) for character in characters}
    fonts = {
        label: load_selected_glyphs(path, codepoints)
        for label, path in font_paths.items()
    }
    all_glyphs = [glyph for font in fonts.values() for glyph in font.values()]
    cell_left = min(0, *(glyph.box.left for glyph in all_glyphs)) - 1
    cell_right = max(
        *(max(glyph.box.right, glyph.advance_width) for glyph in all_glyphs)
    ) + 1
    cell_bottom = min(glyph.box.bottom for glyph in all_glyphs)
    cell_top = max(glyph.box.top for glyph in all_glyphs)
    cell_width = (cell_right - cell_left) * scale
    cell_height = (cell_top - cell_bottom) * scale
    column_gap = 8
    row_gap = 28
    left_margin = 105
    top_margin = 35
    width = left_margin + len(characters) * (cell_width + column_gap) + 10
    height = top_margin + len(fonts) * (cell_height + row_gap) + 10

    svg = [
        '<?xml version="1.0" encoding="UTF-8"?>',
        f'<svg xmlns="http://www.w3.org/2000/svg" width="{width}" height="{height}" '
        f'viewBox="0 0 {width} {height}">',
        f'<rect width="{width}" height="{height}" fill="#202124"/>',
        '<g font-family="monospace" font-size="14" fill="#e8eaed">',
    ]
    for column, character in enumerate(characters):
        x = left_margin + column * (cell_width + column_gap) + cell_width / 2
        svg.append(
            f'<text x="{x}" y="22" text-anchor="middle">{html.escape(character)}</text>'
        )
    svg.append("</g>")

    for row, (label, font) in enumerate(fonts.items()):
        y = top_margin + row * (cell_height + row_gap)
        svg.append(
            f'<text x="8" y="{y + cell_height / 2}" fill="#e8eaed" '
            f'font-family="monospace" font-size="14">{html.escape(label)}</text>'
        )
        baseline_y = y + cell_top * scale
        for column, character in enumerate(characters):
            x = left_margin + column * (cell_width + column_gap)
            glyph = font[ord(character)]
            origin_x = x - cell_left * scale
            advance_end = origin_x + glyph.advance_width * scale
            svg.append(
                f'<path d="M {origin_x} {y} V {y + cell_height} M {origin_x} '
                f'{baseline_y} H {advance_end}" stroke="#3c4043" fill="none"/>'
            )
            svg.append('<g fill="#e8eaed">')
            for pixel_x, pixel_y in glyph.pixels():
                screen_x = x + (pixel_x - cell_left) * scale
                screen_y = y + (cell_top - pixel_y - 1) * scale
                svg.append(
                    f'<rect x="{screen_x}" y="{screen_y}" width="{scale}" '
                    f'height="{scale}"/>'
                )
            svg.append("</g>")
    svg.append("</svg>")
    output_path.write_text("\n".join(svg) + "\n", encoding="utf-8")


def nonnegative_integer(value: str) -> int:
    number = int(value)
    if number < 0:
        raise argparse.ArgumentTypeError("must be zero or greater")
    return number


def build_argument_parser() -> argparse.ArgumentParser:
    parser = argparse.ArgumentParser(
        description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter
    )
    parser.add_argument("source", type=Path, help="input .bdf or .bdf.gz file")
    parser.add_argument(
        "-o",
        "--output-dir",
        type=Path,
        default=Path("unifont-variants"),
        help="output directory (default: %(default)s)",
    )
    parser.add_argument(
        "--variants",
        nargs="+",
        choices=tuple(VARIANTS),
        default=tuple(VARIANTS),
        help="variants to generate (default: all)",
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
        "--gzip", action="store_true", help="write compressed .bdf.gz files"
    )
    parser.add_argument(
        "--force", action="store_true", help="overwrite existing output files"
    )
    parser.add_argument(
        "--preview",
        action="store_true",
        help="write preview.svg comparing the regular and generated fonts",
    )
    parser.add_argument(
        "--preview-text",
        default="AagQ38éΩ─漢",
        help="characters used by --preview (default: %(default)s)",
    )
    return parser


def main() -> int:
    arguments = build_argument_parser().parse_args()
    paths, count = generate_fonts(
        arguments.source,
        arguments.output_dir,
        arguments.variants,
        arguments.bold_pixels,
        arguments.shear,
        arguments.gzip,
        arguments.force,
    )
    for path in paths:
        print(f"Wrote {path} ({count:,} glyphs, {path.stat().st_size:,} bytes)")
    if arguments.preview:
        preview_fonts = {"Regular": arguments.source}
        preview_fonts.update(
            (VARIANTS[key].style, path)
            for key, path in zip(arguments.variants, paths)
        )
        preview_path = arguments.output_dir / "preview.svg"
        create_preview(preview_fonts, preview_path, arguments.preview_text)
        print(f"Wrote {preview_path}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
