#!/usr/bin/env python3
"""Builds lock-bars.ttf: U+E000..U+E017 is one spectrum bar at 24 heights, centred, with round ends.

hyprlock can only animate text smoothly, so the lock screen's spectrum is text in this font.
Needs fonttools: pip install fonttools && python make-lock-bars.py
"""
from pathlib import Path

from fontTools.fontBuilder import FontBuilder
from fontTools.pens.ttGlyphPen import TTGlyphPen

LEVELS, EM, WIDTH, ADVANCE = 24, 1000, 110, 200  # five bars are exactly as wide as they are high


def bar(height):
    x0, x1, r = (ADVANCE - WIDTH) // 2, (ADVANCE + WIDTH) // 2, WIDTH // 2
    y0, y1, mid = (EM - height) // 2, (EM + height) // 2, ADVANCE // 2
    pen = TTGlyphPen(None)
    pen.moveTo((x0, y0 + r))
    pen.lineTo((x0, y1 - r))
    pen.qCurveTo((x0, y1), (mid, y1))
    pen.qCurveTo((x1, y1), (x1, y1 - r))
    pen.lineTo((x1, y0 + r))
    pen.qCurveTo((x1, y0), (mid, y0))
    pen.qCurveTo((x0, y0), (x0, y0 + r))
    pen.closePath()
    return pen.glyph()


names = [f"bar{i}" for i in range(LEVELS)]
fb = FontBuilder(EM, isTTF=True)
fb.setupGlyphOrder([".notdef", *names])
fb.setupCharacterMap({0xE000 + i: n for i, n in enumerate(names)})
fb.setupGlyf({".notdef": TTGlyphPen(None).glyph()}
             | {n: bar(WIDTH + (EM - WIDTH) * i // (LEVELS - 1)) for i, n in enumerate(names)})
fb.setupHorizontalMetrics({n: (ADVANCE, 0 if n == ".notdef" else (ADVANCE - WIDTH) // 2) for n in [".notdef", *names]})
fb.setupHorizontalHeader(ascent=EM, descent=0)
fb.setupNameTable({"familyName": "Lock Bars", "styleName": "Regular"})
fb.setupOS2(sTypoAscender=EM, sTypoDescender=0, sTypoLineGap=0, usWinAscent=EM, usWinDescent=0)
fb.setupPost()
fb.save(Path(__file__).with_name("lock-bars.ttf"))
