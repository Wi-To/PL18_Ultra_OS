"""Tiny painter's-algorithm 3D renderer for the PL18 model-type artwork (3/4 perspective).
x = forward (nose), y = left, z = up.  Output: RGBA PNG with soft ground shadow."""
import math, os
import numpy as np
import cairocffi as cairo
from PIL import Image, ImageFilter

W0, H0 = 196, 124
WHITE, BLUE, DBLUE, YEL, RED, MINT = (236, 241, 246), (24, 112, 210), (14, 60, 124), (245, 196, 0), (214, 48, 48), (29, 233, 182)
DARK, GREY, GLASS, WOOD, BLACK = (52, 56, 62), (140, 148, 158), (22, 44, 78), (184, 136, 86), (26, 27, 30)


class Scene:
    def __init__(self):
        self.faces = []          # (pts Nx3, color, alpha, spec)

    def add(self, pts, color, alpha=1.0, spec=0.35):
        self.faces.append((np.asarray(pts, float), color, alpha, spec))

    # ------------------------------------------------------------ primitives
    def loft(self, rings, color, cap=True, colorfn=None, spec=0.35, alpha=1.0):
        """rings: list of Nx3 arrays with the same N; quads between neighbours."""
        n = len(rings[0])
        for i in range(len(rings) - 1):
            a, b = rings[i], rings[i + 1]
            for j in range(n):
                k = (j + 1) % n
                q = [a[j], a[k], b[k], b[j]]
                col = colorfn(np.mean(q, axis=0)) if colorfn else color
                self.add(q, col, alpha, spec)
        if cap:
            for r in (rings[0], rings[-1]):
                c = r.mean(axis=0)
                for j in range(n):
                    tri = [c, r[j], r[(j + 1) % n]]
                    col = colorfn(np.mean(tri, axis=0)) if colorfn else color
                    self.add(tri, col, alpha, spec)

    def body(self, sections, color, n=20, colorfn=None, spec=0.4, shape=None):
        """sections: (x, cy, cz, ry, rz); shape(t)->(u,v) unit section, default ellipse."""
        rings = []
        for x, cy, cz, ry, rz in sections:
            pts = []
            for j in range(n):
                t = 2 * math.pi * j / n
                u, v = shape(t) if shape else (math.cos(t), math.sin(t))
                pts.append((x, cy + ry * u, cz + rz * v))
            rings.append(np.array(pts))
        self.loft(rings, color, colorfn=colorfn, spec=spec)

    def wing(self, x_le, y0, y1, chord0, chord1, z, thick, color, sweep=0.0, dihedral=0.0, colorfn=None, steps=6, spec=0.3):
        """Surface spanning y0..y1 (airfoil-ish section in xz)."""
        rings = []
        m = 14
        for s in range(steps + 1):
            f = s / steps
            y = y0 + (y1 - y0) * f
            c = chord0 + (chord1 - chord0) * f
            xl = x_le - sweep * abs(y)
            zz = z + dihedral * abs(y)
            pts = []
            for j in range(m):
                t = 2 * math.pi * j / m
                px = xl - c * (1 - math.cos(t)) / 2                        # 0 at LE .. -c at TE
                pz = zz + thick / 2 * math.sin(t) * (0.35 + 0.65 * (1 - (1 - math.cos(t)) / 2))
                pts.append((px, y, pz))
            rings.append(np.array(pts))
        self.loft(rings, color, colorfn=colorfn, spec=spec)

    def box(self, x0, x1, y0, y1, z0, z1, color, spec=0.25, colors=None):
        v = np.array([(x, y, z) for x in (x0, x1) for y in (y0, y1) for z in (z0, z1)])
        quads = [(0, 1, 3, 2), (4, 5, 7, 6), (0, 1, 5, 4), (2, 3, 7, 6), (0, 2, 6, 4), (1, 3, 7, 5)]
        for i, q in enumerate(quads):
            self.add(v[list(q)], (colors or {}).get(i, color), 1.0, spec)

    def cyl(self, p0, p1, r, color, n=18, spec=0.4, r1=None, cap=True):
        p0, p1 = np.array(p0, float), np.array(p1, float)
        ax = p1 - p0; ax /= np.linalg.norm(ax)
        a = np.cross(ax, [0, 0, 1]) if abs(ax[2]) < 0.9 else np.cross(ax, [1, 0, 0])
        a /= np.linalg.norm(a); b = np.cross(ax, a)
        rings = []
        for p, rr in ((p0, r), (p1, r if r1 is None else r1)):
            rings.append(np.array([p + rr * (math.cos(2 * math.pi * j / n) * a + math.sin(2 * math.pi * j / n) * b) for j in range(n)]))
        self.loft(rings, color, cap=cap, spec=spec)

    def disc(self, c, normal, r, color=(220, 228, 236), alpha=0.22, n=28):
        c = np.array(c, float); ax = np.array(normal, float); ax /= np.linalg.norm(ax)
        a = np.cross(ax, [0, 0, 1]) if abs(ax[2]) < 0.9 else np.cross(ax, [1, 0, 0])
        a /= np.linalg.norm(a); b = np.cross(ax, a)
        pts = [c + r * (math.cos(2 * math.pi * j / n) * a + math.sin(2 * math.pi * j / n) * b) for j in range(n)]
        self.add(pts, color, alpha, 0.0)


