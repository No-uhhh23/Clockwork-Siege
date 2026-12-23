"""The HUD's small pictures: on/off switches, the captain's hearts, the bars over foes' heads.  python3 tools/ui/hud_art.py"""
import os
from PIL import Image, ImageDraw, ImageFilter

OUT = "assets/ui/hud/"
os.makedirs(OUT, exist_ok=True)


def svg(name, w, h, body):
    open(OUT + name + ".svg", "w").write(f'<svg xmlns="http://www.w3.org/2000/svg" width="{w}" height="{h}" viewBox="0 0 {w} {h}">{body}</svg>')


# ---- switches: a lacquer slot with a brass knob; on, the slot is lit jade
def switch(name, on, dim=1.0):
    x = 45 if on else 17
    bed = ("#1f8f74", "#5fe6c2") if on else ("#0e0a08", "#2b211b")
    svg(name, 62, 34, f'''<defs>
<linearGradient id="b" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="{bed[0]}"/><stop offset="1" stop-color="{bed[1]}"/></linearGradient>
<linearGradient id="r" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#f3d68e"/><stop offset="1" stop-color="#8a6a2c"/></linearGradient>
<radialGradient id="k" cx="0.38" cy="0.3" r="0.8"><stop offset="0" stop-color="{'#fffbe8' if on else '#d9ccb4'}"/><stop offset="0.5" stop-color="{'#f0cd78' if on else '#9a8b72'}"/><stop offset="1" stop-color="{'#9a6f22' if on else '#574b3b'}"/></radialGradient></defs>
<g opacity="{dim}"><rect x="2" y="3" width="58" height="28" rx="14" fill="url(#r)" opacity="{1 if on else .6}"/><rect x="4" y="5" width="54" height="24" rx="12" fill="url(#b)"/>
<circle cx="{x}" cy="18.5" r="11.5" fill="#000000" opacity=".45"/><circle cx="{x}" cy="17" r="11" fill="#3a2610"/><circle cx="{x}" cy="17" r="10" fill="url(#k)"/>
<circle cx="{x}" cy="17" r="4.2" fill="none" stroke="#5a3d14" stroke-width="1.4" opacity=".6"/></g>''')


switch("switch_on", True)
switch("switch_off", False)
switch("switch_on_dim", True, .45)
switch("switch_off_dim", False, .45)

# ---- hearts: a cut ruby in a gilt setting; lost, the empty setting
H = "M32 57C16 44 6 34 6 21.500C6 12 13 6 20.500 6C26 6 30 9 32 13.500C34 9 38 6 43.500 6C51 6 58 12 58 21.500C58 34 48 44 32 57Z"
I = "M32 51C18.500 40 11 31.500 11 21.700C11 14.800 15.800 10.800 20.800 10.800C26 10.800 30 14.500 32 20C34 14.500 38 10.800 43.200 10.800C48.200 10.800 53 14.800 53 21.700C53 31.500 45.500 40 32 51Z"
defs = '''<defs><linearGradient id="g" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#ffeab0"/><stop offset=".5" stop-color="#d9a040"/><stop offset="1" stop-color="#7a4e18"/></linearGradient>
<linearGradient id="r" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#ff5a5e"/><stop offset=".45" stop-color="#d4142e"/><stop offset="1" stop-color="#5e0418"/></linearGradient></defs>'''
rim = f'<path d="{H}" fill="#1a0f09" stroke="#1a0f09" stroke-width="5" stroke-linejoin="round"/><path d="{H}" fill="url(#g)"/>'
svg("heart_on", 64, 64, defs + rim + f'''<path d="{I}" fill="url(#r)"/>
<path d="M32 20L22 24L32 51Z" fill="#ff8a86" opacity=".32"/><path d="M32 20L42 24L32 51Z" fill="#3d0010" opacity=".3"/>
<path d="M22 24L11.300 24.500C12.500 33 20 41.500 32 51Z" fill="#7a0620" opacity=".35"/><path d="M42 24L52.700 24.500C51.500 33 44 41.500 32 51Z" fill="#2c000c" opacity=".38"/>
<path d="M20.800 10.800L22 24L32 20C30 14.500 26 10.800 20.800 10.800Z" fill="#ffd0c8" opacity=".5"/><path d="M43.200 10.800L42 24L32 20C34 14.500 38 10.800 43.200 10.800Z" fill="#ff9a94" opacity=".3"/>
<path d="M14 19C14.500 15.500 17 13.300 20 13.200" stroke="#ffffff" stroke-width="2.600" stroke-linecap="round" fill="none" opacity=".9"/>''')
svg("heart_off", 64, 64, defs + f'<g opacity=".8">{rim}<path d="{I}" fill="#170d0a"/><path d="M11 21.700C11 14.800 15.800 10.800 20.800 10.800C26 10.800 30 14.500 32 20C34 14.500 38 10.800 43.200 10.800C48.200 10.800 53 14.800 53 21.700C52 17 48 14 43.200 14.500C38 15 34.500 18.500 32 24.500C29.500 18.500 26 15 20.800 14.500C16 14 12 17 11 21.700Z" fill="#000000" opacity=".6"/></g>')

# ---- the bar over a foe: row 0 its frame, row 1 its filling (white, tinted by the game); 256 x 64, drawn 22-150 px wide
S = 4
W, R = 256, 32
im = Image.new("RGBA", (W * S, 2 * R * S))
d = ImageDraw.Draw(im)


def lens(y, x0, x1, h, tip, col):
    c = (y + R / 2) * S
    d.polygon([(x0 * S, c), ((x0 + tip) * S, c - h * S), ((x1 - tip) * S, c - h * S), (x1 * S, c), ((x1 - tip) * S, c + h * S), ((x0 + tip) * S, c + h * S)], fill=col)


lens(0, 3, 253, 13.5, 13.5, (16, 9, 6, 220))
lens(0, 6, 250, 11.5, 11.5, (214, 168, 84, 255))
lens(0, 9, 247, 9, 9, (24, 13, 10, 255))
lens(R, 10, 246, 8, 8, (255, 255, 255, 255))
im = im.resize((W, 2 * R), Image.LANCZOS)
px = im.load()
for y in range(R, 2 * R):   # the filling is lit from above
    t = (y - R - 8) / 16
    k = 1.0 if t < .35 else max(.45, 1.0 - (t - .35) * .8)
    for x in range(W):
        r, g, b, a = px[x, y]
        px[x, y] = (int(255 * k), int(255 * k), int(255 * k), a)
im.save(OUT + "foe_bar.png")
