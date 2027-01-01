"""Draws the 24x24 icons for upgrades and for the company (offices, bikes, staff) into assets/icons. Run: python tools/make_icons.py
Shapes are drawn flat, then get a one-pixel dark outline so they read on any panel."""
from pathlib import Path
from PIL import Image, ImageDraw

OUT = Path(__file__).resolve().parent.parent / "assets" / "icons"
INK = (22, 24, 31, 255)
W, L, G, D = "#f4f0e4", "#c9ccd2", "#8d929e", "#4b4f5c"
RED, GOLD, GREEN, LEAF, BLUE, SKIN, WOOD = "#e2483a", "#ffd35c", "#2fbf62", "#1b8a44", "#4a8dff", "#e0a87e", "#c1935c"


def hands(d):
    d.rectangle((8, 3, 18, 11), WOOD); d.rectangle((12, 3, 14, 11), "#9a6f3e"); d.line((8, 3, 18, 3), "#dcb27c")
    d.polygon([(4, 14), (9, 12), (19, 13), (20, 15), (13, 16), (19, 17), (13, 20), (7, 20), (4, 18)], SKIN)
    d.rectangle((2, 13, 4, 20), GREEN)
    for y, x in ((4, 2), (7, 3), (10, 2)): d.line((x, y, x + 3, y), GOLD)

def reflex(d):
    d.pieslice((3, 3, 20, 21), 180, 360, GREEN); d.rectangle((3, 12, 20, 16), GREEN); d.rectangle((3, 15, 20, 17), LEAF)
    d.rectangle((9, 10, 20, 14), "#a9d3e6"); d.line((10, 11, 15, 11), W); d.rectangle((5, 6, 7, 8), "#7fe0a2")
    d.polygon([(5, 17), (9, 17), (7, 21)], D)

def stamina(d):
    d.ellipse((2, 4, 12, 14), RED); d.ellipse((11, 4, 21, 14), RED); d.polygon([(3, 11), (20, 11), (12, 21), (11, 21)], RED)
    d.rectangle((5, 6, 7, 8), "#ff9a8c"); d.line([(3, 12), (8, 12), (10, 8), (13, 16), (15, 12), (20, 12)], W, 1)

def engine(d):
    d.rectangle((5, 9, 17, 18), G); d.rectangle((7, 5, 15, 9), L)
    for x in (8, 11, 14): d.line((x, 5, x, 8), D)
    d.rectangle((17, 11, 20, 15), L); d.rectangle((2, 11, 5, 13), L); d.rectangle((10, 2, 12, 4), RED)
    d.polygon([(12, 9), (8, 14), (11, 14), (9, 19), (15, 12), (12, 12), (14, 9)], GOLD); d.rectangle((6, 19, 16, 20), D)

def tires(d):
    d.ellipse((2, 2, 21, 21), "#2c2e36"); d.ellipse((6, 6, 17, 17), L); d.ellipse((9, 9, 14, 14), D)
    for a in ((11, 6, 12, 9), (11, 14, 12, 17), (6, 11, 9, 12), (14, 11, 17, 12)): d.rectangle(a, G)
    for a in ((11, 2, 12, 3), (11, 20, 12, 21), (2, 11, 3, 12), (20, 11, 21, 12), (5, 5, 5, 5), (18, 5, 18, 5), (5, 18, 5, 18), (18, 18, 18, 18)): d.rectangle(a, G)
    d.rectangle((15, 5, 19, 10), RED); d.line((16, 6, 16, 9), "#ff9a8c")

def tank(d):
    d.rectangle((4, 6, 14, 20), RED); d.rectangle((6, 8, 12, 12), "#bfe0ea"); d.rectangle((3, 19, 15, 21), D); d.rectangle((5, 3, 13, 6), "#b8322a")
    d.line([(15, 10), (18, 10), (18, 17), (20, 17), (20, 8), (17, 5)], G, 1); d.polygon([(9, 13), (11, 16), (10, 18), (8, 18), (7, 16)], GOLD)

def susp(d):
    d.rectangle((10, 2, 13, 4), L); d.rectangle((11, 4, 12, 19), G); d.rectangle((9, 18, 14, 21), L)
    for i, y in enumerate(range(5, 17, 3)):
        d.line((6, y, 17, y + 2), GOLD, 2)
    d.rectangle((7, 4, 16, 4), D); d.rectangle((7, 18, 16, 18), D)

def box(d):
    d.polygon([(3, 8), (12, 4), (21, 8), (12, 12)], "#37cf70"); d.polygon([(3, 8), (12, 12), (12, 21), (3, 17)], GREEN); d.polygon([(21, 8), (12, 12), (12, 21), (21, 17)], LEAF)
    d.polygon([(5, 11), (10, 13), (10, 16), (5, 14)], W); d.line((12, 12, 12, 21), "#14703a")

def frame(d):
    c = BLUE
    d.ellipse((2, 13, 9, 20), None, G, 1); d.ellipse((14, 13, 21, 20), None, G, 1)
    d.line([(5, 16), (9, 8), (16, 8), (12, 16), (5, 16)], c, 2); d.line([(9, 8), (12, 16)], c, 2); d.line([(15, 5), (18, 16)], c, 2)
    d.line((14, 4, 18, 4), L, 1); d.rectangle((7, 5, 11, 6), D)

def strength(d):  # a barbell
    d.rectangle((2, 11, 21, 12), L)
    for x in (4, 17): d.rectangle((x, 5, x + 2, 18), RED)
    for x in (2, 20): d.rectangle((x, 8, x + 1, 15), D)
    d.line((4, 6, 4, 17), "#ff9a8c"); d.line((17, 6, 17, 17), "#ff9a8c")


