"""Draw the app icon (1024 x 1024, opaque): a document with a tick, on green.

    pip install cairocffi && python tools/make_icon.py
"""
import math
import pathlib

import cairocffi as cairo

OUT = pathlib.Path(__file__).resolve().parents[1] / "Pratica/Assets.xcassets/AppIcon.appiconset/icon-1024.png"
S = 1024


def rounded(ctx, x, y, w, h, r):
    ctx.new_sub_path()
    ctx.arc(x + w - r, y + r, r, -math.pi / 2, 0)
    ctx.arc(x + w - r, y + h - r, r, 0, math.pi / 2)
    ctx.arc(x + r, y + h - r, r, math.pi / 2, math.pi)
    ctx.arc(x + r, y + r, r, math.pi, 3 * math.pi / 2)
    ctx.close_path()


def main():
    surf = cairo.ImageSurface(cairo.FORMAT_RGB24, S, S)
    ctx = cairo.Context(surf)
    g = cairo.LinearGradient(0, 0, 0, S)
    g.add_color_stop_rgb(0, 0x14 / 255, 0x7A / 255, 0x63 / 255)
    g.add_color_stop_rgb(1, 0x0A / 255, 0x4F / 255, 0x41 / 255)
    ctx.set_source(g)
    ctx.paint()

    # the sheet, with a folded corner
    x, y, w, h, fold = 262, 170, 500, 640, 120
    ctx.move_to(x + 40, y)
    ctx.line_to(x + w - fold, y)
    ctx.line_to(x + w, y + fold)
    ctx.line_to(x + w, y + h - 40)
    ctx.arc(x + w - 40, y + h - 40, 40, 0, math.pi / 2)
    ctx.line_to(x + 40, y + h)
    ctx.arc(x + 40, y + h - 40, 40, math.pi / 2, math.pi)
    ctx.line_to(x, y + 40)
    ctx.arc(x + 40, y + 40, 40, math.pi, 3 * math.pi / 2)
    ctx.close_path()
    ctx.set_source_rgb(0.98, 0.98, 0.96)
    ctx.fill()
    ctx.move_to(x + w - fold, y)
    ctx.line_to(x + w - fold, y + fold - 24)
    ctx.arc_negative(x + w - fold + 24, y + fold - 24, 24, math.pi, math.pi / 2)
    ctx.line_to(x + w, y + fold)
    ctx.close_path()
    ctx.set_source_rgb(0.80, 0.86, 0.83)
    ctx.fill()

    # text lines
    ctx.set_source_rgb(0.72, 0.78, 0.75)
    for k, frac in enumerate((0.62, 0.78, 0.70, 0.50)):
        rounded(ctx, x + 70, y + 190 + k * 78, (w - 140) * frac, 30, 15)
        ctx.fill()

    # the tick in an orange disc, overlapping the bottom right corner
    cx, cy, r = x + w - 30, y + h - 60, 150
    ctx.arc(cx, cy, r + 22, 0, 2 * math.pi)
    ctx.set_source_rgb(0x0C / 255, 0x63 / 255, 0x52 / 255)
    ctx.fill()
    ctx.arc(cx, cy, r, 0, 2 * math.pi)
    ctx.set_source_rgb(0xF5 / 255, 0x9E / 255, 0x2B / 255)
    ctx.fill()
    ctx.set_line_width(44)
    ctx.set_line_cap(cairo.LINE_CAP_ROUND)
    ctx.set_line_join(cairo.LINE_JOIN_ROUND)
    ctx.move_to(cx - 72, cy + 4)
    ctx.line_to(cx - 18, cy + 58)
    ctx.line_to(cx + 78, cy - 52)
    ctx.set_source_rgb(1, 1, 1)
    ctx.stroke()
    surf.write_to_png(str(OUT))
    print("wrote", OUT)


if __name__ == "__main__":
    main()
