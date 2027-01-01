"""Shapes the Tam Đảo mountains and writes data/tam_dao.json, which scripts/tam_dao.gd reads.

    python tools/make_tam_dao.py [preview.png]

Everything here is north of FOOT: the valley between two ridges, QL2B winding up it, the old track,
the town in the hollow at its head and the river from Thác Bạc, which runs on to the Red River.
Heights are in metres, on a grid of CELL metres, stored in steps of 2 cm."""
import base64, json, math, struct, sys, zlib

CELL = 4
FOOT = -1330
X0, X1, Y0, Y1 = -900, 1040, -3002, FOOT        # Y1 is the foot of the hills
NX, NY = (X1 - X0) // CELL + 1, (Y1 - Y0) // CELL + 1
TOP = 150.0                                     # how high the town lies
MAP = (-672, -2700, 812, FOOT)                  # what the map shows of it


def traced(p):  # a spot on the user's map of the real road, in game metres
    return ((p[0] - 470) * .95, -1330 - (1555 - p[1]) * .85)


TRACE = [(655, 1462), (632, 1480), (618, 1446), (545, 1456), (510, 1420), (493, 1383), (525, 1391), (583, 1375), (586, 1310), (530, 1278), (455, 1278),
         (421, 1240), (424, 1214), (400, 1246), (366, 1246), (392, 1212), (372, 1180), (396, 1145), (380, 1134), (415, 1100), (442, 1070), (426, 985),
         (442, 930), (463, 880), (448, 860), (474, 805), (538, 790), (528, 740), (545, 718), (493, 705), (509, 650), (505, 612)]
TX, TY = traced((540, 500))                     # the middle of the town
MAIN = [(-4, -1182), (4, -1250), (60, -1300), (165, -1335)] + [traced(p) for p in TRACE]
LOOP = [(TX - 85, TY + 75), (TX - 10, TY + 45), (TX + 85, TY + 20), (TX + 95, TY - 60), (TX + 10, TY - 90), (TX - 75, TY - 40), (TX - 85, TY + 75)]
FALL = (TX - 138, TY + 30)                      # the pool under Thác Bạc
PEAKS = [(70, -2600, 360, 190), (-240, -2520, 390, 190), (390, -2480, 345, 180), (-430, -2270, 300, 160), (560, -2250, 290, 160), (-380, -2030, 250, 140),
         (430, -2030, 240, 140), (-420, -1800, 200, 130), (400, -1800, 190, 125), (-370, -1580, 140, 115), (390, -1560, 135, 115), (-620, -2480, 290, 170),
         (700, -2560, 270, 170), (-620, -1950, 180, 140), (660, -1950, 190, 140), (-620, -1650, 130, 120), (640, -1680, 130, 120), (240, -2720, 310, 160), (-90, -2740, 320, 160)]
MIDDLE = [(-1290, 40), (-1400, 95), (-1600, 10), (-1800, -55), (-1950, -20), (-2150, 25), (-2300, 50), (-3010, 60)]


def clamp(v, a=0.0, b=1.0): return max(a, min(b, v))
def ease(a, b, v):
    t = clamp((v - a) / (b - a)); return t * t * (3 - 2 * t)


def spline(p, step=1.0):
    q = [p[0]] + p + [p[-1]]; out = []
    for i in range(1, len(q) - 2):
        a, b, c, e = q[i - 1:i + 3]; n = max(2, int(math.dist(b, c) / step))
        for j in range(n):
            t = j / n
            out.append(tuple(.5 * (2 * b[z] + (c[z] - a[z]) * t + (2 * a[z] - 5 * b[z] + 4 * c[z] - e[z]) * t * t + (3 * b[z] - a[z] - 3 * c[z] + e[z]) * t ** 3) for z in (0, 1)))
    return out + [p[-1]]


def even(p, step):  # the same line with its points that far apart
    L = [0.0]
    for a, b in zip(p, p[1:]): L.append(L[-1] + math.dist(a, b))
    n = max(1, round(L[-1] / step)); out = []; k = 0
    for i in range(n + 1):
        s = L[-1] * i / n
        while k < len(p) - 2 and L[k + 1] < s: k += 1
        t = clamp((s - L[k]) / max(1e-6, L[k + 1] - L[k])); out.append((p[k][0] + (p[k + 1][0] - p[k][0]) * t, p[k][1] + (p[k + 1][1] - p[k][1]) * t))
    return out