def core(d):  # scales on a shield: balance, and what it saves you from
    d.polygon([(3, 4), (11, 1), (12, 1), (20, 4), (20, 12), (17, 18), (12, 22), (11, 22), (6, 18), (3, 12)], "#3f7fe8"); d.polygon([(12, 1), (20, 4), (20, 12), (17, 18), (12, 22)], "#2a5cb4")
    d.rectangle((11, 5, 12, 17), W); d.line((6, 7, 17, 7), W); d.rectangle((9, 17, 14, 18), W)
    for x in (6, 17): d.line((x, 8, x, 10), GOLD); d.rectangle((x - 2, 11, x + 2, 12), GOLD)

def calm(d):  # a contented face
    d.ellipse((3, 3, 20, 20), GOLD); d.arc((6, 8, 10, 12), 180, 360, INK, 1); d.arc((13, 8, 17, 12), 180, 360, INK, 1); d.arc((7, 9, 16, 17), 20, 160, INK, 2)
    d.rectangle((5, 13, 6, 14), "#ff9a8c"); d.rectangle((17, 13, 18, 14), "#ff9a8c")

def control(d):  # a rider's arrow that bends round a cone
    d.polygon([(12, 9), (13, 9), (18, 21), (7, 21)], "#f08a3c"); d.rectangle((10, 15, 15, 16), W); d.rectangle((5, 20, 20, 21), "#b85f20")
    d.arc((3, 3, 20, 20), 170, 350, GREEN, 3); d.polygon([(15, 9), (23, 9), (19, 15)], GREEN); d.rectangle((3, 11, 5, 16), GREEN)

def steer(d):  # a wide pair of handlebars
    d.line([(4, 13), (4, 7), (8, 6), (11, 10), (12, 10), (15, 6), (19, 7), (19, 13)], L, 2); d.rectangle((2, 12, 6, 18), "#7a4a2a"); d.rectangle((17, 12, 21, 18), "#7a4a2a"); d.rectangle((10, 9, 13, 20), D); d.rectangle((9, 9, 14, 12), GOLD)

def rest(d):  # the lotus seat
    d.ellipse((9, 1, 14, 6), SKIN); d.rectangle((9, 7, 14, 14), "#9a6fc0"); d.line([(8, 8), (4, 15)], "#9a6fc0", 2); d.line([(15, 8), (19, 15)], "#9a6fc0", 2)
    d.polygon([(2, 18), (8, 14), (15, 14), (21, 18), (15, 20), (8, 20)], D); d.rectangle((3, 15, 5, 16), SKIN); d.rectangle((18, 15, 20, 16), SKIN); d.line((2, 22, 21, 22), GREEN)


# ---- gear, by id in scripts/gear.gd
def gear_cap(d):
    d.pieslice((3, 5, 17, 21), 180, 360, BLUE); d.rectangle((3, 12, 17, 14), BLUE); d.rectangle((14, 13, 22, 15), "#2f62bd"); d.line((10, 5, 10, 13), "#2f62bd"); d.rectangle((9, 3, 11, 4), W)

def gear_mu_coi(d):
    d.pieslice((5, 4, 18, 22), 180, 360, "#7d8b50"); d.ellipse((1, 11, 22, 17), "#6d7a45"); d.line((5, 11, 18, 11), "#4f5a30"); d.rectangle((10, 7, 13, 10), RED); d.point((11, 8), GOLD); d.point((12, 9), GOLD)

def gear_beanie(d):
    d.pieslice((4, 5, 19, 24), 180, 360, "#a83a50"); d.rectangle((3, 14, 20, 18), "#e0d6c0"); d.ellipse((9, 1, 14, 6), "#e0d6c0")
    for x in range(5, 20, 3): d.line((x, 15, x, 17), "#b5a888")

def gear_visor(d):
    d.pieslice((3, 3, 20, 21), 180, 360, "#f0b429"); d.rectangle((3, 12, 20, 13), "#c98f16"); d.rectangle((9, 13, 21, 20), "#a9dcec"); d.line((11, 15, 11, 18), W); d.arc((6, 5, 17, 17), 200, 270, "#ffe08a", 1)

def gear_cat(d):
    d.polygon([(4, 9), (5, 1), (10, 6)], "#f08fb0"); d.polygon([(19, 9), (18, 1), (13, 6)], "#f08fb0"); d.pieslice((3, 4, 20, 22), 180, 360, "#f08fb0"); d.rectangle((3, 12, 20, 15), "#f08fb0")
    d.rectangle((3, 15, 20, 16), "#c9628a"); d.rectangle((7, 10, 8, 11), INK); d.rectangle((15, 10, 16, 11), INK); d.point((11, 12), W); d.point((12, 12), W); d.line([(5, 17), (9, 21), (14, 21), (18, 17)], D)

def gear_plastic(d):
    strap(d, "#e8518a"); d.rectangle((5, 6, 18, 17), "#ff8fb8"); d.rectangle((7, 8, 16, 15), W); d.line([(12, 9), (12, 12), (14, 12)], INK, 1)

def gear_leather(d):
    strap(d, "#8a5230")
    for y in (2, 20): d.point((11, y), "#4a2a16")
    d.ellipse((4, 4, 19, 19), L); d.ellipse((6, 6, 17, 17), W); d.line([(12, 8), (12, 12), (9, 13)], INK, 1)

