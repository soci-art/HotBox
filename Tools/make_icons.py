import math, struct, zlib

N = 1024
SS = 2          # subsamples per axis
OUT = 512       # render resolution before upscale

def clamp(v, a=0.0, b=1.0):
    return a if v < a else b if v > b else v

def smoothstep(e0, e1, x):
    t = clamp((x - e0) / (e1 - e0))
    return t * t * (3 - 2 * t)

def sd_rrect(px, py, x0, y0, x1, y1, r):
    cx, cy = (x0 + x1) / 2, (y0 + y1) / 2
    hx, hy = (x1 - x0) / 2 - r, (y1 - y0) / 2 - r
    dx, dy = abs(px - cx) - hx, abs(py - cy) - hy
    ax, ay = max(dx, 0.0), max(dy, 0.0)
    return math.hypot(ax, ay) + min(max(dx, dy), 0.0) - r

def over(dst, src):
    sr, sg, sb, sa = src
    if sa <= 0:
        return dst
    dr, dg, db, da = dst
    oa = sa + da * (1 - sa)
    if oa <= 0:
        return (0, 0, 0, 0)
    return ((sr * sa + dr * da * (1 - sa)) / oa,
            (sg * sa + dg * da * (1 - sa)) / oa,
            (sb * sa + db * da * (1 - sa)) / oa,
            oa)

# geometry (normalised)
BODY = (0.246, 0.302, 0.754, 0.846, 0.052)
CHIM = (0.470, 0.246, 0.530, 0.340, 0.013)
OPEN = (0.414, 0.592, 0.586, 0.860, 0.086)
MOUTH_Y = 0.778

def sd_arch(px, py):
    pill = sd_rrect(px, py, *OPEN)
    flat = py - MOUTH_Y
    return max(pill, flat)

def coverage(sd, soft=0.0035):
    return 1.0 - smoothstep(-soft, soft, sd)

def sample(x, y, mode):
    """x,y in 0..1"""
    # ---- background ----
    if mode == "light":
        R = math.hypot(x - 0.5, (y - 0.62) * 0.95) / 0.78
        t = smoothstep(0.0, 1.0, R)
        bg = (1.0 + (0.949 - 1.0) * t,
              0.980 + (0.906 - 0.980) * t,
              0.953 + (0.839 - 0.953) * t, 1.0)
    elif mode == "dark":
        R = math.hypot(x - 0.5, (y - 0.55) * 0.9) / 0.62
        t = smoothstep(0.0, 1.0, R)
        bg = (0.204 + (0.031 - 0.204) * t,
              0.086 + (0.027 - 0.086) * t,
              0.031 + (0.024 - 0.031) * t, 1.0)
    else:  # tinted
        bg = (0.0, 0.0, 0.0, 1.0)

    c = bg

    body_sd = min(sd_rrect(x, y, *BODY), sd_rrect(x, y, *CHIM))
    open_sd = sd_arch(x, y)

    # contact shadow (light only), soft dark bloom under the kiln
    if mode == "light":
        d = math.hypot((x - 0.5) / 0.34, (y - 0.70) / 0.26)
        a = max(0.0, 1.0 - d)
        c = over(c, (0.42, 0.22, 0.06, 0.16 * a * a))

    # heat halo around the body
    if mode != "tinted":
        hd = math.hypot((x - 0.5) / 0.46, (y - 0.58) / 0.46)
        ha = max(0.0, 1.0 - hd)
        ha = ha * ha * (0.22 if mode == "dark" else 0.12)
        c = over(c, (1.0, 0.45 if mode == "dark" else 0.62, 0.22, ha))

    if mode == "light":
        body_col = (0.722, 0.216, 0.035)
        open_col = (1.000, 0.796, 0.514)
        vent_col = (1.000, 0.667, 0.376)
        core_col = (1.000, 0.925, 0.792)
    elif mode == "dark":
        body_col = (1.000, 0.439, 0.200)
        open_col = (1.000, 0.851, 0.647)
        vent_col = (1.000, 0.588, 0.361)
        core_col = (1.000, 0.965, 0.902)
    else:
        body_col = (1.0, 1.0, 1.0)
        open_col = (0.0, 0.0, 0.0)
        vent_col = (1.0, 1.0, 1.0)
        core_col = (0.0, 0.0, 0.0)

    # body, with a soft vertical shade so it is not a flat slab
    bc = coverage(body_sd)
    if bc > 0:
        t = clamp((y - BODY[1]) / (BODY[3] - BODY[1]))
        shade = 0.90 + 0.10 * (1 - t)
        shaded = (body_col[0] * shade, body_col[1] * shade, body_col[2] * shade)
        c = over(c, (*shaded, bc))

    # opening, with a hot core
    oc = coverage(open_sd)
    if oc > 0:
        # gradient inside the opening: brighter at the bottom
        t = clamp((y - OPEN[1]) / (MOUTH_Y - OPEN[1]))
        col = tuple(core_col[i] * (0.45 + 0.55 * t) + open_col[i] * (1 - (0.45 + 0.55 * t)) for i in range(3))
        c = over(c, (*col, oc))

    return c