def soft(p, wide):  # rounds off what is too tight to ride
    out = []
    for i in range(len(p)):
        r = min(wide, i, len(p) - 1 - i); w = [math.cos(math.pi * .5 * j / (r + 1)) ** 2 for j in range(-r, r + 1)]; s = sum(w)
        out.append(tuple(sum(w[j + r] * p[i + j][z] for j in range(-r, r + 1)) / s for z in (0, 1)))
    return out


def rnd(i, j):
    n = (i * 374761393 + j * 668265263) & 0xffffffff; n = ((n ^ (n >> 13)) * 1274126177) & 0xffffffff; return ((n ^ (n >> 16)) & 0xffff) / 65535


def rough(x, y, size):  # -1 to 1, smooth
    out = 0.0; much = 1.0
    for k in range(3):
        u, v = x / size + k * 17.3, y / size - k * 9.1; i, j = math.floor(u), math.floor(v); a, b = ease(0, 1, u - i), ease(0, 1, v - j)
        out += much * ((rnd(i, j) * (1 - a) + rnd(i + 1, j) * a) * (1 - b) + (rnd(i, j + 1) * (1 - a) + rnd(i + 1, j + 1) * a) * b - .5); much *= .5; size *= .5
    return out * 1.14


def relaxed(p, step, most):  # evenly spaced, and no corner sharper than that many degrees
    p = even(p, step)
    for turn in range(400):
        bad = False; q = list(p)
        for i in range(1, len(p) - 1):
            a, b, c = p[i - 1:i + 2]; t = abs(math.degrees(math.atan2(b[1] - a[1], b[0] - a[0]) - math.atan2(c[1] - b[1], c[0] - b[0]))); t = min(t, 360 - t)
            if t > most or math.dist(a, b) < step * .8:
                bad = True
                for k, w in ((-1, .12), (0, .2), (1, .12)):
                    if 0 < i + k < len(p) - 1: q[i + k] = tuple(q[i + k][z] + ((a[z] + c[z]) / 2 - b[z]) * (w if k == 0 else -w * .8) for z in (0, 1))
        p = even(q, step) if turn % 4 == 3 else q
        if not bad: break
    return p


def level(x, y): return TOP + 2.0 + .035 * (TY + 75 - y)  # the hollow the town lies in rises a little to the north


