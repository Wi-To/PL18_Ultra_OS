"""Render all PNG assets for the PL18-style EdgeTX package with cairo.

Each asset is drawn in virtual (480x272) units and rendered for both
TX16S MK2 (480x272, scale 1.0) and TX16S MK3 (800x480, scale 5/3).
Assets that sit on a known background are rendered as opaque RGB so EdgeTX
loads them as RGB565 (no ARGB4444 banding)."""
import math, os, sys
import cairocffi as cairo
from PIL import Image
import geom
from collections import namedtuple
_TE = namedtuple("TE", "x_bearing y_bearing width height x_advance y_advance")
_orig_te = cairo.Context.text_extents
cairo.Context.text_extents = lambda self, t: _TE(*_orig_te(self, t))

BG = (0, 16, 8)
PANEL = (33, 45, 49)
TILE = (40, 53, 58)
MINT = (29, 233, 182)
YELLOW = (245, 196, 0)
WHITE = (255, 255, 255)
RED = (230, 40, 40)
LINE = (78, 98, 104)

def q565(c):
    return (c[0] & 0xF8 | c[0] >> 5, c[1] & 0xFC | c[1] >> 6, c[2] & 0xF8 | c[2] >> 5)


BG, PANEL, TILE = q565(BG), q565(PANEL), q565(TILE)

SCALES = {"480": 1.0, "800": 5.0 / 3.0}


def rgb(c, a=1.0):
    return (c[0] / 255, c[1] / 255, c[2] / 255, a)


def surface(w, h, s):
    W, H = max(1, round(w * s)), max(1, round(h * s))
    surf = cairo.ImageSurface(cairo.FORMAT_ARGB32, W, H)
    ctx = cairo.Context(surf)
    ctx.scale(s, s)
    ctx.set_line_cap(cairo.LINE_CAP_ROUND)
    ctx.set_line_join(cairo.LINE_JOIN_ROUND)
    return surf, ctx


