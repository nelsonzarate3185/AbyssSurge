import math
import re
from PIL import Image, ImageDraw, ImageFilter, ImageFont

GOLD = "#FFCD46"


def hexrgb(h):
    h = h.lstrip("#")
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))


def lerp(a, b, t):
    return a + (b - a) * t


def lerp_color(c1, c2, t):
    return tuple(int(round(lerp(c1[i], c2[i], t))) for i in range(3))


def blend_over_black(rgb, alpha):
    return lerp_color((0, 0, 0), rgb, alpha)


FONT_PATH = "C:/Windows/Fonts/georgiab.ttf"


def glow_pair(size, draw_fn, glow_rgb, glow_alpha, blur_radius, boost=1.6):
    crisp = Image.new("RGBA", size, (0, 0, 0, 0))
    d = ImageDraw.Draw(crisp)
    draw_fn(d)
    alpha = crisp.split()[3]
    glow_solid = Image.new("RGBA", size, (*glow_rgb, int(255 * glow_alpha)))
    glow = Image.composite(glow_solid, Image.new("RGBA", size, (0, 0, 0, 0)), alpha)
    glow = glow.filter(ImageFilter.GaussianBlur(blur_radius))
    r, g, b, a = glow.split()
    a = a.point(lambda p: min(255, int(p * boost)))
    glow = Image.merge("RGBA", (r, g, b, a))
    return glow, crisp


def radial_multistop(size, cx, cy, r_min, r_max, stops):
    img = Image.new("RGBA", size, (0, 0, 0, 0))
    draw = ImageDraw.Draw(img)
    steps = 220
    for i in range(steps, -1, -1):
        t = i / steps
        r = lerp(r_min, r_max, t)
        for j in range(len(stops) - 1):
            f0, c0 = stops[j]
            f1, c1 = stops[j + 1]
            if f0 <= t <= f1 or j == len(stops) - 2:
                local_t = (t - f0) / (f1 - f0) if f1 > f0 else 0
                local_t = max(0, min(1, local_t))
                color = tuple(int(round(lerp(c0[k], c1[k], local_t))) for k in range(4))
                break
        draw.ellipse([cx - r, cy - r, cx + r, cy + r], fill=color)
    return img


def radial_flare(size, cx, cy, r, inner_rgba, outer_rgb):
    img = Image.new("RGBA", size, (0, 0, 0, 0))
    draw = ImageDraw.Draw(img)
    steps = 60
    for i in range(steps, -1, -1):
        t = i / steps
        rr = r * t
        a = int(lerp(inner_rgba[3], 0, t))
        color = (*lerp_color(inner_rgba[:3], outer_rgb, t), a)
        draw.ellipse([cx - rr, cy - rr, cx + rr, cy + rr], fill=color)
    return img


def draw_base(size, cx, cy, R, accent_hex, ticks_total=16, ticks_lit=0):
    accent = hexrgb(accent_hex)
    img = Image.new("RGBA", size, (0, 0, 0, 255))

    bg_stops = [
        (0.0, (*blend_over_black(accent, 0.22), 255)),
        (0.45, (*hexrgb("#120b24"), 255)),
        (1.0, (*hexrgb("#07050f"), 255)),
    ]
    bg = radial_multistop(size, cx, cy + R * 0.15, R * 0.1, R * 2.2, bg_stops)
    img = Image.alpha_composite(img, bg)

    vign_stops = [(0.0, (0, 0, 0, 0)), (1.0, (0, 0, 0, int(255 * 0.55)))]
    vign = radial_multistop(size, cx, cy, R * 1.05, R * 2.15, vign_stops)
    img = Image.alpha_composite(img, vign)

    def ring_shape(d):
        w = R * 0.045
        bbox = [cx - R * 0.72, cy - R * 0.72, cx + R * 0.72, cy + R * 0.72]
        d.ellipse(bbox, outline=accent, width=max(1, int(w)))

    glow, crisp = glow_pair(size, ring_shape, accent, 0.65, R * 0.11, boost=1.5)
    img = Image.alpha_composite(img, glow)
    img = Image.alpha_composite(img, crisp)

    tick_layer = Image.new("RGBA", size, (0, 0, 0, 0))
    td = ImageDraw.Draw(tick_layer)
    for i in range(ticks_total):
        a = (i / ticks_total) * math.pi * 2 - math.pi / 2
        lit = i < ticks_lit
        r_outer = R * 0.72 - R * 0.04
        r_inner = r_outer - (R * 0.06 if lit else R * 0.03)
        x1, y1 = cx + math.cos(a) * r_outer, cy + math.sin(a) * r_outer
        x2, y2 = cx + math.cos(a) * r_inner, cy + math.sin(a) * r_inner
        color = hexrgb(GOLD) if lit else (*accent, int(255 * 0.3))
        if len(color) == 3:
            color = (*color, 255)
        width = max(1, int(R * 0.014 if lit else R * 0.007))
        td.line([x1, y1, x2, y2], fill=color, width=width)
    img = Image.alpha_composite(img, tick_layer)

    return img, accent


