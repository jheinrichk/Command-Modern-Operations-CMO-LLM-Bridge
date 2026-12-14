"""Redraw the CONN radar icon natively at each size (no downscaling)."""
import math, sys
import cairocffi as cairo
from PIL import Image

NAVY_TOP = (0x17/255, 0x22/255, 0x30/255)
NAVY_BOT = (0x0a/255, 0x10/255, 0x16/255)
EDGE = (0x3a/255, 0x5a/255, 0x7c/255)
BLUE = (0x4d/255, 0x9d/255, 0xe0/255)
BLUE_LIGHT = (0x8c/255, 0xc6/255, 0xf4/255)
GRID = (0x2a/255, 0x4a/255, 0x68/255)
AMBER = (0xe8/255, 0xb1/255, 0x4a/255)

SWEEP = math.radians(-18)      # sweep line angle (screen: y down, so negative = up-right)
TRAIL = math.radians(75)       # trailing wedge width
CONTACT_ANG = math.radians(-46)

def rounded(ctx, x, y, w, h, r):
    ctx.new_sub_path()
    ctx.arc(x + w - r, y + r, r, -math.pi/2, 0)
    ctx.arc(x + w - r, y + h - r, r, 0, math.pi/2)
    ctx.arc(x + r, y + h - r, r, math.pi/2, math.pi)
    ctx.arc(x + r, y + r, r, math.pi, 1.5*math.pi)
    ctx.close_path()

def draw(n):
    s = cairo.ImageSurface(cairo.FORMAT_ARGB32, n, n)
    c = cairo.Context(s)
    c.set_antialias(cairo.ANTIALIAS_BEST)
    small = n <= 24
    mid = 24 < n < 48
    m = 0 if n <= 20 else (1 if n <= 48 else n * 0.03)
    rad = n * (0.20 if small else 0.22)
    # tile
    rounded(c, m, m, n - 2*m, n - 2*m, rad)
    g = cairo.LinearGradient(0, m, 0, n - m)
    g.add_color_stop_rgb(0, *NAVY_TOP); g.add_color_stop_rgb(1, *NAVY_BOT)
    c.set_source(g); c.fill_preserve()
    bw = 1.0 if n < 64 else n / 64
    c.set_source_rgba(*EDGE, 0.9 if small else 0.75); c.set_line_width(bw)
    # keep the stroke inside the tile
    c.save(); c.clip_preserve(); c.set_line_width(bw * 2); c.stroke(); c.restore()
    c.new_path()

    cx = cy = n / 2
    R = n * (0.37 if small else (0.355 if mid else 0.335))
    ring_w = max(1.5, n * (0.09 if n <= 16 else 0.075 if small else 0.05 if mid else 0.036))
    if n <= 16:
        R = 5.6; ring_w = 1.6

    # scope face
    c.arc(cx, cy, R, 0, 2*math.pi)
    c.set_source_rgb(0x07/255, 0x0d/255, 0x13/255); c.fill()

    # grid: inner rings and cross, only where it can be seen
    if n >= 32:
        c.set_line_width(max(1.0, n * 0.012))
        c.set_source_rgba(*GRID, 1.0)
        rings = (0.66, 0.33) if n >= 48 else (0.55,)
        for f in rings:
            c.arc(cx, cy, R * f, 0, 2*math.pi); c.stroke()
        if n >= 48:
            c.move_to(cx - R, cy); c.line_to(cx + R, cy)
            c.move_to(cx, cy - R); c.line_to(cx, cy + R); c.stroke()

    # trailing sweep: fading wedge in thin slices
    steps = 48 if n >= 48 else 24
    peak = 0.5 if small else 0.8
    sweep = SWEEP + (math.radians(6) if small else 0)
    for i in range(steps):
        a0 = sweep - TRAIL * (i + 1) / steps
        a1 = sweep - TRAIL * i / steps
        alpha = peak * (1 - i / steps) ** 1.15
        c.move_to(cx, cy); c.arc(cx, cy, R - ring_w/2, a0, a1); c.close_path()
        c.set_source_rgba(*BLUE, alpha); c.fill()

    # contact with a soft glow
    cr = max(1.6, n * (0.11 if n <= 16 else 0.085 if small else 0.06 if mid else 0.048))
    cd = R * (0.58 if small else 0.66)
    cang = math.radians(-64) if small else CONTACT_ANG
    px, py = cx + cd*math.cos(cang), cy + cd*math.sin(cang)
    if n >= 32:
        gl = cairo.RadialGradient(px, py, 0, px, py, cr * 2.2)
        gl.add_color_stop_rgba(0, *AMBER, 0.45); gl.add_color_stop_rgba(1, *AMBER, 0)
        c.set_source(gl); c.arc(px, py, cr*2.2, 0, 2*math.pi); c.fill()
    c.set_source_rgb(*AMBER); c.arc(px, py, cr, 0, 2*math.pi); c.fill()

    # outer ring
    c.set_source_rgb(*BLUE); c.set_line_width(ring_w)
    c.arc(cx, cy, R, 0, 2*math.pi); c.stroke()

    # sweep line and hub
    lw = max(1.2, n * (0.085 if n <= 16 else 0.07 if small else 0.045 if mid else 0.03))
    c.set_line_cap(cairo.LINE_CAP_ROUND); c.set_line_width(lw)
    c.set_source_rgb(*BLUE_LIGHT)
    c.move_to(cx, cy); c.line_to(cx + (R - ring_w*0.6)*math.cos(sweep), cy + (R - ring_w*0.6)*math.sin(sweep))
    c.stroke()
    c.set_source_rgb(*BLUE_LIGHT)
    c.arc(cx, cy, max(1.1, n * (0.07 if small else 0.042)), 0, 2*math.pi); c.fill()

    buf = s.get_data()
    im = Image.frombuffer("RGBA", (n, n), bytes(buf), "raw", "BGRa", s.get_stride(), 1)
    return im

if __name__ == "__main__":
    out = sys.argv[1]
    sizes = [16, 20, 24, 32, 40, 48, 64, 96, 128, 256]
    ims = {n: draw(n) for n in sizes}
    for n, im in ims.items():
        im.save("%s/conn_%d.png" % (out, n))
    big = ims[256]
    big.save(out + "/conn.ico", format="ICO", sizes=[(n, n) for n in sizes],
             append_images=[ims[n] for n in sizes if n != 256])