def main():
    line = soft(even(spline(MAIN), 1.0), 9)
    nodes = relaxed(line, 18.0, 62)
    rim = next(i for i, p in enumerate(nodes) if p[1] < FOOT - 8 and p[0] > 60)  # long pieces through the village, with room for a warehouse
    nodes = [nodes[i] for i in range(len(nodes)) if i in (0, 4) or i > 4 and (i >= rim - 1 or (i - 4) % 2 == 0)]
    flat = next(i for i, p in enumerate(nodes) if p[1] < FOOT - 8 and p[0] > 60)
    run = [0.0]
    for a, b in zip(nodes, nodes[1:]): run.append(run[-1] + math.dist(a, b))
    end = level(*nodes[-1])

    def climb(s):
        t = clamp((s - run[flat]) / (run[-1] - run[flat])); return end * (t + .018 * math.sin(t * 19)) if 0 < t < 1 else end * t
    roads = [['Quốc lộ 2B', 1, nodes, [climb(s) for s in run], 4.6]]
    # the town
    ring = even(soft(spline(LOOP), 8), 24.0); ring[-1] = ring[0]
    gate = min(range(len(ring)), key=lambda i: math.dist(ring[i], LOOP[0]))
    ring = ring[gate:-1] + ring[:gate + 1] if gate else ring
    link = even([nodes[-1], ring[0]], 22.0)
    add = lambda name, kind, pts, hs, half: roads.append([name, kind, pts, hs, half])
    add('Quốc lộ 2B', 1, link, [end + (level(*ring[0]) - end) * i / (len(link) - 1) for i in range(len(link))], 4.6)
    add('Phố Tam Đảo', 1, ring, [level(*p) for p in ring], 4.6)
    near = lambda q: min(ring, key=lambda p: math.dist(p, q))
    a, b = near(LOOP[1]), near(LOOP[4]); cross = even(soft(spline([a, (TX + 2, TY - 20), b]), 6), 22.0); cross[0] = a; cross[-1] = b
    add('Phố Nhà Thờ', 1, cross, [level(*p) for p in cross], 4.6)
    a = near(LOOP[3]); mast = even(soft(spline([a, (TX + 138, TY - 78), (TX + 168, TY - 118), (TX + 140, TY - 160), (TX + 176, TY - 196)]), 6), 17.0); mast[0] = a
    L = len(mast) - 1; add('Dốc Tháp Truyền Hình', 0, mast, [level(*a) + 34.0 * ease(0, 1, i / L) ** .9 for i in range(L + 1)], 2.1)
    a = near((TX - 82, TY + 20)); steps = even(soft(spline([a, (TX - 102, TY + 34), (TX - 120, TY + 46)]), 4), 15.0); steps[0] = a
    L = len(steps) - 1; add('Đường Thác Bạc', 0, steps, [level(*a) - 7.0 * i / L for i in range(L + 1)], 2.1)
    # the old track, on the other side of the water
    lo = min(range(len(nodes)), key=lambda i: math.dist(nodes[i], traced((366, 1246)))); hi = min(range(len(nodes)), key=lambda i: math.dist(nodes[i], traced((493, 705))))
    track = even(soft(spline([nodes[lo], (-150, -1640), (-165, -1750), (-130, -1830), (-160, -1930), (-110, -2040), nodes[hi]]), 9), 20.0)
    L = len(track) - 1; t0, t1 = climb(run[lo]), climb(run[hi])
    add('Đường cũ Tam Đảo', 0, track, [t0 + (t1 - t0) * (i / L) + 2.5 * math.sin(i / L * math.pi * 5) * math.sin(math.pi * i / L) for i in range(L + 1)], 2.1)

    # level ground beside the road: the lookout halfway up, and Cầu Mây just below the town
    yards = []
    for spot in (traced((442, 930)), traced((545, 718))):
        i = min(range(2, len(nodes) - 2), key=lambda i: math.dist(nodes[i], spot)); a, b = nodes[i - 1], nodes[i + 1]; L = math.dist(a, b); dx, dy = (b[0] - a[0]) / L, (b[1] - a[1]) / L
        sx, sy = (-dy, dx) if -dy < 0 else (dy, -dx); c = (nodes[i][0] + sx * 11.5, nodes[i][1] + sy * 11.5); z = climb(run[i])
        yards.append([c[0], c[1], 8.0, sx, sy]); add('', 0, [(c[0] - dx * 2, c[1] - dy * 2), (c[0] + dx * 2, c[1] + dy * 2)], [z, z], 8.0)

    # how high the bottom of the valley lies: under the road, going north
    low = {}
    for p, z in zip(nodes, roads[0][3]): low.setdefault(round(p[1] / 40), []).append(z)
    keys = sorted(low, reverse=True); prof = []; top = 0.0
    for k in keys: top = max(top, sum(low[k]) / len(low[k])); prof.append((k * 40.0, top))

    def floor(y):
        if y >= FOOT - 15: return 0.0
        if y <= prof[-1][0]: return prof[-1][1]
        for (a, u), (b, v) in zip(prof, prof[1:]):
            if y >= b: return u + (v - u) * clamp((a - y) / (a - b))
        return prof[-1][1]

    def middle(y):
        for (a, u), (b, v) in zip(MIDDLE, MIDDLE[1:]):
            if y >= b: return u + (v - u) * ease(0, 1, (a - y) / (a - b))
        return MIDDLE[-1][1]

    def base(x, y):
        up = clamp((FOOT - y) / 860); f = floor(y) - 4.0 * ease(FOOT - 30, FOOT - 130, y); g = ease(FOOT, FOOT - 110, y); off = abs(x - middle(y))
        f = max(0.0, f); side = 1 if x > middle(y) else 3
        n = rough(x, y, 150); wild = ease(55, 150, off) * g
        v = f + ease(75, 320, off) * (34 + 50 * up) * g * (1 + .2 * math.sin(y / 95 + side)) + wild * n * (16 + 26 * up)
        hollow = math.hypot((x - TX) * .95, y - (TY - 5))
        for px, py, ht, w in PEAKS:
            r = math.hypot(x - px, y - py)
            if r > w * 2.4: continue
            an = math.atan2(y - py, x - px); ri = 1 + .13 * math.sin(an * 3 + px) + .28 * n
            m = f * .6 + (ht - f * .6) * max(0, 1 - r / (w * 1.9 * ri)) ** 1.15 * (1 + .12 * n)
            keep = 1 - (1 - ease(85, 175, off)) * (1 - ease(-2300, -2420, y)); v = max(v, v + (m - v) * keep)
        t = ease(190, 118, hollow); return v * (1 - t) + level(x, y) * t

    N = NX * NY; near_d = [1e9] * N; near_half = [0.0] * N; sum_w = [0.0] * N; sum_h = [0.0] * N; best = [0.0] * N
    REACH = 46
    for name, kind, pts, hs, half in sorted(roads, key=lambda r: r[0] != ''):
        for (a, b), (u, v) in zip(zip(pts, pts[1:]), zip(hs, hs[1:])):
            L = math.dist(a, b); n = max(1, round(L / 2.0))
            for j in range(n + 1):
                t = j / n; x = a[0] + (b[0] - a[0]) * t; y = a[1] + (b[1] - a[1]) * t; z = u + (v - u) * t
                if y > FOOT + REACH: continue
                for gy in range(max(0, int((y - REACH - Y0) // CELL)), min(NY, int((y + REACH - Y0) // CELL) + 2)):
                    for gx in range(int((x - REACH - X0) // CELL), int((x + REACH - X0) // CELL) + 2):
                        i = gy * NX + gx; d = math.hypot(X0 + gx * CELL - x, Y0 + gy * CELL - y) - half
                        if d > REACH: continue
                        w = 1.0 / (max(d - 2.0, 0.0) + .25) ** 4; sum_w[i] += w; sum_h[i] += w * z
                        if d < near_d[i]: near_d[i] = d; near_half[i] = half; best[i] = z
    H = [0.0] * N; kinds = bytearray(N)
    for gy in range(NY):
        y = Y0 + gy * CELL
        for gx in range(NX):
            i = gy * NX + gx; x = X0 + gx * CELL; z = base(x, y); d = near_d[i]
            if d < REACH:
                w = ease(REACH - 4, 3.0, d); z = z * (1 - w) + sum_h[i] / sum_w[i] * w; kinds[i] = 1 if d < 1.2 else 3
            H[i] = z if gy < NY - 1 else 0.0
            if math.hypot((x - TX) * .95, y - (TY - 5)) < 126 and kinds[i] != 1: kinds[i] = 2

    def at(x, y):
        u = clamp((x - X0) / CELL, 0, NX - 1.001); v = clamp((y - Y0) / CELL, 0, NY - 1.001); i, j = int(u), int(v); u -= i; v -= j; k = j * NX + i
        return (H[k] * (1 - u) + H[k + 1] * u) * (1 - v) + (H[k + NX] * (1 - u) + H[k + NX + 1] * u) * v
    # the river: down the valley, then over the plain
    hill = even(soft(spline([FALL, (-95, -2150), (-95, -2000), (-112, -1850), (-40, -1700), (-55, -1560), (-25, -1440), (-60, -1330)]), 10), 6.0)
    plain = [(-60, -1330), (-96, -1300), (-190, -1266), (-330, -1244), (-450, -1216), (-562, -1142), (-598, -1045), (-565, -965), (-540, -905), (-545, -842)]
    wet = []; z = at(*hill[0]) - 1.0; fall = z
    for i, p in enumerate(hill):
        left = len(hill) - 1 - i; z = min(z - .01, min(at(*p), at(p[0] + 4, p[1]), at(p[0] - 4, p[1])) - 1.3); wet.append(z)
    wet[-1] = -.6
    for i in range(len(wet) - 2, -1, -1): wet[i] = max(wet[i], wet[i + 1] + .02)
    for p, q, u, v in zip(hill, hill[1:], wet, wet[1:]):
        for j in range(3):
            t = j / 3; x = p[0] + (q[0] - p[0]) * t; y = p[1] + (q[1] - p[1]) * t; z = u + (v - u) * t
            for gy in range(max(0, int((y - 24 - Y0) // CELL)), min(NY, int((y + 24 - Y0) // CELL) + 2)):
                for gx in range(int((x - 24 - X0) // CELL), int((x + 24 - X0) // CELL) + 2):
                    i = gy * NX + gx; d = math.hypot(X0 + gx * CELL - x, Y0 + gy * CELL - y)
                    if d > 24: continue
                    want = z - .6 + max(0.0, d - 5.0) * .62; keep = ease(1.2, 5.0, near_d[i])
                    if want < H[i]:
                        H[i] = H[i] + (want - H[i]) * keep
                        if d < 9 and kinds[i] != 1: kinds[i] = 4
    for gx in range(NX):  # the edge meets the flat plain
        i = (NY - 1) * NX + gx; x = X0 + gx * CELL
        H[i] = -1.1 if abs(x + 60) < 7 else 0.0
    steep = max(abs(v - u) / math.dist(a, b) for r in roads for (a, b), (u, v) in zip(zip(r[2], r[2][1:]), zip(r[3], r[3][1:])))
    for r in roads:
        if not r[0]: continue
        L = sum(math.dist(a, b) for a, b in zip(r[2], r[2][1:])); g = [abs(v - u) / math.dist(a, b) for (a, b), (u, v) in zip(zip(r[2], r[2][1:]), zip(r[3], r[3][1:]))]
        turn = []
        for a, b, c in zip(r[2], r[2][1:], r[2][2:]):
            t = abs(math.degrees(math.atan2(b[1] - a[1], b[0] - a[0]) - math.atan2(c[1] - b[1], c[0] - b[0]))); turn.append(min(t, 360 - t))
        print(f'{r[0]}: {L:.0f} m, {r[3][0]:.0f} to {r[3][-1]:.0f} m, steepest {max(g) * 100:.0f}%, sharpest {max(turn or [0]):.0f} deg, shortest piece {min(math.dist(a, b) for a, b in zip(r[2], r[2][1:])):.0f} m')
    pic = []
    mw, mh = (MAP[2] - MAP[0]) // CELL, (MAP[3] - MAP[1]) // CELL
    for py in range(mh):
        for px in range(mw):
            x = MAP[0] + px * CELL; y = MAP[1] + py * CELL; z = at(x, y); sh = clamp(((at(x + 5, y) - at(x - 5, y)) * .8 + at(x, y + 5) - at(x, y - 5)) / 10 * .5, -.4, .55)
            g = clamp(z / 330); c = [34 + 46 * g, 46 + 40 * g, 34 + 36 * g]; pic += [int(clamp(q * (1 - sh), 0, 255)) for q in c]
    pack = lambda raw: base64.b64encode(zlib.compress(raw, 9)).decode()
    raw = struct.pack(f'<{N}h', *[int(round(clamp(z * 50, -32000, 32000))) for z in H]); flat_ = lambda pts: [round(c, 2) for p in pts for c in p]
    out = {'cell': CELL, 'x': X0, 'y': Y0, 'nx': NX, 'ny': NY, 'heights': pack(raw), 'size': len(raw), 'kinds': pack(bytes(kinds)),
           'map': [MAP[0], MAP[1], mw, mh], 'picture': pack(bytes(pic)), 'town': [round(TX, 2), round(TY, 2)], 'fall': [round(c, 2) for c in FALL],
           'roads': [[r[0], r[1], flat_(r[2])] for r in roads if r[0]], 'yards': [[round(v, 3) for v in y] for y in yards], 'stream': flat_(hill), 'water': [round(z, 2) for z in wet], 'plain': flat_(even(soft(spline(plain), 12), 18.0))}
    json.dump(out, open('data/tam_dao.json', 'w', encoding='utf-8', newline='\n'), ensure_ascii=False, separators=(',', ':'))
    print('samples', N, 'file', len(json.dumps(out)) // 1024, 'KB; highest', round(max(H)))
    if len(sys.argv) > 1:
        from PIL import Image, ImageDraw
        im = Image.new('RGB', (NX, NY)); px = im.load(); tone = {0: (70, 120, 62), 1: (90, 90, 96), 2: (170, 160, 110), 3: (100, 130, 70), 4: (90, 150, 190)}
        for gy in range(NY):
            for gx in range(NX):
                i = gy * NX + gx; s = clamp(((H[i] - H[i - 1]) * .8 + (H[i] - H[i - NX] if gy else 0)) / CELL * .5, -.45, .6); px[gx, gy] = tuple(int(clamp(c * (1 - s) * (.7 + .6 * H[i] / 390), 0, 255)) for c in tone[kinds[i]])
        im = im.resize((NX * 2, NY * 2), 0); d = ImageDraw.Draw(im)
        for r in roads: d.line([((p[0] - X0) / 2, (p[1] - Y0) / 2) for p in r[2]], fill='#ffd75e' if r[1] else '#e0813d', width=1)
        im.save(sys.argv[1])


main()