def gear_dual(d):
    d.rectangle((10, 1, 20, 18), G); d.rectangle((12, 3, 19, 14), "#123324"); d.rectangle((3, 4, 14, 22), D); d.rectangle((4, 6, 13, 19), "#1d3a4c")
    d.rectangle((5, 8, 8, 11), GOLD); d.rectangle((9, 13, 12, 16), "#35e07c"); d.rectangle((8, 20, 9, 21), L)

def gear_tee(d):
    torso(d, W, L); d.arc((8, 0, 15, 6), 0, 180, L, 1); d.rectangle((9, 10, 14, 14), BLUE)

def gear_flag(d):
    torso(d, "#d4291f", "#a81d15"); d.polygon([(12, 7), (13, 10), (17, 10), (14, 13), (15, 17), (12, 14), (8, 17), (9, 13), (6, 10), (10, 10)], "#ffd22e")

def gear_football(d):
    torso(d, "#2f62c8", W)
    for x in (7, 11, 15): d.line((x, 4, x, 20), W, 1)
    d.rectangle((10, 9, 13, 15), "#2f62c8"); d.rectangle((11, 10, 12, 14), GOLD)

def gear_denim(d):
    torso(d, "#4a6a94", "#36506f"); d.polygon([(7, 3), (16, 3), (12, 7), (11, 7)], "#d9d2c0"); d.line((11, 7, 11, 21), "#36506f"); d.rectangle((7, 11, 9, 13), "#36506f"); d.rectangle((13, 11, 15, 13), "#36506f"); d.line((6, 20, 17, 20), "#c9a25a")

def gear_sun(d):
    torso(d, "#d98fb4", "#b86a92"); d.ellipse((6, 0, 17, 9), "#e8adc8"); d.ellipse((9, 2, 14, 7), "#5a3a4a"); d.line((11, 9, 11, 21), W)
    for y in (12, 16): d.line((7, y, 16, y), "#f4d3e2")

def gear_belt(d):
    d.rectangle((1, 8, 22, 15), "#8a5230"); d.rectangle((1, 8, 22, 9), "#b0703f"); d.rectangle((7, 5, 16, 18), "#6b3f22"); d.rectangle((9, 8, 14, 15), None, GOLD); d.line((11, 11, 17, 11), GOLD)

def gear_aodai(d):
    d.polygon([(9, 2), (14, 2), (15, 8), (14, 11), (18, 22), (5, 22), (9, 11), (8, 8)], "#c92a44"); d.line([(8, 4), (3, 13)], "#c92a44", 3); d.line([(15, 4), (20, 13)], "#c92a44", 3)
    d.rectangle((10, 1, 13, 3), GOLD); d.line((11, 14, 11, 22), "#8a1629"); d.point((9, 17), GOLD); d.point((14, 18), GOLD); d.point((13, 6), GOLD)

def gear_non_la(d):
    d.polygon([(11, 4), (12, 4), (22, 16), (1, 16)], "#ecd49a"); d.polygon([(12, 4), (22, 16), (13, 16)], "#d0b06c")
    for y, a, b in ((8, 8, 15), (11, 6, 17), (14, 3, 20)): d.line((a, y, b, y), "#b89250")
    d.line([(6, 17), (9, 21), (14, 21), (17, 17)], RED, 1)

def gear_helmet(d):
    d.pieslice((3, 4, 20, 22), 180, 360, BLUE); d.rectangle((3, 12, 20, 14), "#2f62bd"); d.rectangle((15, 14, 22, 15), "#2f62bd")
    d.arc((6, 6, 17, 18), 200, 270, "#a9c8ff", 1); d.line([(6, 15), (9, 20), (13, 20), (15, 15)], D)

def gear_fullface(d):
    d.ellipse((3, 2, 20, 20), RED); d.rectangle((5, 14, 20, 20), RED); d.polygon([(10, 8), (20, 8), (20, 13), (12, 13)], "#1d3a4c")
    d.line((12, 9, 17, 9), "#8fd8ee"); d.rectangle((14, 16, 19, 17), "#8f2a22"); d.arc((5, 4, 16, 16), 190, 260, "#ff9a8c", 1)

def gear_club(d):
    d.pieslice((3, 4, 20, 22), 180, 360, "#f07f2e"); d.rectangle((10, 4, 13, 12), W); d.rectangle((3, 12, 20, 14), D); d.rectangle((15, 14, 22, 15), D)
    d.arc((6, 6, 17, 18), 200, 250, "#ffc08a", 1); d.line([(6, 15), (9, 20), (13, 20), (15, 15)], D)

def strap(d, c):
    d.rectangle((8, 1, 15, 22), c)

def gear_sos(d):
    strap(d, "#f07f2e"); d.ellipse((4, 4, 19, 19), "#2c2e36"); d.ellipse((6, 6, 17, 17), RED); d.rectangle((11, 8, 12, 15), W); d.rectangle((8, 11, 15, 12), W)

def gear_sport(d):
    strap(d, "#f08a3c"); d.ellipse((4, 4, 19, 19), "#2c2e36"); d.ellipse((6, 6, 17, 17), "#10161f")
    d.line([(6, 12), (9, 12), (10, 9), (12, 15), (14, 12), (17, 12)], "#35e07c", 1)

def gear_gold(d):
    strap(d, "#c9962c")
    for y in (2, 5, 18, 21): d.line((8, y, 15, y), "#8d6415")
    d.ellipse((4, 4, 19, 19), GOLD); d.ellipse((6, 6, 17, 17), W); d.line([(12, 8), (12, 12), (15, 13)], INK, 1); d.point((8, 5), W)