def taper_blade(p1, p2, width_mid, width_end):
    dx, dy = p2[0] - p1[0], p2[1] - p1[1]
    length = math.hypot(dx, dy)
    nx, ny = -dy / length, dx / length
    mid = ((p1[0] + p2[0]) / 2, (p1[1] + p2[1]) / 2)
    return [
        (p1[0] + nx * width_end, p1[1] + ny * width_end),
        (mid[0] + nx * width_mid, mid[1] + ny * width_mid),
        (p2[0] + nx * width_end, p2[1] + ny * width_end),
        (p2[0] - nx * width_end, p2[1] - ny * width_end),
        (mid[0] - nx * width_mid, mid[1] - ny * width_mid),
        (p1[0] - nx * width_end, p1[1] - ny * width_end),
    ]


def draw_key(cx, cy, R, accent):
    bow_y = cy - R * 0.32
    bow_r = R * 0.24

    def bow_shape(d):
        d.ellipse([cx - bow_r, bow_y - bow_r, cx + bow_r, bow_y + bow_r],
                  outline=accent, width=max(1, int(R * 0.07)))

    glow, crisp = glow_pair((512, 512), bow_shape, accent, 0.7, R * 0.1, boost=1.5)
    layers = [glow, crisp]

    core = radial_flare((512, 512), cx, bow_y, bow_r * 0.9, (255, 250, 235, 242), accent)
    layers.append(core)

    def shaft_shape(d):
        shaft_w = R * 0.07
        d.rectangle([cx - shaft_w / 2, bow_y + bow_r - R * 0.02,
                     cx + shaft_w / 2, bow_y + bow_r - R * 0.02 + R * 0.62], fill=accent)
        shaft_bottom = bow_y + bow_r - R * 0.02 + R * 0.62
        d.rectangle([cx, shaft_bottom - R * 0.16, cx + R * 0.16, shaft_bottom - R * 0.1], fill=accent)
        d.rectangle([cx, shaft_bottom - R * 0.05, cx + R * 0.12, shaft_bottom + R * 0.01], fill=accent)

    glow2, crisp2 = glow_pair((512, 512), shaft_shape, accent, 0.7, R * 0.1, boost=1.5)
    layers += [glow2, crisp2]
    return layers


def draw_blades(cx, cy, R, accent):
    length = R * 0.62
    a1 = taper_blade(
        (cx - length * math.cos(0.5), cy - length * math.sin(0.5)),
        (cx + length * math.cos(0.5), cy + length * math.sin(0.5)),
        R * 0.075, R * 0.012,
    )
    a2 = taper_blade(
        (cx + length * math.cos(0.5), cy - length * math.sin(0.5)),
        (cx - length * math.cos(0.5), cy + length * math.sin(0.5)),
        R * 0.075, R * 0.012,
    )

    def shape(d):
        d.polygon(a1, fill=accent)
        d.polygon(a2, fill=accent)

    glow, crisp = glow_pair((512, 512), shape, accent, 0.7, R * 0.1, boost=1.5)
    core = radial_flare((512, 512), cx, cy, R * 0.22, (255, 245, 230, 230), accent)
    return [glow, crisp, core]


