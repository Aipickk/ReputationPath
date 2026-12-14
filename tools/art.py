# Dessine les textures de Reputation Path : fanion, bordure du fanion, sceau, logo.
import cairocffi as cairo, math, random
from PIL import Image
M = "/home/claude/ReputationPath/Media/"

def save_tga(surf, path, size=None):
    w, h = surf.get_width(), surf.get_height()
    img = Image.frombuffer("RGBA", (w, h), bytes(surf.get_data()), "raw", "BGRA", 0, 1)
    # cairo stocke en alpha prémultiplié : on le défait
    px = img.load()
    for yy in range(h):
        for xx in range(w):
            r, g, b, a = px[xx, yy]
            if 0 < a < 255:
                px[xx, yy] = (min(255, r * 255 // a), min(255, g * 255 // a), min(255, b * 255 // a), a)
    if size: img = img.resize(size, Image.LANCZOS)
    if path.endswith(".tga"):
        img.save(path, compression=None)
    else:
        img.save(path)
    return img

def pennant_path(c, w, h, m=2):
    tail = h * 0.30
    c.move_to(m, m); c.line_to(w - m, m); c.line_to(w - m, h - m)
    c.line_to(w / 2, h - m - tail); c.line_to(m, h - m); c.close_path()

W, H = 128, 64
s = cairo.ImageSurface(cairo.FORMAT_ARGB32, W, H); c = cairo.Context(s)
pennant_path(c, W, H)
g = cairo.LinearGradient(0, 0, 0, H); g.add_color_stop_rgba(0, 1, 1, 1, 1); g.add_color_stop_rgba(1, 0.78, 0.78, 0.78, 1)
c.set_source(g); c.fill()
# fil horizontal du tissu
c.set_source_rgba(0, 0, 0, 0.06)
for yy in range(4, H, 3):
    c.rectangle(0, yy, W, 1)
c.save(); pennant_path(c, W, H); c.clip(); c.fill(); c.restore()
save_tga(s, M + "Pennant.tga")

s = cairo.ImageSurface(cairo.FORMAT_ARGB32, W, H); c = cairo.Context(s)
pennant_path(c, W, H, 2.5); c.set_line_width(2); c.set_source_rgba(1, 1, 1, 1); c.stroke()
c.move_to(6, 7); c.line_to(W - 6, 7); c.set_line_width(1); c.set_source_rgba(1, 1, 1, 0.6); c.stroke()
save_tga(s, M + "PennantTrim.tga")

def seal(c, cx, cy, r, wax=(0.62, 0.11, 0.18), brass=(0.86, 0.69, 0.40), ivory=(0.95, 0.91, 0.82), plum=None):
    random.seed(7)
    # cire débordante
    c.new_path()
    n = 48
    for i in range(n + 1):
        a = 2 * math.pi * i / n
        rr = r * (1.0 + 0.045 * math.sin(a * 7) + 0.03 * random.random())
        x, yv = cx + rr * math.cos(a), cy + rr * math.sin(a)
        (c.move_to if i == 0 else c.line_to)(x, yv)
    c.close_path()
    g = cairo.RadialGradient(cx - r * 0.3, cy - r * 0.35, r * 0.1, cx, cy, r * 1.05)
    g.add_color_stop_rgb(0, wax[0] * 1.45, wax[1] * 1.6, wax[2] * 1.5); g.add_color_stop_rgb(1, wax[0] * 0.65, wax[1] * 0.6, wax[2] * 0.6)
    c.set_source(g); c.fill()
    # anneau de laiton
    c.arc(cx, cy, r * 0.80, 0, 2 * math.pi); c.set_line_width(r * 0.07); c.set_source_rgb(*brass); c.stroke()
    c.arc(cx, cy, r * 0.70, 0, 2 * math.pi); c.set_line_width(r * 0.02); c.set_source_rgba(*brass, 0.8); c.stroke()
    # trois fanions sur une hampe
    pole_x = cx - r * 0.30
    c.move_to(pole_x, cy - r * 0.50); c.line_to(pole_x, cy + r * 0.50)
    c.set_line_width(r * 0.05); c.set_source_rgb(*brass); c.stroke()
    c.arc(pole_x, cy - r * 0.53, r * 0.05, 0, 2 * math.pi); c.fill()
    for i, (w, col) in enumerate(((0.62, ivory), (0.50, brass), (0.40, ivory))):
        top = cy - r * 0.46 + i * r * 0.30
        hh = r * 0.22
        c.move_to(pole_x + r * 0.03, top); c.line_to(pole_x + r * w, top)
        c.line_to(pole_x + r * (w - 0.10), top + hh / 2); c.line_to(pole_x + r * w, top + hh)
        c.line_to(pole_x + r * 0.03, top + hh); c.close_path()
        c.set_source_rgb(*col); c.fill()

for name, size, alpha_bg in (("Logo", 256, False), ("Seal", 256, False)):
    s = cairo.ImageSurface(cairo.FORMAT_ARGB32, size, size); c = cairo.Context(s)
    seal(c, size / 2, size / 2, size * 0.44)
    save_tga(s, M + name + ".tga")

# logo 400 x 400 pour CurseForge et GitHub (fond prune)
s = cairo.ImageSurface(cairo.FORMAT_ARGB32, 400, 400); c = cairo.Context(s)
c.rectangle(0, 0, 400, 400); c.set_source_rgb(0.067, 0.039, 0.067); c.fill()
g = cairo.RadialGradient(200, 200, 20, 200, 200, 260); g.add_color_stop_rgba(0, 0.30, 0.15, 0.26, 0.9); g.add_color_stop_rgba(1, 0, 0, 0, 0)
c.set_source(g); c.paint()
seal(c, 200, 200, 165)
save_tga(s, "/home/claude/out/ReputationPath-logo-400.png")
print("ok")