def handset(d, body, screen):
    d.rectangle((6, 2, 17, 21), body); d.rectangle((7, 4, 16, 18), screen); d.rectangle((11, 19, 12, 20), L)

def gear_smart(d):
    handset(d, D, "#1d3a4c"); d.line([(8, 16), (8, 11), (15, 11), (15, 6)], RED, 2); d.line((11, 4, 11, 18), "#5fae6e")

def gear_pro(d):
    handset(d, "#2f3440", "#0d1a14"); d.rectangle((9, 4, 14, 16), "#4b4f5c") # a traffic light on the screen
    d.rectangle((11, 5, 12, 6), "#8a2f28"); d.rectangle((11, 8, 12, 9), "#8a7428"); d.rectangle((10, 11, 13, 15), "#46f08a")

def gear_rider(d):
    handset(d, GREEN, "#123324"); d.rectangle((8, 6, 15, 9), W); d.point((9, 10), W); d.rectangle((8, 12, 15, 15), "#6fe3a0"); d.point((14, 16), "#6fe3a0")
    d.arc((14, 0, 22, 8), 270, 360, GOLD, 1); d.arc((12, -2, 24, 10), 285, 345, GOLD, 1)

def gear_chef(d):
    d.ellipse((2, 2, 12, 13), W); d.ellipse((11, 2, 21, 13), W); d.ellipse((6, 1, 17, 12), W); d.rectangle((5, 9, 18, 20), W); d.rectangle((5, 16, 18, 20), L)
    for x in (9, 14): d.line((x, 9, x, 14), L)

def gear_bowl(d):
    d.pieslice((2, 0, 21, 21), 0, 180, W); d.rectangle((2, 9, 21, 11), "#e8c98a"); d.line((3, 13, 20, 13), "#3f6fb8"); d.rectangle((8, 20, 15, 21), L)
    d.rectangle((4, 7, 8, 9), "#a8553c"); d.rectangle((10, 8, 12, 9), "#4f9a3c"); d.rectangle((5, 10, 9, 10), W); d.line((13, 9, 18, 1), "#8a5230"); d.line((16, 9, 21, 2), "#8a5230")

def torso(d, c, sleeve):
    d.polygon([(7, 3), (16, 3), (22, 8), (20, 13), (17, 11), (17, 21), (6, 21), (6, 11), (3, 13), (1, 8)], c)
    d.line([(1, 8), (3, 13)], sleeve); d.line([(22, 8), (20, 13)], sleeve)

def gear_rubber(d):
    strap(d, "#2c2e36"); d.ellipse((4, 4, 19, 19), D); d.ellipse((6, 6, 17, 17), W); d.line([(12, 8), (12, 12), (15, 12)], INK, 1)
    for y in (2, 21): d.line((9, y, 14, y), G)

def gear_elastic(d):  # stretched, with a wavy strap
    d.polygon([(6, 1), (17, 1), (13, 6), (13, 17), (17, 22), (6, 22), (10, 17), (10, 6)], "#35c96f"); d.ellipse((1, 6, 22, 17), "#1b8a44"); d.ellipse((3, 8, 20, 15), W); d.line([(12, 9), (12, 12), (17, 12)], INK, 1)

def gear_snorkel(d):
    d.rectangle((18, 2, 20, 16), "#f0b429"); d.rectangle((18, 1, 20, 4), RED); d.line([(19, 16), (17, 20), (12, 20)], "#f0b429", 2)
    d.rounded_rectangle((2, 7, 16, 16), 3, D); d.rounded_rectangle((4, 9, 14, 14), 2, "#8fd8ee"); d.line((5, 12, 8, 9), W); d.rectangle((8, 13, 10, 16), D)

def gear_waders(d):
    d.line((8, 1, 9, 7), "#33492a", 2); d.line((15, 1, 14, 7), "#33492a", 2); d.rectangle((6, 6, 17, 12), "#5f8048"); d.rectangle((9, 8, 14, 11), "#4d6b3a")
    d.rectangle((6, 12, 10, 19), "#5f8048"); d.rectangle((13, 12, 17, 19), "#5f8048"); d.rectangle((3, 18, 10, 21), "#33492a"); d.rectangle((13, 18, 20, 21), "#33492a")

def gear_cloth(d):
    d.polygon([(4, 7), (12, 5), (19, 7), (19, 14), (12, 19), (4, 14)], "#7f9fd0"); d.line([(4, 7), (1, 9), (1, 12), (4, 14)], W); d.line([(19, 7), (22, 9), (22, 12), (19, 14)], W)
    for y in (9, 12, 15): d.line((6, y, 17, y), "#5f7fb4")

def gear_ninja(d):
    d.ellipse((4, 1, 19, 16), "#d9688f"); d.polygon([(4, 9), (19, 9), (21, 21), (2, 21)], "#d9688f"); d.rectangle((6, 6, 17, 9), SKIN); d.rectangle((8, 7, 9, 8), INK); d.rectangle((14, 7, 15, 8), INK)
    for x, y in ((7, 13), (13, 12), (17, 17), (10, 18), (5, 18)): d.rectangle((x - 1, y, x + 1, y), "#fbe3ea"); d.rectangle((x, y - 1, x, y + 1), "#fbe3ea")

def gear_carbon(d):
    d.polygon([(4, 7), (12, 4), (19, 7), (19, 15), (12, 20), (4, 15)], "#3a3d47"); d.line([(4, 7), (1, 6)], G); d.line([(19, 7), (22, 6)], G); d.line([(4, 15), (1, 16)], G); d.line([(19, 15), (22, 16)], G)
    d.line((12, 5, 12, 19), "#5b606c"); d.ellipse((13, 9, 18, 14), L); d.rectangle((15, 11, 16, 12), D)

