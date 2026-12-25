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

def service(d):
    d.ellipse((3, 3, 20, 20), GOLD); d.rectangle((7, 8, 8, 10), INK); d.rectangle((15, 8, 16, 10), INK)
    d.arc((6, 6, 17, 17), 20, 160, INK, 2); d.rectangle((5, 12, 6, 13), "#f2914a"); d.rectangle((17, 12, 18, 13), "#f2914a")
    d.arc((4, 4, 19, 19), 200, 290, "#fff0b8")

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

def phone(d):
    d.rectangle((6, 2, 17, 21), D); d.rectangle((7, 4, 16, 18), "#1d3a4c"); d.rectangle((11, 19, 12, 20), L)
    d.line([(8, 16), (8, 12), (13, 12), (13, 8)], "#35e07c", 2); d.line((10, 4, 10, 18), "#3f6274"); d.line((7, 9, 16, 9), "#3f6274")
    d.ellipse((11, 5, 15, 9), RED); d.point((13, 7), W)

def eyes(d):
    d.polygon([(2, 2), (21, 2), (21, 14), (11, 14), (6, 19), (6, 14), (2, 14)], W)
    d.polygon([(11, 3), (16, 4), (16, 8), (11, 12), (7, 8), (7, 4)], BLUE); d.polygon([(11, 5), (12, 7), (14, 7), (12, 9), (13, 10), (11, 9), (10, 10), (10, 9), (9, 7), (11, 7)], GOLD)
    for x in (13, 16, 19): d.rectangle((x, 17, x + 1, 18), L)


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

# ---- bikes to hire
def wheels(d, a=(1, 13), b=(14, 13)):
    for x, y in (a, b):
        d.ellipse((x, y, x + 8, y + 8), "#2c2e36"); d.ellipse((x + 2, y + 2, x + 6, y + 6), L); d.rectangle((x + 4, y + 4, x + 4, y + 4), D)

def bike_song110(d):  # step-through scooter with a parcel box
    wheels(d); d.polygon([(4, 11), (13, 11), (14, 15), (17, 15), (18, 8), (20, 8), (20, 16), (12, 18), (5, 16)], RED)
    d.rectangle((6, 9, 13, 10), D); d.line((17, 6, 20, 6), D, 1); d.rectangle((19, 8, 21, 10), GOLD); d.rectangle((2, 3, 9, 8), GREEN); d.line((2, 5, 9, 5), "#7fe0a2")

def bike_dien(d):  # electric, with a bolt
    wheels(d); d.polygon([(4, 10), (12, 10), (13, 15), (17, 15), (17, 6), (20, 7), (20, 16), (12, 18), (4, 16)], BLUE)
    d.rectangle((5, 8, 12, 9), W); d.line((16, 5, 20, 5), D, 1); d.rectangle((19, 8, 21, 9), "#bfe0ea")
    d.polygon([(8, 1), (4, 6), (7, 6), (5, 9), (11, 4), (8, 4), (10, 1)], GOLD)

def bike_trau150(d):  # long and heavily loaded
    wheels(d); d.polygon([(4, 12), (11, 12), (13, 9), (18, 9), (20, 14), (12, 18), (5, 16)], "#4b4f5c"); d.polygon([(12, 9), (17, 8), (18, 12), (13, 12)], "#f08a3c")
    d.line((17, 5, 19, 9), D, 1); d.line((15, 5, 19, 5), D, 1); d.rectangle((20, 8, 21, 11), GOLD)
    d.rectangle((1, 6, 7, 11), WOOD); d.line((4, 6, 4, 11), "#9a6f3e"); d.rectangle((2, 1, 9, 5), "#dcb27c"); d.line((5, 1, 5, 5), "#9a6f3e")

# ---- people to hire
def face(d, skin=SKIN):
    d.rectangle((7, 7, 16, 15), skin); d.rectangle((9, 16, 14, 17), "#c98f66"); d.rectangle((9, 10, 9, 11), INK); d.rectangle((14, 10, 14, 11), INK); d.line((10, 14, 13, 14), "#a8513a")

def rider(d, helmet, dark, shirt):
    d.polygon([(3, 21), (5, 17), (18, 17), (20, 21)], shirt); face(d); d.rectangle((11, 18, 12, 21), W)
    d.pieslice((5, 1, 18, 15), 180, 360, helmet); d.rectangle((5, 8, 6, 12), helmet); d.rectangle((17, 8, 18, 12), helmet); d.rectangle((5, 7, 18, 8), dark); d.rectangle((8, 3, 10, 4), W)
    d.line((6, 13, 9, 16), D); d.line((17, 13, 14, 16), D)

def staff_rider_0(d): rider(d, GREEN, LEAF, GREEN)
def staff_rider_1(d): rider(d, RED, "#a83a30", "#4a8dff")
def staff_rider_2(d): rider(d, GOLD, "#c08a24", "#e2683a")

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
    for draw in (hands, reflex, service, stamina, engine, tires, tank, susp, box, frame, phone, eyes,
                 of_giangvo, of_longbien, of_phoco, of_caugiay, of_haiba, bike_song110, bike_dien, bike_trau150,
                 staff_rider_0, staff_rider_1, staff_rider_2, staff_dispatcher, staff_mechanic):
        im = Image.new("RGBA", (24, 24))
        d = ImageDraw.Draw(im)
        d.fontmode = "1"
        draw(d)
        outlined(im).save(OUT / f"{draw.__name__}.png")