# ---------------------------------------------------------------- render
def render(scene, path, s, az=-38, el=22, ground=None, w0=None, h0=None):
    W0_, H0_ = (w0 or W0), (h0 or H0)
    azr, elr = math.radians(az), math.radians(el)
    # camera looks at origin from direction (front-left, above)
    d = np.array([math.cos(elr) * math.cos(azr), math.cos(elr) * math.sin(azr), math.sin(elr)])
    eye = d * 420.0
    fwd = -d / np.linalg.norm(d)
    right = np.cross(fwd, [0, 0, 1]); right /= np.linalg.norm(right)
    up = np.cross(right, fwd)
    light = np.array([0.45, 0.35, 0.82]); light /= np.linalg.norm(light)

    def proj(P):
        rel = P - eye
        z = rel @ fwd
        return np.stack([(rel @ right) / z, -(rel @ up) / z], axis=-1), z

    allp = np.concatenate([f[0] for f in scene.faces])
    zg = ground if ground is not None else allp[:, 2].min() - 6
    sh = allp.copy(); sh[:, 2] = zg
    sh[:, 0] -= (allp[:, 2] - zg) * 0.35; sh[:, 1] -= (allp[:, 2] - zg) * 0.25
    p2, _ = proj(np.concatenate([allp, sh]))
    mn, mx = p2.min(0), p2.max(0)
    k = min((W0_ - 4) / (mx[0] - mn[0]), (H0_ - 3) / (mx[1] - mn[1]))
    off = np.array([W0_ / 2, H0_ / 2]) - k * (mn + mx) / 2

    W, H = round(W0_ * s), round(H0_ * s)

    def to_px(P):
        q, z = proj(P)
        return (q * k + off) * s, z

    # shadow pass
    ss = cairo.ImageSurface(cairo.FORMAT_ARGB32, W, H); sc = cairo.Context(ss)
    for pts, col, alpha, spec in scene.faces:
        if alpha < 0.5: continue
        q = pts.copy(); dz = q[:, 2] - zg
        q[:, 2] = zg; q[:, 0] -= dz * 0.35; q[:, 1] -= dz * 0.25
        xy, _ = to_px(q)
        sc.move_to(*xy[0]); [sc.line_to(*p) for p in xy[1:]]; sc.close_path()
        sc.set_source_rgba(0, 0, 0, 1); sc.fill()
    ss.flush()
    sa = np.frombuffer(bytes(ss.get_data()), np.uint8).reshape(H, ss.get_stride() // 4, 4)[:, :W, 3]
    shadow = Image.fromarray(sa).filter(ImageFilter.GaussianBlur(3.2 * s * min(1.0, H0_ / H0 * 1.6))).point(lambda v: int(v * 0.5))

    # model pass, far -> near
    surf = cairo.ImageSurface(cairo.FORMAT_ARGB32, W, H); ctx = cairo.Context(surf)
    ctx.set_line_join(cairo.LINE_JOIN_ROUND)
    items = []
    for pts, col, alpha, spec in scene.faces:
        xy, z = to_px(pts)
        n = np.cross(pts[1] - pts[0], pts[2] - pts[0])
        if np.linalg.norm(n) < 1e-9 and len(pts) > 3: n = np.cross(pts[2] - pts[0], pts[3] - pts[0])
        nn = np.linalg.norm(n)
        n = n / nn if nn > 1e-9 else np.array([0, 0, 1.0])
        c = pts.mean(0)
        v = eye - c; v /= np.linalg.norm(v)
        if n @ v < 0: n = -n
        lam = max(0.0, n @ light)
        h = light + v; h /= np.linalg.norm(h)
        sp = spec * max(0.0, n @ h) ** 24
        sky = 0.5 + 0.5 * n[2]                          # hemisphere ambient
        f = 0.30 + 0.16 * sky + 0.62 * lam
        rgb = [min(1.0, ch / 255 * f + sp) for ch in col]
        items.append((float(np.max(z) * 0.3 + np.mean(z) * 0.7), xy, rgb, alpha))
    items.sort(key=lambda t: -t[0])
    for _, xy, rgb, alpha in items:
        ctx.move_to(*xy[0]); [ctx.line_to(*p) for p in xy[1:]]; ctx.close_path()
        ctx.set_source_rgba(*rgb, alpha)
        if alpha >= 1:
            ctx.fill_preserve(); ctx.set_line_width(0.6); ctx.stroke()       # hide seams
        else:
            ctx.fill()
    surf.flush()
    a = np.frombuffer(bytes(surf.get_data()), np.uint8).reshape(H, surf.get_stride() // 4, 4)[:, :W].astype(np.float32)
    al = a[..., 3]; m = np.where(al > 0, 255.0 / np.maximum(al, 1), 0)
    art = Image.fromarray(np.dstack([np.clip(a[..., 2] * m, 0, 255), np.clip(a[..., 1] * m, 0, 255),
                                     np.clip(a[..., 0] * m, 0, 255), al]).astype(np.uint8), "RGBA")
    out = Image.new("RGBA", art.size, (0, 0, 0, 0))
    out.paste(Image.new("RGBA", art.size, (0, 0, 0, 255)), (0, 0), shadow)
    out.alpha_composite(art)
    out.save(path)


# ---------------------------------------------------------------- models
def fus_sections(pts):
    return pts


def plane(main=WHITE, acc=BLUE, acc2=YEL, low=False, vtail=False, gear=True):
    S = Scene()
    WHITE_, BLUE_ = main, acc
    def fcol(c):
        if c[0] > 46 and c[0] < 66 and c[2] > 3: return GLASS                     # canopy
        if abs(c[2] - 0.5) < 1.6 and c[0] < 62: return BLUE_                        # side stripe
        if abs(c[2] - 3.2) < 0.7 and c[0] < 50: return acc2
        return WHITE_
    S.body([(-72, 0, 4, 0.8, 1.2), (-50, 0, 2.5, 3.2, 4.0), (0, 0, 0, 7.5, 8.5), (30, 0, 0, 9.5, 10.5),
            (52, 0, 1, 10, 11), (66, 0, 0, 9, 9.5), (76, 0, -0.5, 7, 7), (80, 0, -0.5, 4, 4)], WHITE_, n=28, colorfn=fcol)
    # canopy bubble
    S.body([(38, 0, 7, 1, 1), (46, 0, 9.5, 6.4, 4), (58, 0, 9, 6.6, 3.4), (66, 0, 6.5, 4, 1)], GLASS, n=16, spec=0.9,
           shape=lambda t: (math.cos(t), max(0, math.sin(t)) * 1.0 - 0.15))
    wc = lambda c: BLUE_ if abs(c[1]) > 66 else WHITE_
    wz = -6 if low else 11.5
    S.wing(48, -80, 0, 30, 32, wz, 4.5, WHITE_, colorfn=wc, dihedral=0.04)
    S.wing(48, 0, 80, 32, 30, wz, 4.5, WHITE_, colorfn=wc, dihedral=0.04)
    if vtail:
        for sgn in (-1, 1):
            rings = []
            for f, xl, ch in ((0, -46, 22), (1, -60, 12)):
                y = sgn * 26 * f; z = 3 + 20 * f
                rings.append(np.array([(xl - ch * (1 - math.cos(2 * math.pi * j / 12)) / 2, y + 1.0 * math.sin(2 * math.pi * j / 12) * 0.7, z + 1.0 * math.sin(2 * math.pi * j / 12) * 0.7) for j in range(12)]))
            S.loft(rings, BLUE_)
    else:
        tc = lambda c: BLUE_ if abs(c[1]) > 22 else WHITE_
        S.wing(-50, -30, 0, 16, 20, 3, 2, WHITE_, colorfn=tc)
        S.wing(-50, 0, 30, 20, 16, 3, 2, WHITE_, colorfn=tc)
        fin = []
        for zz, xl, c in ((3, -46, 24), (16, -58, 13), (24, -63, 9)):
            fin.append(np.array([(xl - c * (1 - math.cos(2 * math.pi * j / 12)) / 2, 1.2 * math.sin(2 * math.pi * j / 12), zz) for j in range(12)]))
        S.loft(fin, BLUE_, spec=0.3)
    # spinner + prop disc + blades
    S.body([(78, 0, -0.5, 6, 6), (84, 0, -0.5, 4.6, 4.6), (89, 0, -0.5, 0.4, 0.4)], (220, 225, 232), n=16, spec=0.9)
    S.disc((80, 0, -0.5), (1, 0, 0), 30, alpha=0.18)
    S.box(79.5, 80.5, -1.4, 1.4, -28, 27, BLACK, spec=0.2)
    # landing gear
    if not gear: return S
    for y in (-14, 14):
        S.cyl((40, y * 0.35, -6), (42, y, -22), 0.9, (90, 96, 104))
        S.cyl((42, y - 2.5 * np.sign(y), -22), (42, y + 2.5 * np.sign(y), -22), 6, BLACK, spec=0.2)
    S.cyl((-60, 0, 0), (-62, 0, -10), 0.6, (90, 96, 104))
    return S


def glider(acc=RED, span=100):
    S = Scene()
    fc = lambda c: GLASS if (c[0] > 28 and c[0] < 62 and c[2] > 2.6) else (acc if c[0] < -70 else WHITE)
    S.body([(-90, 0, 3, 0.8, 1), (-60, 0, 2, 2.2, 2.6), (0, 0, 0, 5.5, 6.5), (40, 0, 0, 7.5, 8.5), (60, 0, 0, 6.5, 7), (74, 0, -0.5, 2.6, 2.6)],
           WHITE, n=20, colorfn=fc)
    S.body([(28, 0, 4, 1, 1), (40, 0, 7, 5, 3.4), (56, 0, 6, 4.8, 2.6), (64, 0, 3, 2, 0.6)], GLASS, n=14, spec=0.9,
           shape=lambda t: (math.cos(t), max(0, math.sin(t)) - 0.15))
    wc = lambda c: acc if abs(c[1]) > span - 10 else WHITE
    S.wing(30, -span, 0, 10, 20, 6, 2.6, WHITE, colorfn=wc, dihedral=0.07, sweep=0.04, steps=8)
    S.wing(30, 0, span, 20, 10, 6, 2.6, WHITE, colorfn=wc, dihedral=0.07, sweep=0.04, steps=8)
    fin = []
    for zz, xl, c in ((2, -74, 18), (22, -84, 12)):
        fin.append(np.array([(xl - c * (1 - math.cos(2 * math.pi * j / 12)) / 2, 1.0 * math.sin(2 * math.pi * j / 12), zz) for j in range(12)]))
    S.loft(fin, WHITE)
    S.wing(-82, -24, 0, 9, 12, 22.5, 1.6, WHITE)
    S.wing(-82, 0, 24, 12, 9, 22.5, 1.6, WHITE)
    return S


def heli():
    S = Scene()
    pc = lambda c: GLASS if (c[0] > 12 and c[2] > -2 and c[1] * 0 == 0 and c[0] - c[2] * 0.6 > 14) else (BLUE if abs(c[2] + 3) < 1.8 else WHITE)
    S.body([(-20, 0, 2, 4, 5), (-10, 0, 0, 11, 12), (8, 0, 0, 14, 14), (24, 0, -1, 12, 12), (34, 0, -3, 7, 8), (38, 0, -4, 2, 2)],
           WHITE, n=22, colorfn=pc)
    S.cyl((-20, 0, 3), (-82, 0, 6), 3, WHITE, r1=1.6)
    S.box(-84, -76, -0.8, 0.8, 4, 20, BLUE)
    S.wing(-66, -11, 0, 7, 9, 4, 1.2, BLUE); S.wing(-66, 0, 11, 9, 7, 4, 1.2, BLUE)
    S.disc((-80, 3, 8), (0, 1, 0), 10, alpha=0.25)
    for y in (-15, 15):
        S.cyl((-24, y, -22), (30, y, -22), 1.2, DARK)
        S.cyl((30, y, -22), (36, y, -18), 1.2, DARK)
        for x in (-10, 18):
            S.cyl((x, y, -22), (x, y * 0.55, -8), 1.0, DARK)
    S.cyl((6, 0, 13), (6, 0, 20), 2.2, DARK)
    S.cyl((6, 0, 20), (6, 0, 22.5), 4.0, GREY)
    S.disc((6, 0, 21), (0, 0, 1), 74, alpha=0.06)
    for a in (0.42, 0.42 + math.pi):
        ca, sa = math.cos(a), math.sin(a)
        p0 = np.array([6 + 4 * ca, 4 * sa, 21.5]); p1 = np.array([6 + 72 * ca, 72 * sa, 21.5])
        nrm = np.array([-sa, ca, 0]) * 3
        S.add([p0 - nrm, p1 - nrm, p1 + nrm, p0 + nrm], DARK, 1.0, 0.6)
        q0 = np.array([6 + 64 * ca, 64 * sa, 21.6])
        S.add([q0 - nrm, p1 - nrm, p1 + nrm, q0 + nrm], YEL, 1.0, 0.4)
    return S


def multi():
    S = Scene()
    S.body([(-20, 0, 0, 10, 4), (-12, 0, 1, 16, 7), (12, 0, 1, 16, 7), (20, 0, 0, 10, 4)], WHITE, n=20,
           colorfn=lambda c: GLASS if (c[2] > 6.5) else WHITE)
    S.cyl((18, 0, -2), (24, 0, -2), 3.4, GLASS, spec=1.0)
    for i, a in enumerate((45, 135, 225, 315)):
        r = math.radians(a); x, y = 50 * math.cos(r), 50 * math.sin(r)
        S.cyl((x * 0.25, y * 0.25, 0), (x, y, 0), 2.4, DARK, n=10)
        S.cyl((x, y, -3), (x, y, 6), 5, (70, 76, 84))
        S.cyl((x, y, 6), (x, y, 8), 1.6, GREY)
        S.disc((x, y, 8), (0, 0, 1), 26, alpha=0.16)
        b = math.radians(a * 1.7 + 20)
        col = RED if a in (135, 225) else WHITE
        d = np.array([math.cos(b), math.sin(b), 0]); nrm = np.array([-d[1], d[0], 0]) * 2.4
        c0 = np.array([x, y, 8.2])
        S.add([c0 - 25 * d - nrm, c0 + 25 * d - nrm, c0 + 25 * d + nrm, c0 - 25 * d + nrm], col, 1.0, 0.5)
        S.cyl((x, y, -3), (x, y, -16), 1.0, DARK)
    for y in (-7, 7):
        S.box(-22, -20.5, y - 1.5, y + 1.5, -1, 1, MINT, spec=0)
    return S


def car():
    S = Scene()
    def bc(c):
        if c[2] > 14 and -12 < c[0] < 22: return GLASS
        if abs(c[1]) < 6 and c[2] > 8: return BLUE
        return WHITE
    S.body([(-56, 0, 6, 20, 5), (-44, 0, 7, 25, 8), (-20, 0, 8, 25, 10), (10, 0, 9, 23, 12), (40, 0, 6, 22, 8), (62, 0, 3, 18, 4), (68, 0, 2, 10, 2)],
           WHITE, n=24, colorfn=bc)
    for x in (-38, 40):
        for y in (-29, 29):
            S.cyl((x, y - 7, -2), (x, y + 7, -2), 13, BLACK, n=22, spec=0.15)
            S.cyl((x, y + (7.2 if y > 0 else -7.2), -2), (x, y + (7.6 if y > 0 else -7.6), -2), 6, GREY, n=16, spec=0.9)
    S.box(-64, -56, -26, 26, 20, 22, DARK)
    S.box(-66, -64, -26, 26, 12, 22, YEL)
    for y in (-14, 14):
        S.box(-60, -57, y - 1, y + 1, 9, 20, DARK)
    return S


def boat():
    S = Scene()
    def hull_shape(t):
        u, v = math.cos(t), math.sin(t)
        return (u, v if v > 0 else v * (0.6 + 0.4 * abs(u)) * 1.0)
    def hc(c):
        if c[2] > 4.5: return WOOD
        if c[2] > 2.4: return WHITE
        if c[2] > -2.2: return BLACK
        return RED
    S.body([(-74, 0, 5, 20, 7), (-60, 0, 4, 24, 11), (-10, 0, 3, 25, 13), (40, 0, 3, 22, 13), (66, 0, 4, 13, 11), (82, 0, 6, 2, 6)],
           WHITE, n=26, colorfn=hc, shape=lambda t: (math.cos(t), max(-1.0, min(0.45, math.sin(t)))), spec=0.3)
    S.box(-38, 22, -15, 15, 8, 20, WHITE, colors={1: WHITE})
    S.box(4, 26, -12, 12, 20, 30, WHITE)
    S.box(25.6, 26.4, -10, 10, 22, 28, GLASS, spec=1.0)
    S.box(-34, 0, -16, 16, 20, 21, (200, 60, 50))
    S.cyl((-18, 0, 20), (-20, 0, 40), 6, YEL, n=18)
    S.cyl((-20, 0, 40), (-20.5, 0, 44), 6, BLACK, n=18)
    S.cyl((14, 0, 30), (14, 0, 46), 0.8, DARK)
    S.box(12, 16, -6, 6, 44, 45, DARK)
    for x in (-60, 52):
        S.cyl((x, 0, 6), (x, 0, 10), 2.4, DARK)
    return S


def robot():
    S = Scene()
    for y in (-30, 30):
        rings = []
        for yy in (y - 10, y + 10):
            pts = []
            for j in range(24):
                t = 2 * math.pi * j / 24
                ux, uz = math.cos(t), math.sin(t)
                px = (52 if ux > 0 else -52) + 12 * ux if abs(ux) > 0 else 0
                px = np.sign(ux) * 46 + 12 * ux
                pts.append((px, yy, 2 + 12 * uz))
            rings.append(np.array(pts))
        S.loft(rings, (46, 50, 56), spec=0.15)
        for x in (-44, -15, 15, 44):
            S.cyl((x, y + (10.2 if y > 0 else -10.2), 2), (x, y + (11 if y > 0 else -11), 2), 7, GREY, n=16, spec=0.8)
    S.box(-44, 44, -21, 21, 6, 22, WHITE, colors={1: WHITE})
    S.box(-40, -18, -14, 14, 22, 23, BLUE)
    S.cyl((8, 0, 22), (8, 0, 32), 15, DARK, n=24)
    S.cyl((14, 0, 28), (52, 0, 30), 3, DARK, n=12)
    S.cyl((52, 0, 30), (56, 0, 30.2), 4, BLACK, n=12)
    for y in (-4, 4):
        S.box(20.5, 22, y - 1.5, y + 1.5, 27, 30, MINT, spec=0)
    S.cyl((8, 0, 32), (8, 0, 33), 5, MINT)
    return S


def flying_wing():
    S = Scene()
    wc = lambda c: BLUE if abs(c[1]) > 62 else (YEL if abs(c[1]) < 4 and c[2] > 3 else WHITE)
    S.wing(40, -78, 0, 34, 62, 2, 7, WHITE, sweep=0.55, colorfn=wc, steps=8)
    S.wing(40, 0, 78, 62, 34, 2, 7, WHITE, sweep=0.55, colorfn=wc, steps=8)
    S.body([(-30, 0, 3, 3, 3), (-10, 0, 4, 8, 6), (20, 0, 4, 9, 7), (40, 0, 3, 7, 5), (50, 0, 2, 2, 2)], WHITE, n=18,
           colorfn=lambda c: GLASS if (c[0] > 18 and c[2] > 7) else WHITE)
    for sgn in (-1, 1):
        rings = [np.array([(-4 - 16 * (1 - math.cos(2 * math.pi * j / 10)) / 2, sgn * 78, 2 + z) for j in range(10)]) for z in (0,)]
        S.add([(-2, sgn * 78, 1), (-20, sgn * 78, 1), (-24, sgn * 78, 16), (-14, sgn * 78, 16)], BLUE, 1.0, 0.3)
    S.disc((-32, 0, 3), (1, 0, 0), 22, alpha=0.2)
    S.box(-32.5, -31.5, -1.2, 1.2, -18, 22, BLACK)
    return S


def speedboat():
    S = Scene()
    def hc(c):
        if c[2] > 4.5: return WHITE
        if c[2] > 0: return BLUE
        return RED
    S.body([(-70, 0, 4, 18, 8), (-30, 0, 3, 20, 10), (20, 0, 3, 18, 10), (55, 0, 4, 11, 9), (80, 0, 6, 1.5, 5)],
           WHITE, n=24, colorfn=hc, shape=lambda t: (math.cos(t), max(-1.0, min(0.45, math.sin(t)))), spec=0.5)
    S.body([(-20, 0, 8, 8, 3), (0, 0, 9, 11, 6), (18, 0, 9, 10, 5), (28, 0, 8, 6, 2)], GLASS, n=16, spec=1.0,
           shape=lambda t: (math.cos(t), max(0, math.sin(t))))
    for y in (-9, 9):
        S.box(-80, -68, y - 4, y + 4, 2, 14, DARK)
        S.box(-82, -80, y - 3, y + 3, -6, 12, (40, 44, 50))
    S.box(-74, -72, -18, 18, 7, 8, DARK)
    return S


def aerobat():
    return plane(main=WHITE, acc=RED, acc2=BLUE, low=True)


def vtail_plane():
    return plane(acc=(20, 150, 120), acc2=YEL, vtail=True, gear=False)


def dlg():
    return glider(acc=(240, 120, 0), span=74)


TEMPLATES = [("tpl_trainer", plane), ("tpl_aero", aerobat), ("tpl_wing", flying_wing), ("tpl_vtail", vtail_plane),
             ("tpl_glider", glider), ("tpl_dlg", dlg), ("tpl_heli", heli), ("tpl_boat", boat), ("tpl_boat2", speedboat),
             ("tpl_car", car), ("tpl_multi", multi), ("tpl_robot", robot)]


MODELS = [("mdl_plane", plane), ("mdl_glider", glider), ("mdl_heli", heli), ("mdl_multi", multi),
          ("mdl_car", car), ("mdl_boat", boat), ("mdl_robot", robot)]


def render_all(out_dir, s):
    os.makedirs(out_dir, exist_ok=True)
    for name, fn in MODELS:
        render(fn(), os.path.join(out_dir, name + ".png"), s)
    for name, fn in TEMPLATES:                     # wizard / model-type thumbnails
        render(fn(), os.path.join(out_dir, name + ".png"), s, w0=98, h0=40)


if __name__ == "__main__":
    import sys
    render_all(sys.argv[1], float(sys.argv[2]) if len(sys.argv) > 2 else 5 / 3)