def draw_rank_glyph(cx, cy, R, letter, accent):
    font = ImageFont.truetype(FONT_PATH, int(R * 1.05))

    def shape(d):
        d.text((cx, cy + R * 0.06), letter, font=font, fill=(244, 238, 255, 255), anchor="mm")

    glow, crisp = glow_pair((512, 512), shape, accent, 0.75, R * 0.18, boost=1.6)
    return [glow, crisp]


def draw_crown(cx, cy, R, accent):
    base_y = cy + R * 0.22
    top_y = cy - R * 0.38
    w = R * 0.56
    pts = [
        (cx - w, base_y),
        (cx - w, cy - R * 0.02),
        (cx - w * 0.5, top_y),
        (cx - w * 0.16, cy - R * 0.05),
        (cx, top_y - R * 0.1),
        (cx + w * 0.16, cy - R * 0.05),
        (cx + w * 0.5, top_y),
        (cx + w, cy - R * 0.02),
        (cx + w, base_y),
    ]

    def shape(d):
        d.polygon(pts, fill=accent)

    glow, crisp = glow_pair((512, 512), shape, accent, 0.7, R * 0.1, boost=1.5)

    jewel_layer = Image.new("RGBA", (512, 512), (0, 0, 0, 0))
    jd = ImageDraw.Draw(jewel_layer)
    for p in [(cx - w * 0.5, top_y), (cx, top_y - R * 0.1), (cx + w * 0.5, top_y)]:
        jd.ellipse([p[0] - R * 0.045, p[1] - R * 0.045, p[0] + R * 0.045, p[1] + R * 0.045],
                    fill=hexrgb("#3a1800") + (255,))
    return [glow, crisp, jewel_layer]


def draw_shield(cx, cy, R, accent):
    w = R * 0.46
    top_y = cy - R * 0.42
    mid_y = cy + R * 0.02
    tip_y = cy + R * 0.5

    def shape(d):
        pts = [(cx - w, top_y), (cx + w, top_y), (cx + w, mid_y)]
        pts += quad_bezier_points((cx + w, mid_y), (cx + w, tip_y - R * 0.1), (cx, tip_y))[1:]
        pts += quad_bezier_points((cx, tip_y), (cx - w, tip_y - R * 0.1), (cx - w, mid_y))[1:]
        d.polygon(pts, fill=accent)

    glow, crisp = glow_pair((512, 512), shape, accent, 0.7, R * 0.1, boost=1.5)

    cut_layer = Image.new("RGBA", (512, 512), (0, 0, 0, 0))
    cd = ImageDraw.Draw(cut_layer)
    cd.polygon([
        (cx, top_y + R * 0.14),
        (cx + R * 0.14, cy),
        (cx, cy + R * 0.22),
        (cx - R * 0.14, cy),
    ], fill=hexrgb("#07050f") + (255,))
    return [glow, crisp, cut_layer]


def draw_compass(cx, cy, R, accent):
    def lines_shape(d):
        width = max(1, int(R * 0.018))
        for i in range(8):
            a = (i / 8) * math.pi * 2
            long = i % 2 == 0
            r1, r2 = R * 0.08, (R * 0.42 if long else R * 0.26)
            x1, y1 = cx + math.cos(a) * r1, cy + math.sin(a) * r1
            x2, y2 = cx + math.cos(a) * r2, cy + math.sin(a) * r2
            d.line([x1, y1, x2, y2], fill=accent, width=width)

    glow, crisp = glow_pair((512, 512), lines_shape, accent, 0.7, R * 0.1, boost=1.5)

    def dots_shape(d):
        for i in range(5):
            a = (i / 5) * math.pi * 2 - math.pi / 2
            r = R * 0.58
            x, y = cx + math.cos(a) * r, cy + math.sin(a) * r
            d.ellipse([x - R * 0.035, y - R * 0.035, x + R * 0.035, y + R * 0.035], fill=hexrgb(GOLD))

    gold = hexrgb(GOLD)
    glow2, crisp2 = glow_pair((512, 512), dots_shape, gold, 0.7, R * 0.1, boost=1.5)
    return [glow, crisp, glow2, crisp2]