def gear_gas(d):
    d.polygon([(8, 4), (15, 4), (18, 11), (15, 19), (8, 19), (5, 11)], G); d.polygon([(10, 6), (13, 6), (15, 11), (8, 11)], L); d.ellipse((1, 10, 8, 18), "#e06a9a"); d.ellipse((15, 10, 22, 18), "#e06a9a")
    d.ellipse((3, 12, 6, 16), "#b04a76"); d.ellipse((17, 12, 20, 16), "#b04a76"); d.rectangle((10, 14, 13, 17), D)

def sauna(d):  # somebody cross-legged, and hot air
    for x in (3, 12, 20): d.line([(x, 1), (x + 1, 3), (x - 1, 5), (x, 7)], "#ff9a4a")
    d.ellipse((9, 6, 14, 11), SKIN); d.rectangle((9, 11, 14, 17), RED); d.line([(9, 12), (5, 17)], SKIN, 2); d.line([(14, 12), (18, 17)], SKIN, 2)
    d.polygon([(3, 21), (8, 17), (15, 17), (20, 21)], "#4b5f8f")

def lungs(d):  # a swimmer
    d.ellipse((14, 7, 19, 12), SKIN); d.rectangle((14, 7, 19, 8), RED); d.line([(3, 13), (9, 10), (14, 12)], SKIN, 3); d.line([(9, 10), (13, 5), (18, 4)], SKIN, 2)
    for y, c in ((15, "#8fd8ee"), (18, "#4a8fd8"), (21, "#274f8a")):
        for x in range(1, 22, 6): d.line([(x, y), (x + 2, y - 1), (x + 4, y), (x + 5, y)], c, 2)

def cold(d):  # a snowflake
    for a, b in (((12, 2), (12, 21)), ((4, 7), (20, 16)), ((4, 16), (20, 7))): d.line([a, b], "#8fd8ee", 2)
    for x, y in ((9, 4), (14, 4), (9, 19), (14, 19), (4, 10), (19, 10), (4, 13), (19, 13)): d.rectangle((x, y, x + 1, y), "#e8f7fc")
    d.rectangle((11, 10, 13, 13), "#fbfdfc")

def gear_poncho(d):
    d.polygon([(8, 6), (15, 6), (22, 19), (1, 19)], "#5fb4e8"); d.polygon([(12, 6), (15, 6), (22, 19), (14, 19)], "#3f8fc4"); d.ellipse((7, 1, 16, 9), "#5fb4e8"); d.ellipse((9, 3, 14, 8), SKIN)
    for x in (3, 20): d.line((x, 2, x, 5), "#8fd8ee")

def gear_trada(d):
    torso(d, "#8a9a3c", "#6b7a2c"); d.rectangle((8, 7, 15, 18), W); d.rectangle((9, 10, 14, 17), "#d99a3c"); d.rectangle((10, 9, 11, 11), "#fbfdfc"); d.rectangle((13, 12, 14, 13), "#fbfdfc")

def gear_apron(d):
    torso(d, W, L); d.polygon([(9, 7), (14, 7), (17, 12), (17, 21), (6, 21), (6, 12)], "#a8322a"); d.line((8, 3, 9, 7), "#a8322a"); d.line((15, 3, 14, 7), "#a8322a"); d.rectangle((9, 14, 14, 18), "#c8564c"); d.line((6, 12, 17, 12), "#7a201a")

def gear_overalls(d):
    torso(d, "#e8dfc8", "#c9bfa4"); d.rectangle((6, 12, 17, 21), "#33557f"); d.rectangle((8, 8, 15, 12), "#33557f"); d.line((8, 3, 9, 8), "#33557f"); d.line((15, 3, 14, 8), "#33557f"); d.point((9, 9), GOLD); d.point((14, 9), GOLD); d.rectangle((9, 14, 14, 17), "#4a76ad"); d.line((13, 12, 13, 16), L)

def gear_retro(d):
    d.pieslice((3, 4, 20, 22), 180, 360, "#ead9ae"); d.rectangle((3, 12, 20, 15), "#ead9ae"); d.rectangle((10, 4, 13, 9), "#a8432f"); d.rectangle((3, 10, 20, 11), "#6b3f22"); d.rectangle((11, 9, 15, 13), "#8fd8ee"); d.rectangle((17, 9, 21, 13), "#8fd8ee"); d.line([(6, 16), (9, 20), (13, 20), (15, 16)], "#6b3f22")

def gear_racing(d):
    d.ellipse((4, 3, 20, 20), "#3a3f4c"); d.rectangle((6, 14, 20, 20), "#3a3f4c"); d.polygon([(1, 5), (9, 3), (9, 7), (4, 8)], "#f4d21f"); d.line((9, 3, 16, 3), "#f4d21f"); d.polygon([(11, 9), (21, 9), (21, 13), (13, 13)], "#e08a2e"); d.line((13, 10, 18, 10), "#ffd08a")
    for x, y in ((6, 14), (8, 16), (6, 18), (10, 14), (10, 18)): d.rectangle((x, y, x + 1, y + 1), W)

def gear_porter(d):
    d.ellipse((3, 6, 18, 16), "#8a6a44"); d.rectangle((3, 11, 18, 15), "#8a6a44"); d.rounded_rectangle((4, 3, 17, 7), 2, "#c23a2e"); d.rectangle((14, 14, 22, 16), "#6b5032"); d.line((4, 15, 17, 15), "#6b5032"); d.line((6, 4, 12, 4), "#e8705f")

