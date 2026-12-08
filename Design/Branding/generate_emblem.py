import math
import random
from PIL import Image, ImageDraw, ImageFilter, ImageFont, ImageChops

VIOLET = (160, 70, 255)
CYAN = (0, 220, 255)
GOLD = (255, 205, 70)
BG_CENTER = (28, 16, 48)
BG_OUTER = (4, 2, 8)


def lerp(a, b, t):
    return a + (b - a) * t


def lerp_color(c1, c2, t):
    return tuple(int(round(lerp(c1[i], c2[i], t))) for i in range(3))


def radial_background(size):
    w, h = size
    cx, cy = w / 2, h * 0.52
    maxr = math.hypot(max(cx, w - cx), max(cy, h - cy))
    img = Image.new("RGB", size, BG_OUTER)
    draw = ImageDraw.Draw(img)
    steps = 220
    for i in range(steps, 0, -1):
        t = i / steps
        r = maxr * t
        color = lerp_color(BG_OUTER, BG_CENTER, 1 - t)
        bbox = [cx - r, cy - r, cx + r, cy + r]
        draw.ellipse(bbox, fill=color)
    return img


def add_vignette(img, strength=160):
    w, h = img.size
    vignette = Image.new("L", (w, h), 0)
    vd = ImageDraw.Draw(vignette)
    cx, cy = w / 2, h / 2
    maxr = math.hypot(cx, cy)
    steps = 160
    for i in range(steps):
        t = i / steps
        r = maxr * (1 - t) * 1.05
        val = int(strength * (1 - t) ** 2)
        vd.ellipse([cx - r, cy - r, cx + r, cy + r], fill=val)
    vignette = vignette.filter(ImageFilter.GaussianBlur(w * 0.03))
    black = Image.new("RGB", (w, h), (0, 0, 0))
    return Image.composite(black, img, vignette.point(lambda p: 255 - p))