def quad_bezier_points(p0, p1, p2, n=24):
    pts = []
    for i in range(n + 1):
        t = i / n
        x = (1 - t) ** 2 * p0[0] + 2 * (1 - t) * t * p1[0] + t ** 2 * p2[0]
        y = (1 - t) ** 2 * p0[1] + 2 * (1 - t) * t * p1[1] + t ** 2 * p2[1]
        pts.append((x, y))
    return pts


def draw_converge(cx, cy, R, accent):
    angles = [math.pi * 0.75, math.pi * 1.75, math.pi * 0.25]

    def shape(d):
        width = max(1, int(R * 0.03))
        for a in angles:
            sx, sy = cx + math.cos(a) * R * 0.55, cy + math.sin(a) * R * 0.55
            ctrl = (cx + math.cos(a) * R * 0.2, cy + math.sin(a) * R * 0.2)
            pts = quad_bezier_points((sx, sy), ctrl, (cx, cy))
            d.line(pts, fill=accent, width=width, joint="curve")

    glow, crisp = glow_pair((512, 512), shape, accent, 0.7, R * 0.1, boost=1.5)
    core = radial_flare((512, 512), cx, cy, R * 0.26, (255, 250, 240, 242), accent)
    return [glow, crisp, core]


RANKS = ["C", "B", "A", "S"]
RANK_COLORS = {"C": "#9D4EDD", "B": "#B75CFF", "A": "#CF5CFF", "S": "#E85AD9"}


def badge_list():
    badges = [
        {"name": "Despertar", "accent": "#8F86B8", "ticks_lit": 1,
         "draw": lambda cx, cy, R, acc: draw_key(cx, cy, R, acc)},
        {"name": "Primera Mazmorra", "accent": "#E0612B", "ticks_lit": 3,
         "draw": lambda cx, cy, R, acc: draw_blades(cx, cy, R, acc)},
    ]
    for i, r in enumerate(RANKS):
        badges.append({
            "name": f"Rango {r}", "accent": RANK_COLORS[r],
            "ticks_lit": round(((i + 1) / len(RANKS)) * 16),
            "draw": (lambda letter: lambda cx, cy, R, acc: draw_rank_glyph(cx, cy, R, letter, acc))(r),
        })
    badges += [
        {"name": "Monarca", "accent": "#FFCD46", "ticks_lit": 16,
         "draw": lambda cx, cy, R, acc: draw_crown(cx, cy, R, acc)},
        {"name": "Gremio", "accent": "#00B8C9", "ticks_lit": 5, "future": True,
         "draw": lambda cx, cy, R, acc: draw_shield(cx, cy, R, acc)},
        {"name": "Explorador Abisal", "accent": "#2FB88A", "ticks_lit": 10,
         "draw": lambda cx, cy, R, acc: draw_compass(cx, cy, R, acc)},
        {"name": "El Ultimo Capitulo", "accent": "#F2E2B6", "ticks_lit": 16,
         "draw": lambda cx, cy, R, acc: draw_converge(cx, cy, R, acc)},
    ]
    return badges


def slugify(name):
    s = name.lower()
    s = (s.replace("á", "a").replace("é", "e").replace("í", "i")
           .replace("ó", "o").replace("ú", "u"))
    s = re.sub(r"[^a-z0-9]+", "-", s).strip("-")
    return s


def render_badge(badge):
    cx, cy, R = 256, 256, 170
    img, accent = draw_base((512, 512), cx, cy, R, badge["accent"],
                             ticks_total=16, ticks_lit=badge["ticks_lit"])
    for layer in badge["draw"](cx, cy, R, accent):
        img = Image.alpha_composite(img, layer)
    return img.convert("RGB")


if __name__ == "__main__":
    import sys
    out_dir = sys.argv[1] if len(sys.argv) > 1 else "."
    for b in badge_list():
        im = render_badge(b)
        path = f"{out_dir}/badge-{slugify(b['name'])}.png"
        im.save(path, "PNG")
        print(path)