def gear_stop(d):  # with a crown and a hand that sweeps
    d.rectangle((10, 1, 13, 4), G); d.line((18, 4, 20, 6), G, 2); d.ellipse((3, 4, 20, 21), L); d.ellipse((5, 6, 18, 19), W); d.pieslice((6, 7, 17, 18), 270, 360, GREEN); d.line((12, 8, 12, 13), RED); d.line((12, 13, 15, 13), RED)

def gear_mechanic(d):
    strap(d, "#33557f"); d.ellipse((4, 4, 19, 19), G); d.ellipse((6, 6, 17, 17), "#1c2433"); d.line([(9, 15), (13, 11)], L, 2); d.rectangle((13, 8, 14, 10), L); d.rectangle((15, 10, 16, 11), L); d.point((8, 16), L)

def gear_thermos(d):
    strap(d, "#b5462f"); d.ellipse((4, 4, 19, 19), "#7a2c1c"); d.ellipse((6, 6, 17, 17), "#f4e6c8"); d.rectangle((8, 11, 13, 15), "#8a5230"); d.rectangle((14, 12, 15, 14), "#8a5230"); d.line((9, 8, 9, 9), G); d.line((12, 7, 12, 9), G)

def gear_health(d):
    handset(d, W, "#2a1c26"); d.polygon([(8, 9), (9, 8), (11, 8), (12, 9), (13, 8), (14, 8), (15, 9), (15, 11), (12, 14), (11, 14), (8, 11)], "#f0708a"); d.line((8, 16, 15, 16), "#f0708a")

def gear_eco(d):
    handset(d, "#8a6238", "#1b2616"); d.polygon([(8, 14), (8, 9), (12, 6), (15, 6), (15, 10), (12, 14)], "#8fc25a"); d.line([(8, 16), (14, 7)], "#4f8a34", 1)

def gear_depot(d):
    handset(d, "#f2b51f", "#26211a"); d.rectangle((8, 8, 15, 15), WOOD); d.rectangle((11, 8, 12, 11), "#8a6236"); d.line((8, 8, 15, 8), "#e0b985")
    for y in (4, 8, 12, 16): d.rectangle((6, y, 6, y + 1), D); d.rectangle((17, y, 17, y + 1), D)

def gear_foodie(d):
    handset(d, "#c23a2e", "#2e1a15"); d.pieslice((8, 6, 15, 16), 0, 180, W); d.rectangle((8, 10, 15, 11), "#e8c98a"); d.line((12, 9, 14, 5), "#e0b070"); d.line((14, 9, 16, 5), "#e0b070")

def gear_vest(d):
    torso(d, "#f07f2e", "#c85f18"); d.rectangle((7, 9, 16, 10), W); d.rectangle((7, 15, 16, 16), W); d.line((11, 4, 11, 21), "#c85f18")

def gear_armour(d):
    torso(d, "#2c2e36", RED); d.rectangle((3, 7, 6, 10), RED); d.rectangle((17, 7, 20, 10), RED); d.rectangle((8, 7, 15, 12), D); d.line((11, 4, 11, 20), L); d.rectangle((8, 15, 15, 18), D)

def gear_suit(d):
    torso(d, "#33405f", "#222b42"); d.polygon([(8, 3), (15, 3), (12, 13), (11, 13)], W); d.polygon([(11, 4), (12, 4), (13, 10), (11, 12), (10, 10)], RED); d.point((9, 16), GOLD); d.point((14, 16), GOLD)


# ---- the company: offices, by id in company.gd
def windows(d, xs, ys, col="#bfe0ea", w=1, h=1):
    for y in ys:
        for x in xs: d.rectangle((x, y, x + w, y + h), col)

def of_giangvo(d):  # one room at street level, under a flat
    d.rectangle((3, 4, 20, 21), "#d9c9a0"); d.rectangle((3, 4, 20, 5), "#efe3c2"); windows(d, (5, 10, 16), (7,), "#7fa9bd", 2, 2)
    for i in range(6): d.rectangle((2 + i * 3 + (i > 0), 12, 5 + i * 3, 14), RED if i % 2 == 0 else W)
    d.rectangle((5, 16, 12, 19), "#bfe0ea"); d.rectangle((15, 16, 18, 21), WOOD); d.point((17, 19), GOLD)

def of_longbien(d):  # workshop under tin
    d.polygon([(1, 11), (11, 4), (22, 11)], "#4f7fb8"); d.line((3, 10, 11, 5), "#7fa9d8"); d.rectangle((2, 11, 21, 21), "#b9c4c9")
    d.rectangle((8, 13, 15, 21), D)
    for y in (14, 16, 18, 20): d.line((8, y, 15, y), G)
    windows(d, (3, 18), (13,), "#ffe9a8", 2, 2); d.rectangle((17, 3, 18, 6), G)

def of_phoco(d):  # narrow tube house
    d.rectangle((7, 6, 16, 21), "#e3b04b"); d.polygon([(5, 6), (11, 1), (12, 1), (18, 6)], "#a8513a"); windows(d, (9, 13), (8, 12), "#2f8a55", 1, 2)
    d.line((6, 15, 17, 15), W); d.line((6, 11, 17, 11), W); d.rectangle((8, 17, 15, 21), WOOD); d.rectangle((11, 17, 12, 21), "#7a4e2c")
    d.rectangle((5, 17, 6, 18), RED); d.rectangle((17, 17, 18, 18), RED)