def glow_layer(size, draw_fn, blur_radius, boost=1.0):
    layer = Image.new("RGBA", size, (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)
    draw_fn(d)
    blurred = layer.filter(ImageFilter.GaussianBlur(blur_radius))
    if boost != 1.0:
        r, g, b, a = blurred.split()
        a = a.point(lambda p: min(255, int(p * boost)))
        blurred = Image.merge("RGBA", (r, g, b, a))
    return blurred


def screen_blend(base, overlay):
    base_rgb = base.convert("RGB")
    over_rgb = Image.new("RGB", base.size, (0, 0, 0))
    over_rgb.paste(overlay.convert("RGB"), (0, 0), overlay.split()[3])
    return ImageChops.screen(base_rgb, over_rgb)


def ring_and_ticks(cx, cy, R, rng):
    gap_center = math.pi / 2
    gap_half = 0.34
    start_deg = math.degrees(gap_center + gap_half)
    end_deg = math.degrees(gap_center - gap_half) + 360

    def draw_ring(d, width, color):
        bbox = [cx - R, cy - R, cx + R, cy + R]
        d.arc(bbox, start_deg, end_deg, fill=color, width=width)

    ticks_total = 28
    tick_specs = []
    for i in range(ticks_total):
        ang = (2 * math.pi / ticks_total) * i
        diff = (ang - gap_center + math.pi) % (2 * math.pi) - math.pi
        if abs(diff) < gap_half + 0.05:
            continue
        lit = (i % 4 == 0)
        tick_specs.append((ang, lit))

    def draw_ticks(d, inner_off, outer_off, width, only_lit=None):
        for ang, lit in tick_specs:
            if only_lit is not None and lit != only_lit:
                continue
            color = GOLD if lit else (*VIOLET, 255) if False else VIOLET
            x1 = cx + math.cos(ang) * (R + inner_off)
            y1 = cy + math.sin(ang) * (R + inner_off)
            x2 = cx + math.cos(ang) * (R + outer_off)
            y2 = cy + math.sin(ang) * (R + outer_off)
            d.line([x1, y1, x2, y2], fill=GOLD if lit else VIOLET, width=width)

    return draw_ring, draw_ticks


def build_crack(cx, top_y, bottom_y, segments, max_amp, break_frac, rng):
    pts = []
    for i in range(segments + 1):
        t = i / segments
        y = lerp(top_y, bottom_y, t)
        amp = max_amp * math.sin(t * math.pi) ** 0.6
        x = cx + rng.uniform(-amp, amp)
        pts.append((x, y, t))
    return pts


def width_at(t, break_frac):
    if t < break_frac:
        tt = t / break_frac if break_frac > 0 else 0
        return lerp(5, 30, tt)
    else:
        tt = (t - break_frac) / (1 - break_frac) if break_frac < 1 else 0
        return lerp(30, 6, tt)


def draw_crack_ribbon(draw, pts, break_frac):
    n = len(pts)
    for i in range(n - 1):
        x1, y1, t1 = pts[i]
        x2, y2, t2 = pts[i + 1]
        w1 = width_at(t1, break_frac)
        w2 = width_at(t2, break_frac)
        dx, dy = x2 - x1, y2 - y1
        length = math.hypot(dx, dy) or 1
        nx, ny = -dy / length, dx / length
        poly = [
            (x1 + nx * w1 / 2, y1 + ny * w1 / 2),
            (x2 + nx * w2 / 2, y2 + ny * w2 / 2),
            (x2 - nx * w2 / 2, y2 - ny * w2 / 2),
            (x1 - nx * w1 / 2, y1 - ny * w1 / 2),
        ]
        tmid = (t1 + t2) / 2
        if tmid < break_frac * 0.9:
            color = lerp_color(CYAN, VIOLET, tmid / max(break_frac, 0.01))
        else:
            color = lerp_color(VIOLET, GOLD, min(1.0, (tmid - break_frac * 0.9) / 0.3))
        draw.polygon(poly, fill=color)


def draw_emblem(size, cx, cy, R, seed=7):
    rng = random.Random(seed)
    img = Image.new("RGBA", size, (0, 0, 0, 0))

    draw_ring, draw_ticks = ring_and_ticks(cx, cy, R, rng)

    ring_glow = glow_layer(size, lambda d: draw_ring(d, 14, VIOLET), blur_radius=10, boost=1.3)
    img = Image.alpha_composite(img, ring_glow)

    ring_layer = Image.new("RGBA", size, (0, 0, 0, 0))
    rd = ImageDraw.Draw(ring_layer)
    draw_ring(rd, 6, VIOLET)
    draw_ticks(rd, 6, 22, 4)
    img = Image.alpha_composite(img, ring_layer)

    top_y = cy - R * 1.05
    bottom_y = cy + R * 1.35
    break_frac = 0.62
    pts = build_crack(cx, top_y, bottom_y, 26, R * 0.22, break_frac, rng)

    crack_glow_layer = Image.new("RGBA", size, (0, 0, 0, 0))
    cgd = ImageDraw.Draw(crack_glow_layer)
    draw_crack_ribbon(cgd, pts, break_frac)
    crack_glow = crack_glow_layer.filter(ImageFilter.GaussianBlur(16))
    img = Image.alpha_composite(img, crack_glow)

    crack_layer = Image.new("RGBA", size, (0, 0, 0, 0))
    ckd = ImageDraw.Draw(crack_layer)
    draw_crack_ribbon(ckd, pts, break_frac)
    img = Image.alpha_composite(img, crack_layer)

    break_t = break_frac
    bx = cx + 0
    by = lerp(top_y, bottom_y, break_t)
    for i in range(len(pts) - 1):
        if pts[i][2] <= break_t <= pts[i + 1][2]:
            bx = lerp(pts[i][0], pts[i + 1][0], 0.5)
            by = lerp(pts[i][1], pts[i + 1][1], 0.5)
            break

    core = Image.new("RGBA", size, (0, 0, 0, 0))
    cod = ImageDraw.Draw(core)
    core_r = R * 0.16
    for i in range(18, 0, -1):
        t = i / 18
        rr = core_r * t
        alpha = int(255 * (1 - t) ** 1.4)
        color = lerp_color((255, 255, 255), GOLD, t)
        cod.ellipse([bx - rr, by - rr, bx + rr, by + rr], fill=(*color, alpha))
    core = core.filter(ImageFilter.GaussianBlur(4))
    img = Image.alpha_composite(img, core)

    return img


def compose(size, cx, cy, R, seed=7):
    bg = radial_background(size)
    bg = add_vignette(bg)
    emblem = draw_emblem(size, cx, cy, R, seed=seed)
    emblem_rgb_screen = screen_blend(bg, emblem)
    emblem_rgb_screen = emblem_rgb_screen.convert("RGBA")
    mask = emblem.split()[3]
    final = Image.composite(emblem_rgb_screen, bg.convert("RGBA"), mask)
    return final


def make_icon(path):
    size = (512, 512)
    final = compose(size, 256, 272, 150, seed=7)
    final.convert("RGB").save(path, "PNG")


def make_banner(path):
    size = (1920, 1080)
    final = compose(size, 470, 540, 300, seed=7).convert("RGB")
    draw = ImageDraw.Draw(final)
    try:
        font_abyss = ImageFont.truetype("C:/Windows/Fonts/georgiab.ttf", 150)
        font_surge = ImageFont.truetype("C:/Windows/Fonts/arialbd.ttf", 150)
        font_tag = ImageFont.truetype("C:/Windows/Fonts/arial.ttf", 32)
    except OSError:
        font_abyss = font_surge = font_tag = ImageFont.load_default()

    tx = 880
    draw.text((tx, 330), "ABYSS", font=font_abyss, fill=(235, 225, 255))
    draw.text((tx, 480), "SURGE", font=font_surge, fill=CYAN)

    tag = "CAZADORES DESPIERTOS · AETHERON"
    spaced = " ".join(list(tag))
    draw.text((tx + 4, 660), tag, font=font_tag, fill=(190, 185, 210))

    final.save(path, "PNG")


if __name__ == "__main__":
    import sys
    out_dir = sys.argv[1] if len(sys.argv) > 1 else "."
    make_icon(f"{out_dir}/abyss-surge-icon.png")
    make_banner(f"{out_dir}/abyss-surge-banner.png")
    print("done")