def save(surf, path, opaque):
    import numpy as np
    surf.flush()
    W, H = surf.get_width(), surf.get_height()
    a = np.frombuffer(bytes(surf.get_data()), np.uint8).reshape(H, surf.get_stride() // 4, 4)[:, :W]
    b, g, r, al = [a[..., i].astype(np.float32) for i in range(4)]
    if opaque:
        Image.fromarray(np.dstack([r, g, b]).astype(np.uint8), "RGB").save(path)
        return
    m = np.where(al > 0, 255.0 / np.maximum(al, 1), 0)
    out = np.dstack([np.clip(r * m, 0, 255), np.clip(g * m, 0, 255), np.clip(b * m, 0, 255), al]).astype(np.uint8)
    Image.fromarray(out, "RGBA").save(path)


def rrect(ctx, x, y, w, h, r):
    ctx.new_sub_path()
    ctx.arc(x + w - r, y + r, r, -math.pi / 2, 0)
    ctx.arc(x + w - r, y + h - r, r, 0, math.pi / 2)
    ctx.arc(x + r, y + h - r, r, math.pi / 2, math.pi)
    ctx.arc(x + r, y + r, r, math.pi, 1.5 * math.pi)
    ctx.close_path()


def fill_bg(ctx, w, h, c):
    ctx.set_source_rgba(*rgb(c))
    ctx.rectangle(0, 0, w, h)
    ctx.fill()


# ---------------------------------------------------------------- plane art
def draw_plane(ctx, w, h):
    """Original stylised high-wing trainer, 3/4 top view, white & blue."""
    fill_bg(ctx, w, h, PANEL)
    cx, cy = w / 2, h / 2 + 4
    ctx.save()
    ctx.translate(cx, cy - 4)
    ctx.rotate(math.radians(152))
    ctx.scale(0.64, 0.64)
    ctx.translate(-14, 0)
    # soft ground shadow
    sh = cairo.RadialGradient(6, 22, 4, 6, 22, 80)
    sh.add_color_stop_rgba(0, 0, 0, 0, 0.35)
    sh.add_color_stop_rgba(1, 0, 0, 0, 0)
    ctx.save(); ctx.scale(1, 0.35); ctx.arc(6, 60, 80, 0, 2 * math.pi); ctx.set_source(sh); ctx.fill(); ctx.restore()

    blue = (24, 120, 214)
    dblue = (12, 64, 130)

    def white_grad(x0, y0, x1, y1):
        g = cairo.LinearGradient(x0, y0, x1, y1)
        g.add_color_stop_rgba(0, 1, 1, 1, 1)
        g.add_color_stop_rgba(1, 0.80, 0.86, 0.90, 1)
        return g

    # horizontal stabiliser (rear)
    ctx.move_to(-70, -4); ctx.line_to(-56, -26); ctx.line_to(-48, -26); ctx.line_to(-50, -4)
    ctx.line_to(-48, 18); ctx.line_to(-56, 18); ctx.close_path()
    ctx.set_source(white_grad(-70, -26, -48, 18)); ctx.fill_preserve()
    ctx.set_source_rgba(*rgb((150, 165, 175))); ctx.set_line_width(0.6); ctx.stroke()
    for yy in (-26, 18):
        ctx.rectangle(-57, yy - (0 if yy < 0 else 4), 9, 4); ctx.set_source_rgba(*rgb(blue)); ctx.fill()

    # fuselage
    ctx.move_to(70, -1)
    ctx.curve_to(66, -9, 40, -10, 20, -9)
    ctx.line_to(-62, -3); ctx.line_to(-66, 0); ctx.line_to(-62, 3)
    ctx.line_to(20, 9); ctx.curve_to(40, 10, 66, 9, 70, 1); ctx.close_path()
    g = cairo.LinearGradient(0, -10, 0, 10)
    g.add_color_stop_rgba(0, 1, 1, 1, 1); g.add_color_stop_rgba(0.55, 0.93, 0.95, 0.97, 1)
    g.add_color_stop_rgba(1, 0.70, 0.76, 0.82, 1)
    ctx.set_source(g); ctx.fill_preserve()
    ctx.set_source_rgba(*rgb((140, 150, 160))); ctx.set_line_width(0.7); ctx.stroke()
    # fuselage stripes
    ctx.move_to(64, 2); ctx.line_to(-60, 1.5); ctx.set_line_width(2.4); ctx.set_source_rgba(*rgb(blue)); ctx.stroke()
    ctx.move_to(50, -2.5); ctx.line_to(-40, -1.5); ctx.set_line_width(1.2); ctx.set_source_rgba(*rgb(YELLOW)); ctx.stroke()
    # vertical fin seen from above
    ctx.move_to(-46, 0); ctx.line_to(-68, 0); ctx.set_line_width(3.2); ctx.set_source_rgba(*rgb(dblue)); ctx.stroke()
    ctx.move_to(-48, 0); ctx.line_to(-66, 0); ctx.set_line_width(1.4); ctx.set_source_rgba(*rgb(YELLOW)); ctx.stroke()

    # main wing
    ctx.move_to(30, -84); ctx.line_to(46, -84); ctx.line_to(48, 84); ctx.line_to(32, 84); ctx.close_path()
    ctx.set_source(white_grad(30, -84, 48, 84)); ctx.fill_preserve()
    ctx.set_source_rgba(*rgb((140, 150, 160))); ctx.set_line_width(0.7); ctx.stroke()
    # leading edge blue band + tips
    ctx.move_to(46.3, -84); ctx.line_to(48.3, 84); ctx.set_line_width(3.5); ctx.set_source_rgba(*rgb(blue)); ctx.stroke()
    for sgn in (-1, 1):
        ctx.rectangle(30, sgn * 84 - (0 if sgn < 0 else 10), 18, 10); ctx.set_source_rgba(*rgb(blue)); ctx.fill()
    # ailerons hinge lines
    ctx.set_line_width(0.5); ctx.set_source_rgba(*rgb((150, 160, 170)))
    for sgn in (-1, 1):
        ctx.move_to(35, sgn * 40); ctx.line_to(35.6, sgn * 74); ctx.stroke()

    # canopy
    ctx.move_to(58, -5); ctx.curve_to(54, -7, 46, -7, 44, -6); ctx.line_to(44, 6); ctx.curve_to(46, 7, 54, 7, 58, 5); ctx.close_path()
    g = cairo.LinearGradient(44, -6, 58, 6)
    g.add_color_stop_rgba(0, *rgb((20, 40, 70))[:3], 1); g.add_color_stop_rgba(0.5, *rgb((60, 110, 170))[:3], 1)
    g.add_color_stop_rgba(1, *rgb((15, 30, 55))[:3], 1)
    ctx.set_source(g); ctx.fill()
    # spinner + prop disc
    ctx.save(); ctx.translate(72, 0); ctx.scale(0.22, 1)
    ctx.arc(0, 0, 26, 0, 2 * math.pi); ctx.set_source_rgba(0.75, 0.8, 0.85, 0.22); ctx.fill(); ctx.restore()
    ctx.move_to(72, -24); ctx.line_to(72, 24); ctx.set_line_width(1.6); ctx.set_source_rgba(0.12, 0.12, 0.14, 0.9); ctx.stroke()
    ctx.arc(72, 0, 3.2, 0, 2 * math.pi); ctx.set_source_rgba(*rgb((220, 225, 230))); ctx.fill()
    ctx.restore()


# ---------------------------------------------------------- radio silhouette
def draw_radio(ctx, w, h):
    """RadioMaster TX16S front view (layout per the Quick Start Guide)."""
    fill_bg(ctx, w, h, BG)
    ox, oy = geom.RADIO_ORIGIN
    ctx.translate(-ox, -oy)
    G = geom.LEFT
    body_hi, body_lo = (14, 38, 30), (7, 24, 19)

    def stroke(c=LINE, lw=1.2):
        ctx.set_source_rgba(*rgb(c)); ctx.set_line_width(lw); ctx.stroke()

    # antenna (top right of the handle)
    ctx.save(); ctx.translate(276, 30); ctx.rotate(math.radians(32))
    rrect(ctx, -2.5, -16, 5, 18, 2.5); ctx.set_source_rgba(*rgb((20, 44, 36))); ctx.fill_preserve(); stroke(lw=0.9)
    ctx.restore()
    # carry handle
    ctx.move_to(198, 52); ctx.curve_to(198, 30, 206, 26, 240, 26); ctx.curve_to(274, 26, 282, 30, 282, 52)
    ctx.line_to(272, 52); ctx.curve_to(272, 37, 266, 35, 240, 35); ctx.curve_to(214, 35, 208, 37, 208, 52); ctx.close_path()
    ctx.set_source_rgba(*rgb((10, 30, 24))); ctx.fill_preserve(); stroke(lw=1.0)

    # main body
    ctx.move_to(148, 46)
    ctx.curve_to(124, 46, 108, 56, 104, 74)      # left shoulder
    ctx.line_to(110, 160)
    ctx.curve_to(112, 176, 126, 186, 132, 196)
    ctx.line_to(134, 236)
    ctx.curve_to(134, 247, 142, 251, 152, 251)
    ctx.line_to(328, 251)
    ctx.curve_to(338, 251, 346, 247, 346, 236)
    ctx.line_to(348, 196)
    ctx.curve_to(354, 186, 368, 176, 370, 160)
    ctx.line_to(376, 74)
    ctx.curve_to(372, 56, 356, 46, 332, 46)
    ctx.curve_to(300, 46, 290, 58, 240, 58)
    ctx.curve_to(190, 58, 180, 46, 148, 46)
    ctx.close_path()
    g = cairo.LinearGradient(0, 46, 0, 251)
    g.add_color_stop_rgba(0, *rgb(body_hi)[:3], 1); g.add_color_stop_rgba(1, *rgb(body_lo)[:3], 1)
    ctx.set_source(g); ctx.fill_preserve(); stroke(lw=1.5)

    # top deck line + RADIOMASTER band
    ctx.move_to(116, 70); ctx.curve_to(170, 62, 200, 66, 240, 66); ctx.curve_to(280, 66, 310, 62, 364, 70)
    stroke((44, 62, 66), 0.8)

    # gimbal face plate
    rrect(ctx, 122, 80, 236, 82, 12); stroke((48, 66, 70), 0.8)

    # switches (slots)
    for name, x, y, kind in G["switches"]:
        rrect(ctx, x - 4.5, y - 10, 9, 20, 4.5)
        ctx.set_source_rgba(*rgb((4, 16, 12))); ctx.fill_preserve(); stroke(lw=0.9)

    # dials S1/S2
    for name, px, py in G["pots"]:
        ctx.arc(px, py, 8.5, 0, 2 * math.pi)
        rg = cairo.RadialGradient(px - 3, py - 3, 1, px, py, 9)
        rg.add_color_stop_rgba(0, 0.36, 0.42, 0.44, 1); rg.add_color_stop_rgba(1, 0.10, 0.14, 0.15, 1)
        ctx.set_source(rg); ctx.fill_preserve(); stroke(lw=1.0)
        for k in range(16):
            a = k * math.pi / 8
            ctx.move_to(px + 6.5 * math.cos(a), py + 6.5 * math.sin(a)); ctx.line_to(px + 8.5 * math.cos(a), py + 8.5 * math.sin(a))
        ctx.set_source_rgba(0, 0, 0, 0.55); ctx.set_line_width(0.7); ctx.stroke()

    # 6POS buttons (MK2 only)
    cx, cy, sp = G["sixpos"]
    for i in range(6 if CURRENT_SCALE == 1.0 else 0):
        bx = cx + (i - 2.5) * sp
        rrect(ctx, bx - 4.5, cy - 3, 9, 6, 1.5)
        ctx.set_source_rgba(*rgb((14, 38, 30))); ctx.fill_preserve(); stroke(lw=0.6)

    # side sliders
    for sx, sy, _, hl in G["sliders"]:
        rrect(ctx, sx - 3, sy - hl, 6, 2 * hl, 3)
        ctx.set_source_rgba(*rgb((4, 16, 12))); ctx.fill_preserve(); stroke(lw=0.8)

    # gimbals
    for cx, cy, hs, _, _ in G["gimbals"]:
        rrect(ctx, cx - hs - 5, cy - hs - 5, 2 * hs + 10, 2 * hs + 10, 7)
        ctx.set_source_rgba(*rgb((4, 15, 11))); ctx.fill_preserve(); stroke(lw=1.2)
        ctx.arc(cx, cy, hs - 1, 0, 2 * math.pi); stroke((36, 50, 54), 0.7)
        ctx.move_to(cx - hs + 4, cy); ctx.line_to(cx + hs - 4, cy)
        ctx.move_to(cx, cy - hs + 4); ctx.line_to(cx, cy + hs - 4)
        stroke((30, 44, 48), 0.6)

    # trims
    for tx, ty, o, _, hl in G["trims"]:
        if o == "h":
            rrect(ctx, tx - hl, ty - 3.5, 2 * hl, 7, 3.5)
        else:
            rrect(ctx, tx - 3.5, ty - hl, 7, 2 * hl, 3.5)
        ctx.set_source_rgba(*rgb((10, 30, 24))); ctx.fill_preserve(); stroke(lw=0.8)

    # TX16S badge + power button
    lx, ly = G["logo"]
    rrect(ctx, lx - 16, ly - 6, 32, 12, 2); ctx.set_source_rgba(*rgb((20, 40, 34))); ctx.fill_preserve(); stroke(lw=0.7)
    ctx.select_font_face("DejaVu Sans", cairo.FONT_SLANT_NORMAL, cairo.FONT_WEIGHT_BOLD)
    ctx.set_font_size(7); te = ctx.text_extents("TX16S")
    ctx.move_to(lx - te.width / 2 - te.x_bearing, ly + 2.6); ctx.set_source_rgba(0.6, 0.7, 0.72, 1); ctx.show_text("TX16S")
    px, py = G["power"]
    ctx.new_sub_path(); ctx.arc(px, py, 5, 0, 2 * math.pi); stroke(lw=0.9)
    ctx.new_sub_path(); ctx.arc(px, py, 2.4, math.radians(-60), math.radians(240)); stroke((120, 140, 144), 0.8)
    # lanyard loop
    ctx.arc(240, 140, 7, 0, 2 * math.pi); ctx.set_source_rgba(*rgb((10, 30, 24))); ctx.fill_preserve(); stroke(lw=0.9)

    # screen
    x, y, sw, sh = G["screen"]
    rrect(ctx, x - 3, y - 3, sw + 6, sh + 6, 4); ctx.set_source_rgba(*rgb((4, 12, 10))); ctx.fill_preserve(); stroke(lw=0.9)
    rrect(ctx, x, y, sw, sh, 2)
    g = cairo.LinearGradient(x, y, x + sw, y + sh)
    g.add_color_stop_rgba(0, *rgb((26, 46, 52))[:3], 1); g.add_color_stop_rgba(1, *rgb((6, 14, 16))[:3], 1)
    ctx.set_source(g); ctx.fill()
    ctx.move_to(x + 8, y + sh - 4); ctx.line_to(x + sw * 0.5, y + 4)
    ctx.set_source_rgba(1, 1, 1, 0.05); ctx.set_line_width(14); ctx.stroke()

    # keys left / right of the screen + scroll wheel
    ctx.select_font_face("DejaVu Sans", cairo.FONT_SLANT_NORMAL, cairo.FONT_WEIGHT_BOLD)
    ctx.set_font_size(4.6)
    for name, kx, ky in G["keys_left"] + G["keys_right"]:
        rrect(ctx, kx - 10, ky - 4.5, 20, 9, 2.5); ctx.set_source_rgba(*rgb((16, 36, 30))); ctx.fill_preserve(); stroke(lw=0.6)
        te = ctx.text_extents(name)
        ctx.move_to(kx - te.width / 2 - te.x_bearing, ky + 1.7); ctx.set_source_rgba(0.55, 0.65, 0.68, 1); ctx.show_text(name)
    wx, wy, ww, wh = G["wheel"]
    rrect(ctx, wx - ww / 2, wy, ww, wh, 4); ctx.set_source_rgba(*rgb((6, 18, 14))); ctx.fill_preserve(); stroke(lw=0.8)
    for k in range(1, 12):
        ctx.move_to(wx - ww / 2 + 2, wy + k * wh / 12); ctx.line_to(wx + ww / 2 - 2, wy + k * wh / 12)
    stroke((40, 56, 60), 0.6)


# ------------------------------------------------------------------- icons
def icon_lock(ctx, w, h, color, closed):
    ctx.set_source_rgba(*rgb(color))
    rrect(ctx, 1.5, 7, w - 3, h - 8, 1.6); ctx.fill()
    ctx.set_line_width(1.9)
    if closed:
        ctx.arc(w / 2, 7, 4.2, math.pi, 2 * math.pi)
        ctx.stroke()
    else:
        ctx.arc(w / 2 + 0, 6.2, 4.2, math.pi, 1.85 * math.pi)
        ctx.stroke()
        ctx.move_to(w / 2 - 4.2, 6.2); ctx.line_to(w / 2 - 4.2, 7.5); ctx.stroke()
    ctx.set_source_rgba(0, 0, 0, 1)
    ctx.set_operator(cairo.OPERATOR_CLEAR)
    ctx.arc(w / 2, 11.2, 1.5, 0, 2 * math.pi); ctx.fill()
    ctx.rectangle(w / 2 - 0.6, 11.5, 1.2, 2.6); ctx.fill()
    ctx.set_operator(cairo.OPERATOR_OVER)


def icon_rxchip(ctx, w, h):
    fill_bg(ctx, w, h, PANEL)
    ctx.set_source_rgba(*rgb(WHITE)); ctx.set_line_width(1.3)
    rrect(ctx, 4, 6, 16, 15, 1.5); ctx.stroke()
    for i in range(5):
        x = 6.5 + i * 2.75
        ctx.move_to(x, 2.5); ctx.line_to(x, 6); ctx.stroke()
    rrect(ctx, 6.5, 12, 11, 7, 1)
    ctx.set_source_rgba(*rgb(MINT)); ctx.fill()
    ctx.select_font_face("DejaVu Sans", cairo.FONT_SLANT_NORMAL, cairo.FONT_WEIGHT_BOLD)
    ctx.set_font_size(5.6); ctx.set_source_rgba(*rgb(PANEL))
    te = ctx.text_extents("RX"); ctx.move_to(12 - te.width / 2 - te.x_bearing, 17.6); ctx.show_text("RX")
    ctx.set_source_rgba(*rgb(WHITE))
    ctx.move_to(6, 8.6); ctx.line_to(18, 8.6); ctx.set_line_width(0.8); ctx.stroke()


def icon_user(ctx, w, h):
    fill_bg(ctx, w, h, PANEL)
    ctx.set_source_rgba(*rgb(WHITE)); ctx.set_line_width(1.5)
    ctx.arc(10, 6.5, 4, 0, 2 * math.pi); ctx.stroke()
    ctx.arc(10, 21, 8, math.pi * 1.08, math.pi * 1.62); ctx.stroke()
    ctx.arc(17.5, 17.5, 5.2, 0, 2 * math.pi); ctx.set_source_rgba(*rgb((30, 200, 120))); ctx.fill()
    ctx.set_source_rgba(1, 1, 1, 1); ctx.set_line_width(1.5)
    ctx.move_to(17.5, 14.8); ctx.line_to(17.5, 20.2); ctx.move_to(14.8, 17.5); ctx.line_to(20.2, 17.5); ctx.stroke()


def icon_thrcut(ctx, w, h):
    fill_bg(ctx, w, h, BG)
    ctx.set_source_rgba(*rgb(YELLOW)); ctx.set_line_width(1.5)
    ctx.arc(w / 2, h / 2, w / 2 - 1.2, 0, 2 * math.pi); ctx.stroke()
    # engine block
    ctx.rectangle(5, 7, 8, 6); ctx.stroke()
    ctx.move_to(7, 7); ctx.line_to(7, 5); ctx.line_to(11, 5); ctx.line_to(11, 7); ctx.stroke()
    ctx.move_to(13, 9); ctx.line_to(14.5, 9); ctx.line_to(14.5, 11); ctx.line_to(13, 11); ctx.stroke()
    ctx.move_to(3.6, 15); ctx.line_to(14.4, 3.6); ctx.stroke()


def icon_idleup(ctx, w, h):
    fill_bg(ctx, w, h, BG)
    ctx.set_source_rgba(*rgb(YELLOW)); ctx.set_line_width(1.5)
    ctx.arc(w / 2, h / 2, w / 2 - 1.2, 0, 2 * math.pi); ctx.stroke()
    ctx.arc(w / 2, h / 2 + 2, 5, math.pi * 1.0, math.pi * 2.0); ctx.stroke()
    ctx.move_to(w / 2, h / 2 + 2); ctx.line_to(w / 2 + 3.4, h / 2 - 2.2); ctx.stroke()
    ctx.move_to(5, 13.5); ctx.line_to(13, 13.5); ctx.stroke()


def icon_mute(ctx, w, h):
    fill_bg(ctx, w, h, BG)
    ctx.set_source_rgba(*rgb(YELLOW)); ctx.set_line_width(1.4)
    ctx.move_to(3, 7); ctx.line_to(6, 7); ctx.line_to(10, 3.5); ctx.line_to(10, 14.5); ctx.line_to(6, 11); ctx.line_to(3, 11); ctx.close_path(); ctx.stroke()
    ctx.move_to(12.5, 7); ctx.line_to(16, 11); ctx.move_to(16, 7); ctx.line_to(12.5, 11); ctx.stroke()


# app tiles -------------------------------------------------------------
TILE_MODE = "full"     # "full" | "glyph" (no background: used for the soft shadow pass)


def tile(ctx, w, h):
    """PL18 app tile: rounded slate face, soft vertical light, top highlight, hairline edge."""
    if TILE_MODE != "glyph":
        fill_bg(ctx, w, h, BG)
        r = 10
        rrect(ctx, 1, 1, w - 2, h - 2, r)
        g = cairo.LinearGradient(0, 1, 0, h - 1)
        g.add_color_stop_rgba(0.00, *rgb((60, 77, 84))[:3], 1)
        g.add_color_stop_rgba(0.45, *rgb((41, 54, 59))[:3], 1)
        g.add_color_stop_rgba(1.00, *rgb((25, 34, 38))[:3], 1)
        ctx.set_source(g); ctx.fill()
        # soft mint bloom from the bottom (very subtle, PL18 accent)
        rg = cairo.RadialGradient(w / 2, h + 6, 2, w / 2, h + 6, h * 0.9)
        rg.add_color_stop_rgba(0, *rgb(MINT)[:3], 0.10)
        rg.add_color_stop_rgba(1, *rgb(MINT)[:3], 0.0)
        rrect(ctx, 1, 1, w - 2, h - 2, r); ctx.set_source(rg); ctx.fill()
        # hairline edge + top highlight
        ctx.set_line_width(1.0)
        rrect(ctx, 1.5, 1.5, w - 3, h - 3, r - 0.5)
        ctx.set_source_rgba(1, 1, 1, 0.07); ctx.stroke()
        ctx.move_to(1 + r, 2.2); ctx.line_to(w - 1 - r, 2.2)
        ctx.set_source_rgba(1, 1, 1, 0.22); ctx.stroke()
    ctx.set_source_rgba(*rgb(WHITE)); ctx.set_line_width(2.2)


def app_servos(ctx, w, h):
    tile(ctx, w, h)
    for i, k in enumerate((0.35, 0.65, 0.45)):
        x = 13 + i * 9
        ctx.move_to(x, 11); ctx.line_to(x, 33); ctx.stroke()
        ctx.rectangle(x - 3, 11 + 22 * k - 2, 6, 4); ctx.fill()


def app_sensor(ctx, w, h):
    tile(ctx, w, h)
    rrect(ctx, 13, 13, 18, 18, 2.5); ctx.stroke()
    ctx.rectangle(18, 18, 8, 8); ctx.stroke()
    ctx.set_line_width(1.6)
    for i in range(3):
        o = 17 + i * 5
        for a, b, c, d in ((o, 9, o, 13), (o, 31, o, 35), (9, o, 13, o), (31, o, 35, o)):
            ctx.move_to(a, b); ctx.line_to(c, d)
    ctx.stroke()


def app_timer(ctx, w, h):
    tile(ctx, w, h)
    ctx.arc(22, 24, 10, 0, 2 * math.pi); ctx.stroke()
    ctx.move_to(22, 24); ctx.line_to(22, 18); ctx.stroke()
    ctx.move_to(19, 10.5); ctx.line_to(25, 10.5); ctx.move_to(22, 10.5); ctx.line_to(22, 14); ctx.stroke()


def app_trims(ctx, w, h):
    tile(ctx, w, h)
    rrect(ctx, 10, 16, 24, 6, 3); ctx.stroke()
    rrect(ctx, 10, 26, 24, 6, 3); ctx.stroke()
    ctx.set_source_rgba(*rgb(MINT))
    ctx.rectangle(24, 15, 3, 8); ctx.fill(); ctx.rectangle(15, 25, 3, 8); ctx.fill()


def app_switch(ctx, w, h):
    tile(ctx, w, h)
    rrect(ctx, 10, 17, 24, 11, 5.5); ctx.stroke()
    ctx.arc(28.5, 22.5, 3.5, 0, 2 * math.pi); ctx.set_source_rgba(*rgb(MINT)); ctx.fill()
    ctx.set_source_rgba(*rgb(WHITE))
    ctx.move_to(14, 34); ctx.line_to(30, 34); ctx.stroke()


def app_rf(ctx, w, h):
    tile(ctx, w, h)
    ctx.arc(22, 22, 9, 0, 2 * math.pi); ctx.stroke()
    ctx.set_line_width(1.8)
    for r in (13, 16):
        ctx.arc(22, 22, r, math.radians(-50), math.radians(50)); ctx.stroke()
        ctx.arc(22, 22, r, math.radians(130), math.radians(230)); ctx.stroke()
    ctx.select_font_face("DejaVu Sans", cairo.FONT_SLANT_NORMAL, cairo.FONT_WEIGHT_BOLD)
    ctx.set_font_size(7.5)
    te = ctx.text_extents("RF"); ctx.move_to(22 - te.width / 2 - te.x_bearing, 25); ctx.show_text("RF")


def app_gauge(ctx, w, h):
    tile(ctx, w, h)
    ctx.arc(22, 26, 12, math.radians(200), math.radians(340)); ctx.stroke()
    ctx.set_line_width(1.4)
    for k in range(6):
        a = math.radians(200 + k * 28)
        ctx.move_to(22 + 9 * math.cos(a), 26 + 9 * math.sin(a)); ctx.line_to(22 + 12 * math.cos(a), 26 + 12 * math.sin(a))
    ctx.stroke()
    ctx.set_source_rgba(*rgb(RED)); ctx.set_line_width(2)
    ctx.move_to(22, 26); ctx.line_to(29, 18); ctx.stroke()
    ctx.set_source_rgba(*rgb(WHITE)); ctx.arc(22, 26, 2, 0, 2 * math.pi); ctx.fill()


def app_about(ctx, w, h):
    tile(ctx, w, h)
    ctx.arc(22, 22, 11, 0, 2 * math.pi); ctx.stroke()
    ctx.select_font_face("DejaVu Sans", cairo.FONT_SLANT_NORMAL, cairo.FONT_WEIGHT_BOLD)
    ctx.set_font_size(14)
    te = ctx.text_extents("?"); ctx.move_to(22 - te.width / 2 - te.x_bearing, 27); ctx.show_text("?")


def app_model(ctx, w, h):
    tile(ctx, w, h)
    ctx.move_to(22, 9); ctx.line_to(22, 35); ctx.stroke()
    ctx.move_to(9, 20); ctx.line_to(35, 20); ctx.stroke()
    ctx.move_to(15, 32); ctx.line_to(29, 32); ctx.stroke()
    ctx.arc(22, 22, 3, 0, 2 * math.pi); ctx.fill()


def app_ctrl(ctx, w, h):
    tile(ctx, w, h)
    rrect(ctx, 9, 13, 26, 20, 4); ctx.stroke()
    ctx.arc(16, 23, 3.5, 0, 2 * math.pi); ctx.stroke()
    ctx.arc(28, 23, 3.5, 0, 2 * math.pi); ctx.stroke()
    ctx.set_source_rgba(*rgb(MINT)); ctx.arc(16, 23, 1.6, 0, 2 * math.pi); ctx.fill(); ctx.arc(28, 23, 1.6, 0, 2 * math.pi); ctx.fill()


# gauge scale --------------------------------------------------------------
GAUGE_W, GAUGE_H = 196, 30
GAUGE_R = 150   # arc radius, centre below the bitmap
GAUGE_SPAN = 34  # +- degrees


def draw_gauge_scale(ctx, w, h):
    fill_bg(ctx, w, h, BG)
    cx, cy = w / 2, GAUGE_R + 6
    # translucent band
    ctx.arc(cx, cy, GAUGE_R, math.radians(-90 - GAUGE_SPAN - 2), math.radians(-90 + GAUGE_SPAN + 2))
    ctx.arc_negative(cx, cy, GAUGE_R - 14, math.radians(-90 + GAUGE_SPAN + 2), math.radians(-90 - GAUGE_SPAN - 2))
    ctx.close_path()
    g = cairo.LinearGradient(0, 0, 0, h)
    g.add_color_stop_rgba(0, 1, 1, 1, 0.20); g.add_color_stop_rgba(1, 1, 1, 1, 0.02)
    ctx.set_source(g); ctx.fill()
    ctx.set_source_rgba(1, 1, 1, 0.85); ctx.set_line_width(1.2)
    ctx.arc(cx, cy, GAUGE_R, math.radians(-90 - GAUGE_SPAN - 2), math.radians(-90 + GAUGE_SPAN + 2)); ctx.stroke()
    n = 20
    for k in range(n + 1):
        a = math.radians(-90 - GAUGE_SPAN + k * 2 * GAUGE_SPAN / n)
        L = 9 if k % 5 == 0 else 5
        ctx.set_line_width(1.6 if k % 5 == 0 else 1.0)
        ctx.move_to(cx + GAUGE_R * math.cos(a), cy + GAUGE_R * math.sin(a))
        ctx.line_to(cx + (GAUGE_R - L) * math.cos(a), cy + (GAUGE_R - L) * math.sin(a))
        ctx.stroke()


# theme / splash -------------------------------------------------------------
def speed_stripes(ctx, x, y, w, h, color, n=4, slope=0.45, alpha=1.0):
    for i in range(n):
        yy = y + i * h / n
        hh = h / n * 0.62
        ww = w * (1 - i * 0.16)
        ctx.move_to(x + slope * (h - (yy - y)), yy)
        ctx.line_to(x + ww + slope * (h - (yy - y)), yy)
        ctx.line_to(x + ww + slope * (h - (yy - y + hh)), yy + hh)
        ctx.line_to(x + slope * (h - (yy - y + hh)), yy + hh)
        ctx.close_path()
        ctx.set_source_rgba(*rgb(color, alpha * (1 - i * 0.18)))
        ctx.fill()


def draw_background(ctx, w, h):
    fill_bg(ctx, w, h, BG)
    rg = cairo.RadialGradient(w * 0.5, h * 0.42, 10, w * 0.5, h * 0.5, w * 0.7)
    rg.add_color_stop_rgba(0, *rgb((6, 34, 24))[:3], 1)
    rg.add_color_stop_rgba(1, *rgb((0, 10, 5))[:3], 1)
    ctx.set_source(rg); ctx.rectangle(0, 0, w, h); ctx.fill()
    # faint hex/grid texture lines
    ctx.set_source_rgba(1, 1, 1, 0.025); ctx.set_line_width(0.6)
    for x in range(-int(h), int(w), 14):
        ctx.move_to(x, h); ctx.line_to(x + h * 0.6, 0)
    ctx.stroke()


def draw_splash(ctx, w, h, shutdown=False):
    draw_background(ctx, w, h)
    cx, cy = w / 2, h / 2 - 8
    ctx.select_font_face("Inter", cairo.FONT_SLANT_ITALIC, cairo.FONT_WEIGHT_BOLD)
    ctx.set_font_size(66)
    word = "ULTRA"
    te = ctx.text_extents(word)
    tx = cx - te.width / 2 - te.x_bearing
    ty = cy + te.height / 2
    # glow
    for r, a in ((6, 0.05), (3, 0.09)):
        ctx.move_to(tx, ty); ctx.text_path(word)
        ctx.set_source_rgba(*rgb(MINT, a)); ctx.set_line_width(r * 2); ctx.stroke()
    g = cairo.LinearGradient(0, ty - te.height, 0, ty)
    g.add_color_stop_rgba(0, *rgb((120, 255, 220))[:3], 1)
    g.add_color_stop_rgba(1, *rgb((14, 200, 150))[:3], 1)
    ctx.move_to(tx, ty); ctx.text_path(word); ctx.set_source(g); ctx.fill()
    # speed stripes either side
    speed_stripes(ctx, tx - 150, ty - te.height + 6, 120, te.height - 8, MINT, alpha=0.9)
    speed_stripes(ctx, tx + te.width + 34, ty - te.height + 6, 120, te.height - 8, MINT, alpha=0.9)
    # sub line
    ctx.select_font_face("Inter", cairo.FONT_SLANT_NORMAL, cairo.FONT_WEIGHT_NORMAL)
    ctx.set_font_size(12.5)
    sub = "S Y S T E M   S H U T D O W N" if shutdown else "P L 1 8   U L T R A   O S"
    te2 = ctx.text_extents(sub)
    ctx.move_to(cx - te2.width / 2 - te2.x_bearing, ty + 30)
    ctx.set_source_rgba(0.78, 0.86, 0.88, 1); ctx.show_text(sub)
    ctx.set_font_size(9.5)
    s3 = "v5  ·  EdgeTX  ·  RadioMaster TX16S"
    te3 = ctx.text_extents(s3)
    ctx.move_to(cx - te3.width / 2 - te3.x_bearing, h - 16)
    ctx.set_source_rgba(0.45, 0.55, 0.58, 1); ctx.show_text(s3)
    # thin mint rule
    ctx.move_to(cx - 90, ty + 42); ctx.line_to(cx + 90, ty + 42)
    ctx.set_source_rgba(*rgb(MINT, 0.6)); ctx.set_line_width(0.8); ctx.stroke()


ASSETS = [
    # name, w, h, fn, opaque
    # old top-view "plane" art replaced by model3d.py (mdl_*)
    ("radio", geom.RADIO_SIZE[0], geom.RADIO_SIZE[1], draw_radio, True),
    ("lock_open", 14, 16, lambda c, w, h: icon_lock(c, w, h, (40, 214, 140), False), False),
    ("lock_closed", 14, 16, lambda c, w, h: icon_lock(c, w, h, RED, True), False),
    ("ic_rx", 24, 24, icon_rxchip, True),
    ("ic_user", 24, 24, icon_user, True),
    ("ic_thrcut", 18, 18, icon_thrcut, True),
    ("ic_idleup", 18, 18, icon_idleup, True),
    ("app_servos", 44, 44, app_servos, True),
    ("app_sensor", 44, 44, app_sensor, True),
    ("app_timer", 44, 44, app_timer, True),
    ("app_trims", 44, 44, app_trims, True),
    ("app_switch", 44, 44, app_switch, True),
    ("app_rf", 44, 44, app_rf, True),
    ("app_about", 44, 44, app_about, True),
    ("app_model", 44, 44, app_model, True),
    ("gauge", GAUGE_W, GAUGE_H, draw_gauge_scale, True),
]


# ---- v2 tiles ----------------------------------------------------------------
def _txt(ctx, t, x, y, size, bold=True, color=WHITE):
    ctx.select_font_face("DejaVu Sans", cairo.FONT_SLANT_NORMAL, cairo.FONT_WEIGHT_BOLD if bold else cairo.FONT_WEIGHT_NORMAL)
    ctx.set_font_size(size)
    te = ctx.text_extents(t)
    ctx.move_to(x - te.width / 2 - te.x_bearing, y - te.height / 2 - te.y_bearing)
    ctx.set_source_rgba(*rgb(color)); ctx.show_text(t)
    ctx.set_source_rgba(*rgb(WHITE))


def _plane(ctx, cx, cy, s=1.0, color=WHITE):
    ctx.save(); ctx.translate(cx, cy); ctx.scale(s, s)
    ctx.set_source_rgba(*rgb(color))
    ctx.move_to(0, -12); ctx.line_to(1.6, -9); ctx.line_to(1.6, -3); ctx.line_to(13, 1); ctx.line_to(13, 3.5)
    ctx.line_to(1.6, 1.5); ctx.line_to(1.2, 8); ctx.line_to(5, 10.5); ctx.line_to(5, 12); ctx.line_to(0, 11)
    ctx.line_to(-5, 12); ctx.line_to(-5, 10.5); ctx.line_to(-1.2, 8); ctx.line_to(-1.6, 1.5); ctx.line_to(-13, 3.5)
    ctx.line_to(-13, 1); ctx.line_to(-1.6, -3); ctx.line_to(-1.6, -9); ctx.close_path(); ctx.fill()
    ctx.restore()


def app_reverse(ctx, w, h):
    tile(ctx, w, h)
    ctx.move_to(12, 17); ctx.line_to(32, 17); ctx.stroke(); ctx.move_to(27, 12); ctx.line_to(32, 17); ctx.line_to(27, 22); ctx.stroke()
    ctx.move_to(32, 28); ctx.line_to(12, 28); ctx.stroke(); ctx.move_to(17, 23); ctx.line_to(12, 28); ctx.line_to(17, 33); ctx.stroke()


def app_route(ctx, w, h):
    tile(ctx, w, h)
    ctx.move_to(9, 22); ctx.line_to(35, 22); ctx.stroke()
    for x in (11, 33):
        ctx.move_to(x, 14); ctx.line_to(x, 30); ctx.stroke()
    ctx.set_source_rgba(*rgb(MINT)); ctx.arc(22, 22, 3.5, 0, 2 * math.pi); ctx.fill()


def app_subtrim(ctx, w, h):
    tile(ctx, w, h)
    ctx.arc(22, 22, 11, math.radians(200), math.radians(340)); ctx.stroke()
    ctx.move_to(22, 26); ctx.line_to(22, 12); ctx.stroke()
    ctx.set_source_rgba(*rgb(MINT)); ctx.move_to(22, 26); ctx.line_to(27, 13); ctx.set_line_width(2); ctx.stroke()
    _txt(ctx, "+/-", 22, 33, 7.5)


def app_assign(ctx, w, h):
    tile(ctx, w, h)
    rrect(ctx, 10, 12, 10, 20, 3); ctx.stroke()
    ctx.move_to(15, 16); ctx.line_to(15, 22); ctx.stroke()
    ctx.move_to(22, 22); ctx.line_to(32, 22); ctx.stroke(); ctx.move_to(28, 18); ctx.line_to(32, 22); ctx.line_to(28, 26); ctx.stroke()
    _txt(ctx, "CH", 33, 13, 6.5, color=MINT)


def app_condition(ctx, w, h):
    tile(ctx, w, h)
    for i, y in enumerate((14, 22, 30)):
        ctx.move_to(12, y); ctx.line_to(32, y); ctx.set_line_width(1.6); ctx.stroke()
        ctx.arc(14 + i * 8, y, 3, 0, 2 * math.pi)
        ctx.set_source_rgba(*rgb(MINT if i == 1 else WHITE)); ctx.fill(); ctx.set_source_rgba(*rgb(WHITE))


def app_afr(ctx, w, h):
    tile(ctx, w, h)
    rrect(ctx, 10, 10, 24, 24, 3); ctx.set_line_width(1.4); ctx.stroke()
    ctx.move_to(10, 34); ctx.curve_to(22, 34, 22, 10, 34, 10); ctx.set_source_rgba(*rgb(MINT)); ctx.set_line_width(2.2); ctx.stroke()


def app_dr(ctx, w, h):
    tile(ctx, w, h)
    _txt(ctx, "DR", 22, 19, 13)
    ctx.move_to(11, 30); ctx.line_to(33, 30); ctx.set_line_width(1.4); ctx.stroke()
    ctx.move_to(11, 30); ctx.line_to(14, 27); ctx.move_to(33, 30); ctx.line_to(30, 27); ctx.stroke()


def app_mixes(ctx, w, h):
    tile(ctx, w, h)
    rrect(ctx, 8, 12, 12, 7, 3); ctx.stroke(); rrect(ctx, 24, 12, 12, 7, 3); ctx.stroke()
    ctx.move_to(14, 19); ctx.line_to(22, 27); ctx.line_to(30, 19); ctx.stroke()
    ctx.move_to(22, 27); ctx.line_to(22, 33); ctx.stroke()
    ctx.set_source_rgba(*rgb(MINT)); ctx.arc(22, 27, 2.6, 0, 2 * math.pi); ctx.fill()


def app_speed(ctx, w, h):
    tile(ctx, w, h)
    ctx.arc(22, 25, 11, math.radians(180), math.radians(360)); ctx.stroke()
    ctx.set_source_rgba(*rgb(MINT)); ctx.move_to(22, 25); ctx.line_to(14, 18); ctx.stroke()
    ctx.set_source_rgba(*rgb(WHITE)); ctx.arc(22, 25, 2, 0, 2 * math.pi); ctx.fill()
    ctx.move_to(10, 31); ctx.line_to(34, 31); ctx.set_line_width(1.4); ctx.stroke()


def app_thrcurve(ctx, w, h):
    tile(ctx, w, h)
    ctx.set_line_width(1.2); ctx.move_to(10, 34); ctx.line_to(34, 34); ctx.move_to(10, 34); ctx.line_to(10, 10); ctx.stroke()
    pts = [(10, 34), (16, 26), (22, 22), (28, 16), (34, 10)]
    ctx.move_to(*pts[0])
    for p in pts[1:]: ctx.line_to(*p)
    ctx.set_source_rgba(*rgb(MINT)); ctx.set_line_width(2); ctx.stroke()
    for p in pts:
        ctx.arc(p[0], p[1], 1.8, 0, 2 * math.pi); ctx.fill()


def app_thrcut(ctx, w, h):
    tile(ctx, w, h)
    rrect(ctx, 12, 16, 16, 12, 1.5); ctx.stroke()
    ctx.move_to(16, 16); ctx.line_to(16, 12); ctx.line_to(24, 12); ctx.line_to(24, 16); ctx.stroke()
    ctx.move_to(28, 20); ctx.line_to(32, 20); ctx.line_to(32, 25); ctx.line_to(28, 25); ctx.stroke()
    ctx.set_source_rgba(*rgb(RED)); ctx.move_to(10, 34); ctx.line_to(34, 10); ctx.set_line_width(2.4); ctx.stroke()


def app_idleup(ctx, w, h):
    tile(ctx, w, h)
    ctx.arc(22, 26, 10, math.radians(180), math.radians(360)); ctx.stroke()
    ctx.move_to(22, 26); ctx.line_to(28, 19); ctx.stroke()
    ctx.set_source_rgba(*rgb(MINT)); ctx.move_to(22, 38); ctx.line_to(22, 30); ctx.stroke()
    ctx.move_to(18, 34); ctx.line_to(22, 30); ctx.line_to(26, 34); ctx.stroke()


def app_curves(ctx, w, h):
    tile(ctx, w, h)
    ctx.set_line_width(1.2); rrect(ctx, 9, 9, 26, 26, 3); ctx.stroke()
    ctx.move_to(9, 30); ctx.curve_to(18, 30, 16, 14, 35, 12); ctx.set_source_rgba(*rgb(MINT)); ctx.set_line_width(2.2); ctx.stroke()
    _txt(ctx, "CV", 26, 29, 7)


def app_aileron(ctx, w, h):
    tile(ctx, w, h)
    _plane(ctx, 22, 22, 1.2)
    ctx.set_source_rgba(*rgb(MINT)); ctx.rectangle(8, 25, 6, 2.4); ctx.fill(); ctx.rectangle(30, 25, 6, 2.4); ctx.fill()


def app_vtail(ctx, w, h):
    tile(ctx, w, h)
    ctx.move_to(12, 12); ctx.line_to(22, 30); ctx.line_to(32, 12); ctx.set_line_width(2.6); ctx.stroke()
    ctx.set_source_rgba(*rgb(MINT)); ctx.move_to(22, 30); ctx.line_to(22, 36); ctx.stroke()


def app_elevon(ctx, w, h):
    tile(ctx, w, h)
    ctx.move_to(22, 9); ctx.line_to(36, 30); ctx.line_to(22, 26); ctx.line_to(8, 30); ctx.close_path(); ctx.fill()
    ctx.set_source_rgba(*rgb(MINT)); ctx.move_to(10, 33); ctx.line_to(18, 30); ctx.move_to(34, 33); ctx.line_to(26, 30); ctx.set_line_width(2.2); ctx.stroke()


def app_flaperon(ctx, w, h):
    tile(ctx, w, h)
    rrect(ctx, 7, 18, 30, 6, 2); ctx.fill()
    ctx.set_source_rgba(*rgb(MINT))
    ctx.move_to(9, 25); ctx.line_to(17, 31); ctx.move_to(35, 25); ctx.line_to(27, 31); ctx.set_line_width(2.4); ctx.stroke()


def app_ls(ctx, w, h):
    tile(ctx, w, h)
    rrect(ctx, 8, 14, 12, 16, 6); ctx.set_line_width(1.6); ctx.stroke()
    rrect(ctx, 24, 14, 12, 16, 6); ctx.stroke()
    ctx.arc(14, 19, 3, 0, 2 * math.pi); ctx.fill()
    ctx.set_source_rgba(*rgb(MINT)); ctx.arc(30, 25, 3, 0, 2 * math.pi); ctx.fill()
    _txt(ctx, "&", 22, 9.5, 8)


def app_general(ctx, w, h):
    tile(ctx, w, h)
    ctx.arc(22, 22, 6, 0, 2 * math.pi); ctx.stroke()
    for k in range(8):
        a = k * math.pi / 4
        ctx.move_to(22 + 9 * math.cos(a), 22 + 9 * math.sin(a)); ctx.line_to(22 + 12.5 * math.cos(a), 22 + 12.5 * math.sin(a))
    ctx.set_line_width(3); ctx.stroke()


def app_sticks(ctx, w, h):
    tile(ctx, w, h)
    ctx.arc(22, 22, 11, 0, 2 * math.pi); ctx.set_line_width(1.6); ctx.stroke()
    ctx.move_to(22, 13); ctx.line_to(22, 31); ctx.move_to(13, 22); ctx.line_to(31, 22); ctx.set_line_width(1); ctx.stroke()
    ctx.set_source_rgba(*rgb(MINT)); ctx.arc(27, 17, 3.5, 0, 2 * math.pi); ctx.fill()


# shortcut strip (on status-bar slate)
BAR = q565((33, 45, 49))


def strip_bg(ctx, w, h):
    fill_bg(ctx, w, h, BAR)
    ctx.set_source_rgba(*rgb(WHITE)); ctx.set_line_width(1.8)


def st_home(ctx, w, h):
    strip_bg(ctx, w, h)
    ctx.move_to(5, 14); ctx.line_to(14, 6); ctx.line_to(23, 14); ctx.stroke()
    ctx.move_to(8, 12); ctx.line_to(8, 23); ctx.line_to(20, 23); ctx.line_to(20, 12); ctx.stroke()
    ctx.move_to(12, 23); ctx.line_to(12, 17); ctx.line_to(16, 17); ctx.line_to(16, 23); ctx.stroke()


def st_model(ctx, w, h):
    strip_bg(ctx, w, h)
    _plane(ctx, 14, 14, 0.85)


def st_basic(ctx, w, h):
    strip_bg(ctx, w, h)
    for x, y in ((5, 5), (15, 5), (5, 15)):
        rrect(ctx, x, y, 8, 8, 2); ctx.stroke()
    ctx.arc(19, 19, 4, 0, 2 * math.pi); ctx.stroke()


def st_system(ctx, w, h):
    strip_bg(ctx, w, h)
    ctx.arc(14, 14, 4, 0, 2 * math.pi); ctx.stroke()
    for k in range(8):
        a = k * math.pi / 4
        ctx.move_to(14 + 6.5 * math.cos(a), 14 + 6.5 * math.sin(a)); ctx.line_to(14 + 9.5 * math.cos(a), 14 + 9.5 * math.sin(a))
    ctx.set_line_width(2.6); ctx.stroke()
    ctx.arc(14, 14, 7, 0, 2 * math.pi); ctx.set_line_width(1.6); ctx.stroke()


V2_ASSETS = [(n, 44, 44, globals()[n], True) for n in (
    "app_reverse", "app_route", "app_subtrim", "app_assign", "app_condition", "app_afr", "app_dr", "app_mixes",
    "app_speed", "app_thrcurve", "app_thrcut", "app_idleup", "app_curves", "app_aileron", "app_vtail", "app_elevon",
    "app_flaperon", "app_ls", "app_general", "app_sticks")] + \
    [(n, 28, 28, globals()[n], True) for n in ("st_home", "st_model", "st_basic", "st_system")]
ASSETS.extend(V2_ASSETS)


# ---- v3 tiles ----------------------------------------------------------------
def _arrow(ctx, x1, y1, x2, y2, head=4):
    ctx.move_to(x1, y1); ctx.line_to(x2, y2); ctx.stroke()
    a = math.atan2(y2 - y1, x2 - x1)
    ctx.move_to(x2, y2); ctx.line_to(x2 - head * math.cos(a - 0.5), y2 - head * math.sin(a - 0.5))
    ctx.move_to(x2, y2); ctx.line_to(x2 - head * math.cos(a + 0.5), y2 - head * math.sin(a + 0.5)); ctx.stroke()


def _mint(ctx): ctx.set_source_rgba(*rgb(MINT))
def _white(ctx): ctx.set_source_rgba(*rgb(WHITE))


def app_modeltype(ctx, w, h):
    tile(ctx, w, h); _plane(ctx, 16, 18, 0.75); _mint(ctx)
    ctx.arc(31, 29, 6, 0, 2 * math.pi); ctx.set_line_width(1.8); ctx.stroke()
    ctx.move_to(31, 25); ctx.line_to(31, 33); ctx.move_to(27, 29); ctx.line_to(35, 29); ctx.stroke()

def app_gps(ctx, w, h):
    tile(ctx, w, h)
    ctx.move_to(22, 36); ctx.curve_to(12, 24, 12, 18, 12, 18); ctx.arc(22, 18, 10, math.pi, 0); ctx.curve_to(32, 18, 32, 24, 22, 36)
    ctx.set_line_width(2); ctx.stroke(); _mint(ctx); ctx.arc(22, 18, 3.5, 0, 2 * math.pi); ctx.fill()

def app_height(ctx, w, h):
    tile(ctx, w, h); ctx.move_to(9, 34); ctx.line_to(17, 22); ctx.line_to(23, 28); ctx.line_to(33, 12); ctx.stroke()
    _mint(ctx); _arrow(ctx, 36, 34, 36, 10, 3.5)

def app_datalog(ctx, w, h):
    tile(ctx, w, h); rrect(ctx, 12, 9, 20, 26, 2); ctx.stroke()
    ctx.set_line_width(1.4)
    for y in (16, 21, 26): ctx.move_to(16, y); ctx.line_to(28, y); ctx.stroke()
    _mint(ctx); ctx.arc(31, 31, 4.5, 0, 2 * math.pi); ctx.fill()

def app_fuel(ctx, w, h):
    tile(ctx, w, h); rrect(ctx, 11, 12, 15, 22, 2); ctx.stroke()
    ctx.move_to(26, 16); ctx.line_to(31, 20); ctx.line_to(31, 30); ctx.stroke()
    _mint(ctx); ctx.rectangle(13, 24, 11, 8); ctx.fill()

def app_alarm(ctx, w, h):
    tile(ctx, w, h)
    ctx.move_to(14, 30); ctx.line_to(14, 21); ctx.arc(22, 21, 8, math.pi, 0); ctx.line_to(30, 30); ctx.close_path(); ctx.stroke()
    ctx.move_to(11, 30); ctx.line_to(33, 30); ctx.stroke(); _mint(ctx); ctx.arc(22, 34, 2.5, 0, 2 * math.pi); ctx.fill()

def app_trainer(ctx, w, h):
    tile(ctx, w, h)
    for cx in (15, 29):
        ctx.arc(cx, 15, 4, 0, 2 * math.pi); ctx.stroke(); ctx.arc(cx, 34, 8, math.pi * 1.1, math.pi * 1.9); ctx.stroke()
    _mint(ctx); _arrow(ctx, 18, 24, 26, 24, 3)

def app_choffset(ctx, w, h):
    tile(ctx, w, h); ctx.move_to(9, 22); ctx.line_to(35, 22); ctx.set_line_width(1.2); ctx.stroke()
    _mint(ctx); ctx.set_line_width(2.2); _arrow(ctx, 22, 22, 22, 11, 3.5); _white(ctx); _txt(ctx, "C1-C9", 22, 31, 6.5)

def app_needle(ctx, w, h):
    tile(ctx, w, h); ctx.move_to(14, 34); ctx.line_to(30, 10); ctx.set_line_width(2.6); ctx.stroke()
    _mint(ctx); ctx.arc(14, 34, 3, 0, 2 * math.pi); ctx.fill(); ctx.rectangle(26, 8, 8, 4); ctx.fill()

def app_flap(ctx, w, h):
    tile(ctx, w, h); rrect(ctx, 7, 15, 24, 7, 3); ctx.fill(); _mint(ctx)
    ctx.move_to(31, 18); ctx.line_to(38, 27); ctx.set_line_width(3); ctx.stroke()

def app_airbrake(ctx, w, h):
    tile(ctx, w, h); rrect(ctx, 6, 22, 32, 5, 2); ctx.fill(); _mint(ctx)
    ctx.move_to(14, 22); ctx.line_to(18, 12); ctx.move_to(26, 22); ctx.line_to(30, 12); ctx.set_line_width(2.4); ctx.stroke()

def app_spoiler(ctx, w, h):
    tile(ctx, w, h); ctx.move_to(6, 28); ctx.curve_to(16, 18, 30, 18, 38, 26); ctx.set_line_width(2.4); ctx.stroke()
    _mint(ctx); ctx.move_to(20, 21); ctx.line_to(26, 11); ctx.stroke()

def app_elevator(ctx, w, h):
    tile(ctx, w, h); rrect(ctx, 8, 20, 22, 5, 2); ctx.fill(); _mint(ctx)
    ctx.move_to(30, 22); ctx.line_to(37, 15); ctx.move_to(30, 22); ctx.line_to(37, 29); ctx.set_line_width(2); ctx.stroke()

def app_rudder(ctx, w, h):
    tile(ctx, w, h); ctx.move_to(16, 34); ctx.line_to(16, 12); ctx.line_to(24, 12); ctx.line_to(26, 34); ctx.close_path(); ctx.fill()
    _mint(ctx); ctx.move_to(26, 34); ctx.line_to(33, 26); ctx.set_line_width(2.6); ctx.stroke()

def app_butterfly(ctx, w, h):
    tile(ctx, w, h); rrect(ctx, 8, 20, 28, 4, 2); ctx.fill(); _mint(ctx); ctx.set_line_width(2.4)
    ctx.move_to(10, 20); ctx.line_to(14, 11); ctx.move_to(34, 20); ctx.line_to(30, 11)
    ctx.move_to(17, 24); ctx.line_to(14, 33); ctx.move_to(27, 24); ctx.line_to(30, 33); ctx.stroke()

def app_attitude(ctx, w, h):
    tile(ctx, w, h); ctx.arc(22, 22, 12, 0, 2 * math.pi); ctx.set_line_width(1.6); ctx.stroke()
    _mint(ctx); ctx.move_to(10, 25); ctx.line_to(34, 19); ctx.set_line_width(2.4); ctx.stroke()
    _white(ctx); ctx.arc(22, 22, 2.2, 0, 2 * math.pi); ctx.fill()

def app_telectl(ctx, w, h):
    tile(ctx, w, h); ctx.set_line_width(1.8)
    for r in (5, 9, 13): ctx.arc(14, 28, r, math.radians(-80), math.radians(-10)); ctx.stroke()
    _mint(ctx); _arrow(ctx, 24, 30, 36, 30, 3.5)

def app_pitchcurve(ctx, w, h):
    tile(ctx, w, h); ctx.set_line_width(1.2); ctx.move_to(10, 22); ctx.line_to(34, 22); ctx.stroke()
    _mint(ctx); ctx.set_line_width(2.2); ctx.move_to(10, 32); ctx.line_to(34, 12); ctx.stroke(); _white(ctx); _txt(ctx, "PIT", 15, 13, 6.5)

def app_swash(ctx, w, h):
    tile(ctx, w, h); ctx.arc(22, 22, 11, 0, 2 * math.pi); ctx.set_line_width(1.8); ctx.stroke()
    _mint(ctx)
    for a in (-90, 30, 150):
        x, y = 22 + 11 * math.cos(math.radians(a)), 22 + 11 * math.sin(math.radians(a)); ctx.arc(x, y, 3, 0, 2 * math.pi); ctx.fill()

def app_thromix(ctx, w, h):
    tile(ctx, w, h); ctx.arc(15, 22, 7, 0, 2 * math.pi); ctx.set_line_width(1.6); ctx.stroke()
    ctx.move_to(15, 15); ctx.line_to(15, 29); ctx.move_to(8, 22); ctx.line_to(22, 22); ctx.stroke()
    _mint(ctx); ctx.set_line_width(2.2); _arrow(ctx, 26, 30, 34, 14, 3.5)

def app_swashring(ctx, w, h):
    tile(ctx, w, h); ctx.arc(22, 22, 12, 0, 2 * math.pi); ctx.set_line_width(2.4); ctx.stroke()
    _mint(ctx); ctx.arc(27, 18, 3.5, 0, 2 * math.pi); ctx.fill()

def app_hover(ctx, w, h):
    tile(ctx, w, h); ctx.move_to(8, 14); ctx.line_to(36, 14); ctx.set_line_width(2); ctx.stroke()
    ctx.move_to(22, 14); ctx.line_to(22, 20); ctx.stroke(); rrect(ctx, 15, 20, 14, 8, 4); ctx.fill()
    _mint(ctx); ctx.set_line_width(1.6); ctx.move_to(10, 34); ctx.line_to(34, 34); ctx.stroke()

def app_gyro(ctx, w, h):
    tile(ctx, w, h); ctx.arc(22, 22, 11, math.radians(20), math.radians(320)); ctx.set_line_width(2); ctx.stroke()
    _mint(ctx); ctx.arc(22, 22, 4, 0, 2 * math.pi); ctx.fill()

def app_governor(ctx, w, h):
    tile(ctx, w, h); ctx.arc(22, 24, 11, math.radians(160), math.radians(380)); ctx.set_line_width(2); ctx.stroke()
    _mint(ctx); ctx.move_to(22, 24); ctx.line_to(30, 16); ctx.stroke(); _white(ctx); _txt(ctx, "RPM", 22, 33, 6.5)

def app_abs(ctx, w, h):
    tile(ctx, w, h); ctx.arc(22, 22, 12, 0, 2 * math.pi); ctx.set_line_width(1.8); ctx.stroke(); _txt(ctx, "ABS", 22, 22, 8.5, color=MINT)

def app_track(ctx, w, h):
    tile(ctx, w, h)
    for x in (9, 27):
        rrect(ctx, x, 9, 8, 26, 3); ctx.set_line_width(1.6); ctx.stroke()
        for y in range(13, 33, 5): ctx.move_to(x + 1, y); ctx.line_to(x + 7, y); ctx.stroke()
    _mint(ctx); _arrow(ctx, 18, 22, 26, 22, 3)

def app_englock(ctx, w, h):
    tile(ctx, w, h); rrect(ctx, 13, 20, 18, 14, 2); ctx.fill()
    ctx.arc(22, 20, 6, math.pi, 2 * math.pi); ctx.set_line_width(2.4); ctx.stroke()
    _mint(ctx); ctx.arc(22, 27, 2.4, 0, 2 * math.pi); ctx.fill()

def app_dualengine(ctx, w, h):
    tile(ctx, w, h)
    for cx in (15, 29):
        ctx.arc(cx, 22, 6, 0, 2 * math.pi); ctx.set_line_width(1.8); ctx.stroke()
        ctx.move_to(cx, 16); ctx.line_to(cx, 28); ctx.stroke()
    _mint(ctx); ctx.move_to(10, 34); ctx.line_to(34, 34); ctx.stroke()

def app_ruddlink(ctx, w, h):
    tile(ctx, w, h)
    for x in (13, 27):
        ctx.move_to(x, 12); ctx.line_to(x + 4, 12); ctx.line_to(x + 5, 30); ctx.line_to(x, 30); ctx.close_path(); ctx.fill()
    _mint(ctx); ctx.move_to(14, 34); ctx.line_to(32, 34); ctx.set_line_width(2); ctx.stroke()

def app_sound(ctx, w, h):
    tile(ctx, w, h); ctx.move_to(9, 18); ctx.line_to(15, 18); ctx.line_to(22, 11); ctx.line_to(22, 33); ctx.line_to(15, 26); ctx.line_to(9, 26); ctx.close_path(); ctx.fill()
    _mint(ctx); ctx.set_line_width(2)
    for r in (6, 11): ctx.arc(22, 22, r, math.radians(-45), math.radians(45)); ctx.stroke()

def app_display(ctx, w, h):
    tile(ctx, w, h); rrect(ctx, 8, 11, 28, 19, 2); ctx.stroke(); ctx.move_to(18, 34); ctx.line_to(26, 34); ctx.stroke()
    _mint(ctx); ctx.arc(22, 20, 4, 0, 2 * math.pi); ctx.fill()

def app_custom(ctx, w, h):
    tile(ctx, w, h); _mint(ctx)
    pts = [(22 + 12 * math.cos(math.radians(-90 + k * 36)) * (1 if k % 2 == 0 else 0.45),
            22 + 12 * math.sin(math.radians(-90 + k * 36)) * (1 if k % 2 == 0 else 0.45)) for k in range(10)]
    ctx.move_to(*pts[0])
    for p in pts[1:]: ctx.line_to(*p)
    ctx.close_path(); ctx.fill()

def app_tools(ctx, w, h):
    tile(ctx, w, h); ctx.move_to(12, 32); ctx.line_to(26, 18); ctx.set_line_width(3.4); ctx.stroke()
    ctx.arc(29, 15, 6, math.radians(150), math.radians(470)); ctx.set_line_width(2.4); ctx.stroke()

def st_custom(ctx, w, h):
    strip_bg(ctx, w, h)
    pts = [(14 + 10 * math.cos(math.radians(-90 + k * 36)) * (1 if k % 2 == 0 else 0.45),
            14 + 10 * math.sin(math.radians(-90 + k * 36)) * (1 if k % 2 == 0 else 0.45)) for k in range(10)]
    ctx.move_to(*pts[0])
    for p in pts[1:]: ctx.line_to(*p)
    ctx.close_path(); ctx.stroke()


ASSETS.extend([(n, 44, 44, globals()[n], True) for n in (
    "app_modeltype", "app_gps", "app_height", "app_datalog", "app_fuel", "app_alarm", "app_trainer", "app_choffset",
    "app_needle", "app_flap", "app_airbrake", "app_spoiler", "app_elevator", "app_rudder", "app_butterfly",
    "app_attitude", "app_telectl", "app_pitchcurve", "app_swash", "app_thromix", "app_swashring", "app_hover",
    "app_gyro", "app_governor", "app_abs", "app_track", "app_englock", "app_dualengine", "app_ruddlink",
    "app_sound", "app_display", "app_custom", "app_tools")] + [("st_custom", 28, 28, st_custom, True)])


# ---- v4 model-type / wing / tail pictures (80x52, tile background) ---------
PINK, YEL, BLUEC = (230, 80, 200), (240, 200, 40), (60, 140, 230)


def pic_bg(ctx, w, h):
    fill_bg(ctx, w, h, BG)
    rrect(ctx, 1, 1, w - 2, h - 2, 6)
    ctx.set_source_rgba(*rgb((36, 50, 55))); ctx.fill()


def ty_airplane(ctx, w, h):
    pic_bg(ctx, w, h); _plane(ctx, 40, 26, 1.6)
    ctx.set_source_rgba(*rgb(BLUEC)); ctx.rectangle(19.5, 26.5, 6, 2.5); ctx.fill(); ctx.rectangle(54.5, 26.5, 6, 2.5); ctx.fill()

def ty_glider(ctx, w, h):
    pic_bg(ctx, w, h); ctx.set_source_rgba(*rgb(WHITE))
    ctx.move_to(4, 24); ctx.line_to(76, 24); ctx.line_to(76, 27); ctx.line_to(4, 27); ctx.close_path(); ctx.fill()
    ctx.move_to(38, 10); ctx.line_to(42, 10); ctx.line_to(41.5, 44); ctx.line_to(38.5, 44); ctx.close_path(); ctx.fill()
    ctx.rectangle(32, 41, 16, 3); ctx.fill()

def ty_heli(ctx, w, h):
    pic_bg(ctx, w, h); ctx.set_source_rgba(*rgb((220, 40, 40)))
    ctx.save(); ctx.translate(34, 30); ctx.scale(1.5, 1); ctx.arc(0, 0, 9, 0, 2 * math.pi); ctx.restore(); ctx.fill()
    ctx.move_to(44, 28); ctx.line_to(72, 24); ctx.line_to(72, 28); ctx.line_to(44, 33); ctx.close_path(); ctx.fill()
    ctx.set_source_rgba(*rgb(WHITE)); ctx.set_line_width(2); ctx.move_to(6, 14); ctx.line_to(64, 14); ctx.stroke()
    ctx.move_to(34, 14); ctx.line_to(34, 21); ctx.stroke(); ctx.move_to(22, 44); ctx.line_to(48, 44); ctx.stroke()

def ty_multi(ctx, w, h):
    pic_bg(ctx, w, h); ctx.set_source_rgba(*rgb(WHITE)); ctx.set_line_width(2.4)
    ctx.move_to(22, 12); ctx.line_to(58, 40); ctx.move_to(58, 12); ctx.line_to(22, 40); ctx.stroke()
    for x, y in ((22, 12), (58, 12), (22, 40), (58, 40)):
        ctx.arc(x, y, 8, 0, 2 * math.pi); ctx.set_source_rgba(1, 1, 1, 0.25); ctx.fill()
    ctx.set_source_rgba(*rgb(MINT)); ctx.rectangle(34, 21, 12, 10); ctx.fill()

def ty_car(ctx, w, h):
    pic_bg(ctx, w, h); ctx.set_source_rgba(*rgb((210, 40, 40)))
    ctx.move_to(8, 34); ctx.line_to(12, 24); ctx.line_to(26, 22); ctx.line_to(34, 14); ctx.line_to(54, 14); ctx.line_to(62, 22); ctx.line_to(72, 25); ctx.line_to(72, 34); ctx.close_path(); ctx.fill()
    ctx.set_source_rgba(0.1, 0.1, 0.12, 1)
    for x in (22, 60): ctx.arc(x, 36, 7, 0, 2 * math.pi); ctx.fill()
    ctx.set_source_rgba(*rgb((150, 150, 160)))
    for x in (22, 60): ctx.arc(x, 36, 3, 0, 2 * math.pi); ctx.fill()

def ty_boat(ctx, w, h):
    pic_bg(ctx, w, h); ctx.set_source_rgba(*rgb(WHITE))
    ctx.move_to(6, 28); ctx.line_to(74, 22); ctx.line_to(64, 36); ctx.line_to(14, 36); ctx.close_path(); ctx.fill()
    ctx.set_source_rgba(*rgb((210, 40, 40))); ctx.move_to(10, 31); ctx.line_to(70, 26); ctx.line_to(68, 29); ctx.line_to(12, 33); ctx.close_path(); ctx.fill()
    ctx.set_source_rgba(*rgb((60, 90, 120))); ctx.rectangle(30, 18, 20, 7); ctx.fill()

def ty_robot(ctx, w, h):
    pic_bg(ctx, w, h); ctx.set_source_rgba(*rgb(BLUEC))
    rrect(ctx, 30, 8, 20, 14, 3); ctx.fill(); rrect(ctx, 26, 23, 28, 14, 3); ctx.fill()
    ctx.set_source_rgba(*rgb(WHITE)); ctx.arc(36, 15, 2, 0, 2 * math.pi); ctx.fill(); ctx.arc(44, 15, 2, 0, 2 * math.pi); ctx.fill()
    ctx.set_source_rgba(0.2, 0.2, 0.22, 1); rrect(ctx, 18, 38, 44, 8, 4); ctx.fill()


def _wing(ctx, segs):
    """segs: list of (x0, x1, color) on the trailing edge of both halves"""
    ctx.set_source_rgba(*rgb(WHITE))
    ctx.move_to(4, 20); ctx.line_to(38, 16); ctx.line_to(38, 30); ctx.line_to(6, 30); ctx.close_path(); ctx.fill()
    ctx.move_to(76, 20); ctx.line_to(42, 16); ctx.line_to(42, 30); ctx.line_to(74, 30); ctx.close_path(); ctx.fill()
    for x0, x1, c in segs:
        ctx.set_source_rgba(*rgb(c))
        ctx.rectangle(x0, 27, x1 - x0, 4); ctx.fill()
        ctx.rectangle(80 - x1, 27, x1 - x0, 4); ctx.fill()

def wing_1(ctx, w, h): pic_bg(ctx, w, h); _wing(ctx, [(8, 20, PINK)])
def wing_2(ctx, w, h): pic_bg(ctx, w, h); _wing(ctx, [(8, 20, PINK)]); _txt(ctx, "x2", 40, 42, 8)
def wing_2f1(ctx, w, h): pic_bg(ctx, w, h); _wing(ctx, [(8, 20, PINK), (24, 37, YEL)])
def wing_2f2(ctx, w, h): pic_bg(ctx, w, h); _wing(ctx, [(8, 20, PINK), (22, 30, YEL), (30, 37, (255, 140, 40))])


def _tail_t(ctx, elev2=False):
    ctx.set_source_rgba(*rgb(WHITE))
    ctx.rectangle(14, 30, 52, 6); ctx.fill(); ctx.rectangle(38, 10, 4, 24); ctx.fill()
    ctx.set_source_rgba(*rgb(PINK)); ctx.rectangle(14, 35, 52 if not elev2 else 24, 3); ctx.fill()
    if elev2: ctx.set_source_rgba(*rgb(BLUEC)); ctx.rectangle(42, 35, 24, 3); ctx.fill()
    ctx.set_source_rgba(*rgb(YEL)); ctx.rectangle(41, 10, 3, 20); ctx.fill()

def tail_normal(ctx, w, h): pic_bg(ctx, w, h); _tail_t(ctx)
def tail_ailvator(ctx, w, h): pic_bg(ctx, w, h); _tail_t(ctx, True)
def tail_vtail(ctx, w, h):
    pic_bg(ctx, w, h); ctx.set_source_rgba(*rgb(WHITE)); ctx.set_line_width(5)
    ctx.move_to(18, 10); ctx.line_to(40, 40); ctx.line_to(62, 10); ctx.stroke()
    ctx.set_source_rgba(*rgb(PINK)); ctx.set_line_width(2); ctx.move_to(22, 9); ctx.line_to(40, 35); ctx.stroke()
    ctx.set_source_rgba(*rgb(BLUEC)); ctx.move_to(58, 9); ctx.line_to(40, 35); ctx.stroke()
def tail_tailless(ctx, w, h):
    pic_bg(ctx, w, h); ctx.set_source_rgba(*rgb(WHITE))
    ctx.move_to(40, 8); ctx.line_to(74, 38); ctx.line_to(40, 32); ctx.line_to(6, 38); ctx.close_path(); ctx.fill()
    ctx.set_source_rgba(*rgb(PINK)); ctx.move_to(12, 38); ctx.line_to(30, 34); ctx.set_line_width(3); ctx.stroke()
    ctx.set_source_rgba(*rgb(BLUEC)); ctx.move_to(68, 38); ctx.line_to(50, 34); ctx.stroke()


ASSETS.extend([(n, 80, 52, globals()[n], True) for n in (
    "ty_airplane", "ty_glider", "ty_heli", "ty_multi", "ty_car", "ty_boat", "ty_robot",
    "wing_1", "wing_2", "wing_2f1", "wing_2f2", "tail_normal", "tail_ailvator", "tail_vtail", "tail_tailless")])


# ---- v5 tiles: telemetry, radar, vario, log, report, wizard -----------------
def app_telemetry(ctx, w, h):
    tile(ctx, w, h); _mint(ctx); ctx.set_line_width(2.2)
    pts = [(9, 30), (15, 24), (20, 27), (26, 15), (31, 20), (36, 11)]
    ctx.move_to(*pts[0])
    for p in pts[1:]: ctx.line_to(*p)
    ctx.stroke(); _white(ctx); ctx.set_line_width(1.4)
    ctx.move_to(8, 35); ctx.line_to(37, 35); ctx.stroke(); ctx.move_to(8, 9); ctx.line_to(8, 35); ctx.stroke()


def app_radar(ctx, w, h):
    tile(ctx, w, h); _white(ctx); ctx.set_line_width(1.4)
    for r in (14, 8): ctx.arc(22, 22, r, 0, 2 * math.pi); ctx.stroke()
    ctx.move_to(8, 22); ctx.line_to(36, 22); ctx.move_to(22, 8); ctx.line_to(22, 36); ctx.stroke()
    _mint(ctx); ctx.move_to(22, 22); ctx.arc(22, 22, 14, -1.9, -0.9); ctx.close_path(); ctx.fill()
    ctx.arc(30, 15, 2.6, 0, 2 * math.pi); ctx.fill()


def app_vario(ctx, w, h):
    tile(ctx, w, h); _white(ctx); ctx.set_line_width(2)
    ctx.arc(22, 24, 13, math.pi * 0.75, math.pi * 2.25); ctx.stroke()
    _mint(ctx); ctx.set_line_width(2.6); ctx.move_to(22, 24); ctx.line_to(31, 15); ctx.stroke()
    _white(ctx); ctx.arc(22, 24, 2.5, 0, 2 * math.pi); ctx.fill()


def app_logview(ctx, w, h):
    tile(ctx, w, h); _white(ctx); ctx.set_line_width(1.6)
    rrect(ctx, 10, 8, 24, 29, 3); ctx.stroke()
    _mint(ctx); ctx.set_line_width(1.8)
    ctx.move_to(13, 28); ctx.line_to(18, 22); ctx.line_to(22, 25); ctx.line_to(27, 16); ctx.line_to(31, 19); ctx.stroke()
    _white(ctx); ctx.move_to(14, 13); ctx.line_to(30, 13); ctx.set_line_width(1.2); ctx.stroke()


def app_report(ctx, w, h):
    tile(ctx, w, h); _white(ctx); ctx.set_line_width(1.6)
    rrect(ctx, 10, 8, 24, 29, 3); ctx.stroke()
    _mint(ctx)
    for i, hh in enumerate((8, 14, 11, 17)):
        ctx.rectangle(13 + i * 5, 33 - hh, 3.5, hh); ctx.fill()


def app_wizard(ctx, w, h):
    tile(ctx, w, h); _white(ctx); ctx.set_line_width(2.6)
    ctx.move_to(11, 34); ctx.line_to(29, 16); ctx.stroke()
    _mint(ctx)
    for x, y, r in ((32, 12, 3.2), (24, 9, 1.8), (35, 21, 1.8), (16, 14, 1.4)):
        ctx.move_to(x, y - r * 2); ctx.line_to(x + r * 0.6, y - r * 0.6); ctx.line_to(x + r * 2, y)
        ctx.line_to(x + r * 0.6, y + r * 0.6); ctx.line_to(x, y + r * 2); ctx.line_to(x - r * 0.6, y + r * 0.6)
        ctx.line_to(x - r * 2, y); ctx.line_to(x - r * 0.6, y - r * 0.6); ctx.close_path(); ctx.fill()


def st_flight(ctx, w, h):
    strip_bg(ctx, w, h)
    ctx.move_to(4, 20); ctx.line_to(9, 14); ctx.line_to(13, 17); ctx.line_to(18, 9); ctx.line_to(24, 12); ctx.stroke()
    ctx.move_to(4, 24); ctx.line_to(24, 24); ctx.set_line_width(1.2); ctx.stroke()


ASSETS.extend([(n, 44, 44, globals()[n], True) for n in (
    "app_telemetry", "app_radar", "app_vario", "app_logview", "app_report", "app_wizard")])
ASSETS.append(("st_flight", 28, 28, st_flight, True))


def icon_tele(ctx, w, h):
    fill_bg(ctx, w, h, PANEL)
    ctx.set_source_rgba(*rgb(MINT)); ctx.set_line_width(2)
    ctx.move_to(2, 17); ctx.line_to(7, 11); ctx.line_to(11, 14); ctx.line_to(16, 5); ctx.line_to(22, 9); ctx.stroke()
    ctx.set_source_rgba(*rgb(WHITE)); ctx.set_line_width(1.2)
    ctx.move_to(2, 21); ctx.line_to(22, 21); ctx.stroke()


def icon_wiz(ctx, w, h):
    fill_bg(ctx, w, h, PANEL)
    ctx.set_source_rgba(*rgb(WHITE)); ctx.set_line_width(2.4)
    ctx.move_to(4, 21); ctx.line_to(15, 10); ctx.stroke()
    ctx.set_source_rgba(*rgb(MINT))
    for x, y, r in ((18, 6, 2.4), (11, 4, 1.3), (21, 13, 1.3)):
        ctx.move_to(x, y - r * 2); ctx.line_to(x + r * .6, y - r * .6); ctx.line_to(x + r * 2, y); ctx.line_to(x + r * .6, y + r * .6)
        ctx.line_to(x, y + r * 2); ctx.line_to(x - r * .6, y + r * .6); ctx.line_to(x - r * 2, y); ctx.line_to(x - r * .6, y - r * .6)
        ctx.close_path(); ctx.fill()


ASSETS.extend([("ic_tele", 24, 24, icon_tele, True), ("ic_wiz", 24, 24, icon_wiz, True)])


# ---- v6 tiles: boat / pro tools and system tools ------------------------------
def _t(ctx, txt, x, y, size, color=None):
    if color is None: _white(ctx)
    else: ctx.set_source_rgba(*rgb(color))
    _txt(ctx, txt, x, y, size)


def app_msw(ctx, w, h):
    tile(ctx, w, h)
    for i in range(4):
        x, y = 10 + (i % 2) * 13, 10 + (i // 2) * 13
        rrect(ctx, x, y, 11, 11, 2)
        if i in (0, 3): _mint(ctx); ctx.fill()
        else: _white(ctx); ctx.set_line_width(1.3); ctx.stroke()


def app_drive(ctx, w, h):
    tile(ctx, w, h); _white(ctx); ctx.set_line_width(1.8)
    ctx.arc(22, 22, 3, 0, 2 * math.pi); ctx.fill()
    _mint(ctx)
    for k in range(3):
        a = k * 2 * math.pi / 3
        ctx.save(); ctx.translate(22, 22); ctx.rotate(a)
        ctx.move_to(0, -3); ctx.curve_to(7, -6, 9, -14, 2, -15); ctx.curve_to(-2, -12, -2, -6, 0, -3); ctx.fill()
        ctx.restore()


def app_sail(ctx, w, h):
    tile(ctx, w, h); _white(ctx); ctx.set_line_width(1.6)
    ctx.move_to(21, 8); ctx.line_to(21, 32); ctx.stroke()
    _mint(ctx); ctx.move_to(22, 9); ctx.line_to(33, 30); ctx.line_to(22, 30); ctx.close_path(); ctx.fill()
    _white(ctx); ctx.move_to(20, 12); ctx.line_to(11, 30); ctx.line_to(20, 30); ctx.close_path(); ctx.fill()
    ctx.move_to(9, 33); ctx.line_to(35, 33); ctx.line_to(31, 37); ctx.line_to(13, 37); ctx.close_path(); ctx.fill()


def app_assist(ctx, w, h):
    tile(ctx, w, h); _white(ctx); ctx.set_line_width(1.6)
    for i, x in enumerate((13, 22, 31)):
        ctx.move_to(x, 10); ctx.line_to(x, 34); ctx.stroke()
        _mint(ctx); rrect(ctx, x - 4, (16, 26, 12)[i], 8, 5, 1.5); ctx.fill(); _white(ctx)


def app_pack(ctx, w, h):
    tile(ctx, w, h); _white(ctx); ctx.set_line_width(1.8)
    rrect(ctx, 9, 14, 24, 16, 2.5); ctx.stroke(); ctx.rectangle(33, 19, 3, 6); ctx.fill()
    _mint(ctx); ctx.rectangle(12, 17, 13, 10); ctx.fill()


def app_scalespd(ctx, w, h):
    tile(ctx, w, h); _white(ctx); ctx.set_line_width(1.8)
    ctx.arc(22, 26, 13, math.pi, 2 * math.pi); ctx.stroke()
    _mint(ctx); ctx.set_line_width(2.4); ctx.move_to(22, 26); ctx.line_to(30, 17); ctx.stroke()
    _t(ctx, "1:50", 22, 34, 7)


def app_race(ctx, w, h):
    tile(ctx, w, h); _white(ctx); ctx.set_line_width(1.8)
    ctx.arc(20, 25, 11, 0, 2 * math.pi); ctx.stroke(); ctx.rectangle(18, 10, 4, 3); ctx.fill()
    _mint(ctx); ctx.set_line_width(2.2); ctx.move_to(20, 25); ctx.line_to(20, 18); ctx.stroke()
    ctx.move_to(31, 9); ctx.line_to(31, 20); ctx.set_line_width(1.4); ctx.stroke()
    ctx.rectangle(31, 9, 7, 5); ctx.fill()


def app_check(ctx, w, h):
    tile(ctx, w, h); ctx.set_line_width(1.6)
    for i in range(3):
        y = 12 + i * 8
        _white(ctx); ctx.rectangle(10, y - 3, 6, 6); ctx.stroke()
        ctx.move_to(20, y); ctx.line_to(34, y); ctx.stroke()
        if i < 2:
            _mint(ctx); ctx.move_to(11, y); ctx.line_to(13, y + 2); ctx.line_to(17, y - 4); ctx.stroke()


def app_audit(ctx, w, h):
    tile(ctx, w, h); _white(ctx); ctx.set_line_width(1.8)
    ctx.move_to(22, 8); ctx.line_to(33, 12); ctx.curve_to(33, 26, 28, 32, 22, 36); ctx.curve_to(16, 32, 11, 26, 11, 12); ctx.close_path(); ctx.stroke()
    _mint(ctx); ctx.set_line_width(2.4); ctx.move_to(16, 22); ctx.line_to(20, 26); ctx.line_to(28, 17); ctx.stroke()


def app_pin(ctx, w, h):
    tile(ctx, w, h); _white(ctx); ctx.set_line_width(2)
    ctx.arc(22, 18, 6, math.pi, 2 * math.pi); ctx.stroke()
    _mint(ctx); rrect(ctx, 13, 18, 18, 15, 2); ctx.fill()
    _t(ctx, "****", 22, 26, 6, PANEL)


def app_safety(ctx, w, h):
    tile(ctx, w, h); ctx.set_source_rgba(*rgb((250, 200, 40))); ctx.set_line_width(2)
    ctx.move_to(22, 9); ctx.line_to(35, 33); ctx.line_to(9, 33); ctx.close_path(); ctx.stroke()
    _t(ctx, "!", 22, 26, 13, (250, 200, 40))


def app_map(ctx, w, h):
    tile(ctx, w, h); ctx.set_line_width(1.3)
    for i in range(3):
        y = 13 + i * 9
        _mint(ctx); _txt(ctx, ("SA", "SB", "S1")[i], 14, y, 6.5)
        _white(ctx); ctx.move_to(21, y); ctx.line_to(34, y); ctx.stroke()


def app_gv(ctx, w, h):
    tile(ctx, w, h); _t(ctx, "GV", 22, 18, 12, MINT); _t(ctx, "1-9", 22, 31, 8)


def app_sf(ctx, w, h):
    tile(ctx, w, h); _mint(ctx)
    ctx.move_to(25, 8); ctx.line_to(14, 24); ctx.line_to(21, 24); ctx.line_to(18, 36); ctx.line_to(30, 19); ctx.line_to(23, 19); ctx.close_path(); ctx.fill()


def app_seq(ctx, w, h):
    tile(ctx, w, h); _white(ctx); ctx.set_line_width(1.6)
    for i in range(3):
        x = 9 + i * 10
        rrect(ctx, x, 16, 7, 12, 1.5)
        if i == 1: _mint(ctx); ctx.fill(); _white(ctx)
        else: ctx.stroke()
    ctx.move_to(9, 33); ctx.line_to(36, 33); ctx.stroke(); ctx.move_to(33, 30); ctx.line_to(36, 33); ctx.line_to(33, 36); ctx.stroke()


def app_mpos(ctx, w, h):
    tile(ctx, w, h); _white(ctx); ctx.set_line_width(1.6)
    ctx.arc(22, 23, 10, 0, 2 * math.pi); ctx.stroke()
    for k in range(6):
        a = -math.pi * 0.9 + k * math.pi * 0.36
        ctx.arc(22 + math.cos(a) * 14, 23 + math.sin(a) * 14, 1.3, 0, 2 * math.pi); ctx.fill()
    _mint(ctx); ctx.set_line_width(2.4); ctx.move_to(22, 23); ctx.line_to(28, 15); ctx.stroke()


def app_digi(ctx, w, h):
    tile(ctx, w, h); _white(ctx); ctx.set_line_width(1.6)
    ctx.arc(22, 22, 11, 0, 2 * math.pi); ctx.stroke()
    _mint(ctx); ctx.arc(22, 22, 7, 0, 2 * math.pi); ctx.fill()
    _white(ctx); ctx.set_line_width(2); ctx.move_to(22, 22); ctx.line_to(22, 12); ctx.stroke()


def app_backup(ctx, w, h):
    tile(ctx, w, h); _white(ctx); ctx.set_line_width(1.6)
    rrect(ctx, 11, 9, 22, 26, 2); ctx.stroke()
    _mint(ctx); ctx.rectangle(15, 9, 14, 8); ctx.fill()
    _white(ctx); ctx.rectangle(15, 24, 14, 8); ctx.fill()


def app_lang(ctx, w, h):
    tile(ctx, w, h); _white(ctx); ctx.set_line_width(1.4)
    ctx.arc(22, 20, 11, 0, 2 * math.pi); ctx.stroke()
    ctx.save(); ctx.scale(0.45, 1); ctx.arc(22 / 0.45, 20, 11, 0, 2 * math.pi); ctx.restore(); ctx.stroke()
    ctx.move_to(11, 20); ctx.line_to(33, 20); ctx.stroke()
    _t(ctx, "PL DE EN", 22, 37, 5.5, MINT)


def st_pro(ctx, w, h):
    strip_bg(ctx, w, h)
    ctx.arc(14, 7, 2.5, 0, 2 * math.pi); ctx.stroke()
    ctx.move_to(14, 9.5); ctx.line_to(14, 24); ctx.stroke()
    ctx.move_to(9, 13); ctx.line_to(19, 13); ctx.stroke()
    ctx.arc(14, 16, 8, math.pi * 0.15, math.pi * 0.85); ctx.stroke()


ASSETS.extend([(n, 44, 44, globals()[n], True) for n in (
    "app_msw", "app_drive", "app_sail", "app_assist", "app_pack", "app_scalespd", "app_race", "app_check",
    "app_audit", "app_pin", "app_safety", "app_map", "app_gv", "app_sf", "app_seq", "app_mpos", "app_digi",
    "app_backup", "app_lang")])
ASSETS.append(("st_pro", 28, 28, st_pro, True))


CURRENT_SCALE = 1.0


def render_all(out_root):
    global CURRENT_SCALE
    for key, s in SCALES.items():
        CURRENT_SCALE = s
        d = os.path.join(out_root, key)
        os.makedirs(d, exist_ok=True)
        for name, w, h, fn, opaque in ASSETS:
            path = os.path.join(d, name + ".png")
            if name.startswith("app_"):
                render_tile_icon(path, w, h, s, fn)
                continue
            surf, ctx = surface(w, h, s)
            fn(ctx, w, h)
            save(surf, path, opaque)
        import model3d                       # model-type artwork (3/4 perspective) for the home screen
        model3d.render_all(d, s)


def _rgba(surf):
    import numpy as np
    surf.flush()
    W, H = surf.get_width(), surf.get_height()
    a = np.frombuffer(bytes(surf.get_data()), np.uint8).reshape(H, surf.get_stride() // 4, 4)[:, :W]
    b, g, r, al = [a[..., i].astype(np.float32) for i in range(4)]
    m = np.where(al > 0, 255.0 / np.maximum(al, 1), 0)
    return Image.fromarray(np.dstack([np.clip(r * m, 0, 255), np.clip(g * m, 0, 255), np.clip(b * m, 0, 255), al]).astype(np.uint8), "RGBA")


def render_tile_icon(path, w, h, s, fn):
    """Tile + glyph with a soft drop shadow under the glyph (two passes)."""
    global TILE_MODE
    from PIL import ImageFilter
    surf, ctx = surface(w, h, s); fn(ctx, w, h); full = _rgba(surf)          # reference (tile + glyph)
    surf, ctx = surface(w, h, s); tile(ctx, w, h); bg = _rgba(surf)         # tile only
    TILE_MODE = "glyph"
    try:
        surf, ctx = surface(w, h, s); fn(ctx, w, h); glyph = _rgba(surf)
    finally:
        TILE_MODE = "full"
    a = glyph.split()[3]
    if a.getbbox() is None:                     # icon draws its own background: keep as is
        full.convert("RGB").save(path); return
    off = max(1, round(1.2 * s))
    sh = Image.new("L", a.size, 0); sh.paste(a, (0, off))
    sh = sh.filter(ImageFilter.GaussianBlur(1.1 * s)).point(lambda v: int(v * 0.6))
    out = bg.copy()
    out.paste(Image.new("RGBA", a.size, (0, 0, 0, 255)), (0, 0), sh)
    out.alpha_composite(glyph)
    out.convert("RGB").save(path)


def render_screen(path, w, h, fn, **kw):
    surf = cairo.ImageSurface(cairo.FORMAT_ARGB32, w, h)
    ctx = cairo.Context(surf)
    s = w / 480.0
    ctx.scale(s, s)
    fn(ctx, 480, h / s, **kw)
    save(surf, path, True)


if __name__ == "__main__":
    render_all(sys.argv[1])