def of_caugiay(d):  # office block
    d.rectangle((4, 3, 19, 21), "#cfd8df"); d.rectangle((4, 3, 7, 21), "#a9b6c0"); windows(d, (9, 13, 16), (5, 8, 11, 14), BLUE, 2, 1); windows(d, (5,), (5, 8, 11, 14), "#7fb0ff", 1, 1)
    d.rectangle((10, 18, 14, 21), D); d.rectangle((8, 17, 16, 17), RED); d.rectangle((14, 1, 15, 2), G)

def of_haiba(d):  # glass tower with a sign on top
    d.rectangle((7, 5, 17, 21), "#5f93b8"); d.rectangle((7, 5, 9, 21), "#86b6d6")
    for y in range(7, 19, 2): d.line((7, y, 17, y), "#3d6a8c")
    d.rectangle((5, 1, 19, 4), GOLD); d.line((7, 2, 17, 2), "#fff0b8"); d.rectangle((10, 18, 14, 21), W); d.rectangle((3, 19, 6, 21), LEAF); d.rectangle((18, 19, 21, 21), LEAF)

# ---- what the riders of a company bring along
def wheels(d, a=(1, 13), b=(14, 13)):
    for x, y in (a, b):
        d.ellipse((x, y, x + 8, y + 8), "#2c2e36"); d.ellipse((x + 2, y + 2, x + 6, y + 6), L); d.rectangle((x + 4, y + 4, x + 4, y + 4), D)

def scooter(d, c, seat=D):
    wheels(d); d.polygon([(4, 11), (13, 11), (14, 15), (17, 15), (18, 8), (20, 8), (20, 16), (12, 18), (5, 16)], c)
    d.rectangle((6, 9, 13, 10), seat); d.line((17, 6, 20, 6), D, 1); d.rectangle((19, 8, 21, 10), GOLD)

def ride_bicycle(d):
    for x in (1, 13): d.ellipse((x, 11, x + 9, 20), None, D, 1); d.rectangle((x + 4, 15, x + 5, 16), G)
    d.line([(6, 15), (9, 8), (16, 8), (11, 15), (6, 15)], LEAF); d.line([(9, 8), (11, 15)], LEAF); d.line([(15, 5), (18, 15)], LEAF); d.line((14, 5, 18, 5), D); d.line((7, 7, 11, 7), D)
    d.rectangle((17, 6, 21, 9), WOOD)

def ride_co50(d):  # grandad's moped, a basket in front
    scooter(d, "#6fa8a0", "#7a4a2a"); d.rectangle((18, 5, 22, 9), WOOD); d.line((18, 7, 22, 7), "#9a6f3e")

def ride_song110(d):
    scooter(d, RED); d.rectangle((2, 3, 9, 8), GREEN); d.line((2, 5, 9, 5), "#7fe0a2")

def ride_ebike(d):
    ride_bicycle(d); d.rectangle((8, 10, 12, 13), D); d.polygon([(6, 1), (3, 5), (5, 5), (4, 8), (9, 4), (6, 4), (8, 1)], GOLD)

def ride_dien(d):  # electric, with a bolt
    wheels(d); d.polygon([(4, 10), (12, 10), (13, 15), (17, 15), (17, 6), (20, 7), (20, 16), (12, 18), (4, 16)], BLUE)
    d.rectangle((5, 8, 12, 9), W); d.line((16, 5, 20, 5), D, 1); d.rectangle((19, 8, 21, 9), "#bfe0ea")
    d.polygon([(8, 1), (4, 6), (7, 6), (5, 9), (11, 4), (8, 4), (10, 1)], GOLD)

def ride_lua125(d):  # round and pale, with a big soft seat
    wheels(d); d.pieslice((2, 8, 14, 20), 180, 360, "#f0dfc4"); d.polygon([(2, 14), (14, 14), (17, 15), (17, 7), (20, 7), (20, 16), (12, 18), (4, 17)], "#f0dfc4")
    d.rectangle((4, 7, 13, 9), "#8a4a3a"); d.line((16, 5, 20, 5), D, 1); d.ellipse((18, 7, 21, 10), GOLD)

def ride_tour(d):  # a windscreen, a backrest and a case
    wheels(d); d.polygon([(3, 12), (10, 12), (13, 9), (19, 9), (21, 14), (12, 18), (5, 17)], "#2f5fa8"); d.rectangle((4, 10, 12, 11), D); d.rectangle((3, 7, 4, 11), D)
    d.line([(17, 9), (20, 3)], "#bfe0ea", 2); d.rectangle((1, 6, 2, 12), "#24477c"); d.rectangle((20, 10, 21, 12), GOLD)

def ride_gio155(d):
    wheels(d); d.polygon([(2, 8), (8, 11), (12, 8), (18, 7), (21, 12), (14, 17), (7, 16)], "#2f3340"); d.polygon([(12, 8), (18, 7), (20, 11), (13, 13)], "#35c6a8"); d.line((15, 5, 18, 7), D); d.rectangle((20, 9, 21, 10), W)

def ride_racer(d):  # all fairing, with a number on it
    wheels(d); d.polygon([(1, 6), (7, 10), (11, 7), (17, 5), (21, 9), (20, 15), (13, 18), (7, 15)], RED); d.polygon([(15, 5), (18, 5), (20, 8), (16, 8)], "#bfe0ea")
    d.rectangle((12, 10, 16, 15), W); d.line((14, 11, 14, 14), INK); d.line((1, 5, 6, 8), GOLD)