def render(mode):
    px = bytearray()
    inv = 1.0 / OUT
    for j in range(OUT):
        for i in range(OUT):
            r = g = b = 0.0
            for sy in range(SS):
                for sx in range(SS):
                    x = (i + (sx + 0.5) / SS) * inv
                    y = (j + (sy + 0.5) / SS) * inv
                    sr, sg, sb, _ = sample(x, y, mode)
                    r += sr; g += sg; b += sb
            k = 1.0 / (SS * SS)
            px += bytes((int(clamp(r * k) * 255 + 0.5),
                         int(clamp(g * k) * 255 + 0.5),
                         int(clamp(b * k) * 255 + 0.5)))
    return px

def upscale_and_write(raw, path, size=OUT, out=N):
    # bilinear upscale
    rows = []
    inv = 1.0 / out
    scale = size / out
    for j in range(out):
        fy = (j + 0.5) * scale - 0.5
        y0 = int(math.floor(fy)); ty = fy - y0
        y0 = max(0, min(size - 1, y0)); y1 = max(0, min(size - 1, y0 + 1))
        row = bytearray()
        base0 = y0 * size * 3
        base1 = y1 * size * 3
        for i in range(out):
            fx = (i + 0.5) * scale - 0.5
            x0 = int(math.floor(fx)); tx = fx - x0
            x0 = max(0, min(size - 1, x0)); x1 = max(0, min(size - 1, x0 + 1))
            for ch in range(3):
                v00 = raw[base0 + x0 * 3 + ch]; v10 = raw[base0 + x1 * 3 + ch]
                v01 = raw[base1 + x0 * 3 + ch]; v11 = raw[base1 + x1 * 3 + ch]
                v = (v00 * (1 - tx) + v10 * tx) * (1 - ty) + (v01 * (1 - tx) + v11 * tx) * ty
                row.append(int(clamp(v / 255.0) * 255 + 0.5))
        rows.append(bytes(row))

    def chunk(tag, data):
        c = struct.pack(">I", len(data)) + tag + data
        return c + struct.pack(">I", zlib.crc32(tag + data) & 0xffffffff)

    raw_img = b"".join(b"\x00" + r for r in rows)
    png = (b"\x89PNG\r\n\x1a\n"
           + chunk(b"IHDR", struct.pack(">IIBBBBB", out, out, 8, 2, 0, 0, 0))
           + chunk(b"IDAT", zlib.compress(raw_img, 9))
           + chunk(b"IEND", b""))
    open(path, "wb").write(png)
    print("wrote", path, len(png), "bytes")

import os
base = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "Probe", "Assets.xcassets", "AppIcon.appiconset") + os.sep
for mode, name in (("light", "AppIcon1024.png"),
                   ("dark", "AppIconDark1024.png"),
                   ("tinted", "AppIconTint1024.png")):
    upscale_and_write(render(mode), base + name)
