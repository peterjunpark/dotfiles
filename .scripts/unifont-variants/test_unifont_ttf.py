import tempfile
import unittest
from pathlib import Path

from fontTools.ttLib import TTFont

from unifont_ttf import (
    TTF_VARIANTS,
    bitmap_rectangles,
    generate_ttf_fonts,
    glyph_name,
    make_outline,
    style_flags,
)
from unifont_variants import Box, Glyph


HEADER = (
    "STARTCHAR U+0041",
    "ENCODING 65",
    "SWIDTH 500 0",
    "DWIDTH 8 0",
)


def make_glyph(width: int, rows: list[int], y_offset: int = 0) -> Glyph:
    return Glyph(HEADER, Box(width, len(rows), 0, y_offset), tuple(rows))


def covered_pixels(rectangles: list[tuple[int, int, int, int]]) -> set[tuple[int, int]]:
    return {
        (x, y)
        for left, bottom, right, top in rectangles
        for x in range(left, right)
        for y in range(bottom, top)
    }


class RectangleTests(unittest.TestCase):
    def test_rectangles_exactly_cover_source_pixels_without_overlap(self) -> None:
        source = make_glyph(4, [0b1111, 0b1001, 0b1001, 0b1111])
        rectangles = list(bitmap_rectangles(source))
        self.assertEqual(len(rectangles), 4)
        self.assertEqual(covered_pixels(rectangles), set(source.pixels()))
        area = sum(
            (right - left) * (top - bottom)
            for left, bottom, right, top in rectangles
        )
        self.assertEqual(area, len(set(source.pixels())))

    def test_transformed_bitmap_and_rectangles_have_identical_coverage(self) -> None:
        source = make_glyph(4, [0b0110, 0b1001, 0b1111, 0b1001], y_offset=-1)
        transformed = source.transform(1, 3)
        rectangles = list(bitmap_rectangles(transformed))
        self.assertEqual(covered_pixels(rectangles), set(transformed.pixels()))

    def test_empty_glyph_has_no_contours(self) -> None:
        outline = make_outline(make_glyph(8, [0, 0]), 64)
        self.assertEqual(outline.glyph.numberOfContours, 0)
        self.assertEqual(outline.contour_count, 0)

    def test_outline_has_four_straight_points_per_rectangle(self) -> None:
        outline = make_outline(make_glyph(1, [1]), 64)
        self.assertEqual(outline.contour_count, 1)
        self.assertEqual(outline.glyph.numberOfContours, 1)
        self.assertEqual(len(outline.glyph.coordinates), 4)
        self.assertEqual(outline.glyph.coordinates[0], (0, 0))
        self.assertEqual(outline.glyph.coordinates[2], (64, 64))


class MetadataTests(unittest.TestCase):
    def test_glyph_names_cover_bmp_and_supplementary_planes(self) -> None:
        self.assertEqual(glyph_name(0x41), "uni0041")
        self.assertEqual(glyph_name(0xFFFF), "uniFFFF")
        self.assertEqual(glyph_name(0x10000), "u010000")

    def test_regular_style_bits(self) -> None:
        mac_style, selection = style_flags(TTF_VARIANTS["regular"])
        self.assertEqual(mac_style, 0)
        self.assertTrue(selection & (1 << 6))
        self.assertFalse(selection & (1 << 0))
        self.assertFalse(selection & (1 << 5))

    def test_bold_italic_style_bits(self) -> None:
        mac_style, selection = style_flags(TTF_VARIANTS["bold-italic"])
        self.assertEqual(mac_style, 3)
        self.assertTrue(selection & (1 << 0))
        self.assertTrue(selection & (1 << 5))
        self.assertFalse(selection & (1 << 6))


class TrueTypeGenerationTests(unittest.TestCase):
    source_text = """STARTFONT 2.1
FONT -gnu-Test-Medium-R-Normal-Sans-3-30-75-75-c-20-iso10646-1
SIZE 3 75 75
FONTBOUNDINGBOX 2 3 0 0
STARTPROPERTIES 10
FAMILY_NAME "Test"
FONT_VERSION "1.0"
WEIGHT_NAME "Medium"
SLANT "R"
PIXEL_SIZE 16
FONT_ASCENT 14
FONT_DESCENT 2
X_HEIGHT 8
CAP_HEIGHT 10
COPYRIGHT "Test copyright"
ENDPROPERTIES
CHARS 2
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
STARTCHAR U+FFFD
ENCODING 65533
SWIDTH 1000 0
DWIDTH 16 0
BBX 2 3 0 0
BITMAP
C0
C0
C0
ENDCHAR
ENDFONT
"""

    def test_generates_real_outline_ttfs_with_linked_styles(self) -> None:
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            source = root / "source.bdf"
            source.write_text(self.source_text, encoding="utf-8")
            paths = generate_ttf_fonts(source, root / "output")
            self.assertEqual(len(paths), 4)

            for key, path in zip(TTF_VARIANTS, paths):
                font = TTFont(path)
                variant = TTF_VARIANTS[key]
                self.assertIn("glyf", font)
                self.assertNotIn("CFF ", font)
                self.assertNotIn("EBDT", font)
                self.assertEqual(font["head"].unitsPerEm, 1024)
                self.assertEqual(len(font.getGlyphOrder()), 3)
                cmap = font.getBestCmap()
                self.assertEqual(set(cmap), {65, 0xFFFD})
                name = font["name"]
                self.assertEqual(name.getDebugName(1), "Test")
                expected_style = "Bold Italic" if key == "bold-italic" else variant.style
                self.assertEqual(name.getDebugName(2), expected_style)
                self.assertEqual(font["OS/2"].usWeightClass, 700 if variant.bold else 400)
                self.assertEqual(font["post"].isFixedPitch, 1)
                self.assertEqual(font["hmtx"][cmap[65]][0], 512)
                self.assertEqual(
                    font["glyf"][".notdef"].numberOfContours,
                    font["glyf"][cmap[0xFFFD]].numberOfContours,
                )
                if variant.italic:
                    self.assertLess(font["post"].italicAngle, 0)
                else:
                    self.assertEqual(font["post"].italicAngle, 0)
                # Force all major tables to decompile, catching malformed offsets.
                for table in ("head", "hhea", "maxp", "OS/2", "name", "cmap", "glyf", "hmtx", "post"):
                    self.assertIsNotNone(font[table])

    def test_refuses_to_overwrite_by_default(self) -> None:
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            source = root / "source.bdf"
            source.write_text(self.source_text, encoding="utf-8")
            generate_ttf_fonts(source, root / "output", variant_keys=["regular"])
            with self.assertRaises(FileExistsError):
                generate_ttf_fonts(source, root / "output", variant_keys=["regular"])


if __name__ == "__main__":
    unittest.main()