def ride_trau150(d):  # long and heavily loaded
    wheels(d); d.polygon([(4, 12), (11, 12), (13, 9), (18, 9), (20, 14), (12, 18), (5, 16)], "#4b4f5c"); d.polygon([(12, 9), (17, 8), (18, 12), (13, 12)], "#f08a3c")
    d.line((17, 5, 19, 9), D, 1); d.line((15, 5, 19, 5), D, 1); d.rectangle((20, 8, 21, 11), GOLD)
    d.rectangle((1, 6, 7, 11), WOOD); d.line((4, 6, 4, 11), "#9a6f3e"); d.rectangle((2, 1, 9, 5), "#dcb27c"); d.line((5, 1, 5, 5), "#9a6f3e")

def ride_sidecar(d):  # from the front: the bike and the boat beside it
    d.rectangle((4, 9, 8, 20), "#2c2e36"); d.rectangle((3, 6, 9, 13), "#5f7046"); d.line((0, 6, 12, 6), D); d.ellipse((4, 7, 8, 11), GOLD)
    d.polygon([(11, 10), (22, 10), (21, 17), (13, 17)], "#5f7046"); d.line((11, 10, 22, 10), "#8a9c68"); d.rectangle((18, 16, 21, 21), "#2c2e36"); d.rectangle((13, 5, 19, 9), WOOD); d.line((16, 5, 16, 9), "#9a6f3e"); d.line((9, 14, 13, 14), G)

def ride_cargo(d):  # a flat bed on two wheels in front, the saddle behind
    d.ellipse((1, 13, 8, 20), "#2c2e36"); d.rectangle((4, 16, 5, 17), L); d.ellipse((13, 13, 20, 20), "#2c2e36"); d.rectangle((16, 16, 17, 17), L)
    d.rectangle((9, 13, 22, 14), BLUE); d.line([(5, 16), (6, 9), (10, 14)], BLUE); d.line((4, 8, 8, 8), D); d.line((9, 6, 9, 13), D)
    d.rectangle((11, 7, 16, 12), WOOD); d.rectangle((17, 5, 22, 12), "#dcb27c"); d.rectangle((12, 2, 16, 6), "#dcb27c"); d.line((19, 5, 19, 12), "#9a6f3e")

# ---- people to hire
def face(d, skin=SKIN):
    d.rectangle((7, 7, 16, 15), skin); d.rectangle((9, 16, 14, 17), "#c98f66"); d.rectangle((9, 10, 9, 11), INK); d.rectangle((14, 10, 14, 11), INK); d.line((10, 14, 13, 14), "#a8513a")

def staff_dispatcher(d):  # headset and a board of routes
    d.polygon([(3, 21), (5, 17), (18, 17), (20, 21)], BLUE); d.rectangle((5, 3, 18, 14), "#2c2430"); face(d); d.rectangle((7, 5, 16, 7), "#2c2430")
    d.arc((4, 1, 19, 16), 180, 360, L, 1); d.rectangle((3, 8, 5, 12), D); d.rectangle((18, 8, 20, 12), D); d.line([(4, 13), (6, 15), (9, 15)], D); d.rectangle((9, 15, 10, 15), RED)

def staff_mechanic(d):  # cap, smudge and spanner
    d.polygon([(3, 21), (5, 17), (18, 17), (20, 21)], "#33557f"); d.rectangle((8, 17, 9, 21), "#4a76ad"); face(d); d.pieslice((6, 2, 17, 13), 180, 360, "#33557f"); d.rectangle((6, 7, 20, 8), "#26405f")
    d.rectangle((14, 13, 16, 13), D); d.line((19, 12, 19, 20), L, 2); d.rectangle((17, 10, 18, 13), L); d.rectangle((20, 10, 21, 13), L)


def outlined(im):
    out = Image.new("RGBA", im.size)
    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        shade = Image.new("RGBA", im.size)
        shade.paste(Image.new("RGBA", im.size, INK), (dx, dy), im.getchannel("A"))
        out.alpha_composite(shade)
    out.alpha_composite(im)
    return out


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    for draw in (hands, reflex, strength, stamina, core, calm, control, rest, engine, steer, tires, tank, susp, box, frame,
                 gear_non_la, gear_helmet, gear_fullface, gear_sport, gear_gold, gear_smart, gear_pro, gear_rider, gear_poncho, gear_club, gear_sos, gear_vest, gear_armour, gear_suit,
                 gear_cap, gear_mu_coi, gear_beanie, gear_visor, gear_cat, gear_plastic, gear_leather, gear_rubber, gear_elastic, gear_snorkel, gear_waders, gear_dual,
                 gear_tee, gear_flag, gear_football, gear_denim, gear_sun, gear_belt, gear_aodai, gear_chef, gear_bowl, gear_trada, gear_apron,
                 gear_overalls, gear_retro, gear_racing, gear_porter, gear_stop, gear_mechanic, gear_thermos, gear_health, gear_eco, gear_depot, gear_foodie, gear_cloth, gear_ninja, gear_carbon, gear_gas, sauna, lungs, cold,
                 of_giangvo, of_longbien, of_phoco, of_caugiay, of_haiba, ride_bicycle, ride_co50, ride_song110, ride_ebike, ride_dien, ride_lua125, ride_tour, ride_gio155, ride_racer, ride_trau150, ride_sidecar, ride_cargo,
                 staff_dispatcher, staff_mechanic):
        im = Image.new("RGBA", (24, 24))
        d = ImageDraw.Draw(im)
        d.fontmode = "1"
        draw(d)
        outlined(im).save(OUT / f"{draw.__name__}.png")
