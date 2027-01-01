import tempfile
import unittest
from pathlib import Path

from unifont_variants import (
    BdfError,
    Box,
    Glyph,
    VARIANTS,
    generate_fonts,
    iter_glyphs,
    read_header,
    update_header,
)


HEADER = (
    "STARTCHAR U+0041",
    "ENCODING 65",
    "SWIDTH 500 0",
    "DWIDTH 8 0",
)


def make_glyph(width: int, rows: list[int], y_offset: int = 0) -> Glyph:
    return Glyph(HEADER, Box(width, len(rows), 0, y_offset), tuple(rows))


def glyph_from_lines(lines: list[str]) -> Glyph:
    return Glyph.parse(lines)


class GlyphTransformationTests(unittest.TestCase):
    def test_bold_adds_one_pixel_to_the_right_without_clipping(self) -> None:
        right_edge = make_glyph(2, [0b01]).transform(1, 0)
        self.assertEqual(right_edge.box, Box(3, 1, 0, 0))
        self.assertEqual(right_edge.rows, (0b011,))
        self.assertEqual(set(right_edge.pixels()), {(1, 0), (2, 0)})

        left_edge = make_glyph(2, [0b10]).transform(1, 0)
        self.assertEqual(left_edge.rows, (0b110,))
        self.assertEqual(set(left_edge.pixels()), {(0, 0), (1, 0)})

    def test_multiple_bold_pixels_accumulate(self) -> None:
        transformed = make_glyph(1, [0b1]).transform(2, 0)
        self.assertEqual(transformed.box, Box(3, 1, 0, 0))
        self.assertEqual(transformed.rows, (0b111,))

    def test_italic_shear_is_centered_and_preserves_every_pixel(self) -> None:
        # Top-left, middle-right, bottom-left.
        source = make_glyph(2, [0b10, 0b01, 0b10])
        transformed = source.transform(0, 2)
        self.assertEqual(transformed.box, Box(4, 3, -1, 0))
        self.assertEqual(
            set(transformed.pixels()), {(1, 2), (1, 1), (-1, 0)}
        )

    def test_bold_is_applied_before_italic(self) -> None:
        source = make_glyph(1, [0b1, 0b0, 0b1])
        transformed = source.transform(1, 2)
        # Top: two pixels shifted right by one. Bottom: two shifted left by one.
        self.assertEqual(set(transformed.pixels()), {(1, 2), (2, 2), (-1, 0), (0, 0)})

    def test_zero_strength_is_an_identity_transformation(self) -> None:
        source = make_glyph(2, [0b10, 0b01], y_offset=-1)
        self.assertEqual(source.transform(0, 0), source)

    def test_transform_does_not_change_advance_or_encoding(self) -> None:
        source = make_glyph(2, [0b10])
        transformed = source.transform(3, 4)
        self.assertEqual(transformed.encoding, 65)
        self.assertEqual(transformed.advance_width, 8)
        self.assertEqual(transformed.header, source.header)

    def test_non_byte_aligned_output_round_trips(self) -> None:
        source = make_glyph(16, [0x8001] * 16, y_offset=-2)
        transformed = source.transform(1, 3)
        self.assertEqual(transformed.box.width, 20)
        reparsed = glyph_from_lines(transformed.to_lines())
        self.assertEqual(reparsed, transformed)


class BdfParserTests(unittest.TestCase):
    def test_parser_normalizes_padding_bits(self) -> None:
        glyph = glyph_from_lines(
            [
                *HEADER,
                "BBX 2 1 0 0",
                "BITMAP",
                "80",
                "ENDCHAR",
            ]
        )
        self.assertEqual(glyph.rows, (0b10,))
        self.assertEqual(glyph.to_lines()[-2], "80")

    def test_incorrect_bitmap_height_is_rejected(self) -> None:
        with self.assertRaises(BdfError):
            glyph_from_lines([*HEADER, "BBX 2 2 0 0", "BITMAP", "00", "ENDCHAR"])

    def test_header_updates_xlfd_and_properties(self) -> None:
        header = [
            "STARTFONT 2.1",
            "FONT -gnu-Unifont-Medium-R-Normal-Sans-16-160-75-75-c-80-iso10646-1",
            "FONTBOUNDINGBOX 16 16 0 -2",
            'WEIGHT_NAME "Medium"',
            'SLANT "R"',
            "CHARS 1",
        ]
        updated = update_header(header, VARIANTS["bold-italic"], Box(20, 16, -1, -2))
        self.assertIn(
            "FONT -gnu-Unifont-Bold-I-Normal-Sans-16-160-75-75-c-80-iso10646-1",
            updated,
        )
        self.assertIn("FONTBOUNDINGBOX 20 16 -1 -2", updated)
        self.assertIn('WEIGHT_NAME "Bold"', updated)
        self.assertIn('SLANT "I"', updated)


class GenerationTests(unittest.TestCase):
    def setUp(self) -> None:
        self.source_text = """STARTFONT 2.1
FONT -gnu-Test-Medium-R-Normal-Sans-2-20-75-75-c-20-iso10646-1
SIZE 2 75 75
FONTBOUNDINGBOX 2 3 0 0
STARTPROPERTIES 4
FAMILY_NAME "Test"
WEIGHT_NAME "Medium"
SLANT "R"
FONT_ASCENT 3
ENDPROPERTIES
CHARS 1
STARTCHAR U+0041
ENCODING 65
SWIDTH 500 0
DWIDTH 8 0
BBX 2 3 0 0
BITMAP
80
40
80
ENDCHAR
ENDFONT
"""

    def test_generates_all_variants_and_preserves_metrics(self) -> None:
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            source = root / "source.bdf"
            source.write_text(self.source_text, encoding="utf-8")
            paths, count = generate_fonts(source, root / "output")
            self.assertEqual(count, 1)
            self.assertEqual(len(paths), 3)
            for path in paths:
                with path.open(encoding="utf-8") as output:
                    read_header(output)
                    glyphs = list(iter_glyphs(output))
                self.assertEqual(len(glyphs), 1)
                self.assertEqual(glyphs[0].encoding, 65)
                self.assertEqual(glyphs[0].advance_width, 8)

    def test_gzip_input_and_output(self) -> None:
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            source = root / "source.bdf.gz"
            import gzip

            with gzip.open(source, "wt", encoding="utf-8") as output:
                output.write(self.source_text)
            paths, _ = generate_fonts(
                source, root / "output", variant_keys=["bold"], compress=True
            )
            self.assertTrue(paths[0].name.endswith(".bdf.gz"))
            with gzip.open(paths[0], "rt", encoding="utf-8") as generated:
                header = read_header(generated)
                self.assertIn("FONT -gnu-Test-Bold-R", "\n".join(header))
                self.assertEqual(len(list(iter_glyphs(generated))), 1)

    def test_refuses_to_overwrite_by_default(self) -> None:
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            source = root / "source.bdf"
            source.write_text(self.source_text, encoding="utf-8")
            output = root / "output"
            generate_fonts(source, output, variant_keys=["bold"])
            with self.assertRaises(FileExistsError):
                generate_fonts(source, output, variant_keys=["bold"])


if __name__ == "__main__":
    unittest.main()
