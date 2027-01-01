"""Ombreiras em laminas: nada de calota. x = para fora, y = cima, z = frente.

Cada peca soma uma gola alta junto ao pescoco, laminas em quilha que se abrem
para fora e a figura da classe. Nivel 0-1: familias; 2: epica; 3: lendaria.
"""
import numpy as np
from sculpt import *
from legends import feather, crystal, ring, rays, demon
from sets import STYLE, sm, line2

zz = lambda p: np.stack([p[..., 0], p[..., 1], np.abs(p[..., 2])], -1)
top = lambda p: np.stack([p[..., 0], np.abs(p[..., 2]), p[..., 1]], -1)      # planta (x, |z|), altura y
wall = lambda p, x0, lean: np.stack([np.abs(p[..., 2]), p[..., 1], p[..., 0] - x0 - lean * (p[..., 1] - .1) + .55 * p[..., 2] ** 2], -1)  # parede (|z|, y)


def lame(p, half, h, t=.016, bevel=.045):
    """Lamina: contorno em planta, superficie h(x, z), bordas afinadas."""
    q = top(p); d = poly(q, half); return np.maximum(d, (np.abs(q[..., 2] - h(q[..., 0], q[..., 1])) - t * (.45 + .55 * sm(-d / bevel))) * .62)
def hem(p, line, h, r):
    q = top(p); return np.hypot(line2(q, line, 0), (q[..., 2] - h(q[..., 0], q[..., 1])) * .8) - r
def keel(y0, side=.30, curve_=.95, out=.0, curl=.0, xc=.30):
    return lambda x, z: y0 - side * z - curve_ * z * z - out * np.clip(x, 0, 1) ** 1.3 + curl * sm((x - xc) / .22) ** 1.5
def HH(k, curl): return keel(.285 - .072 * k, .24 + .03 * k, .95 + .25 * k, .16 + .19 * k, curl * (1 + .3 * k), .24 + .04 * k)
def chain(p, pts, r=.016, n=9):
    """Corrente: elos alternados por uma curva."""
    P = smooth(pts, 8); L = np.linspace(0, len(P) - 1, n + 1); best = None
    for i in range(n):
        a, b = P[int(L[i])], P[int(L[i + 1])]; c = (a + b) / 2; u = (b - a); h = np.linalg.norm(u) * .62; u = u / np.linalg.norm(u); w = np.cross(u, (0, 0, 1) if i % 2 else (.6, .8, 0)); w = w / np.linalg.norm(w); q = p - c
        x, y = q @ u, q @ w; z = q @ np.cross(u, w); d = np.hypot(np.hypot(np.maximum(np.abs(x) - h * .45, 0), y) - r * 1.5, z) - r * .62; best = d if best is None else np.minimum(best, d)
    return best

# contornos em planta (x, z>=0), do pescoco ate a ponta externa
OUTLINES = {
    "serra": [(-.14, 0), (-.14, .23), (-.02, .27), (.05, .345), (.11, .285), (.21, .315), (.28, .25), (.37, .245), (.41, .145), (.52, .0)],
    "asa": smooth([(-.14, 0), (-.13, .20), (.02, .29), (.20, .30), (.36, .22), (.47, .10), (.56, 0)], 4),
    "lua": smooth([(-.13, 0), (-.13, .22), (.06, .30), (.25, .33), (.43, .30), (.40, .16), (.42, 0)], 4),
    "garra": [(-.14, 0), (-.14, .22), (.05, .29), (.24, .36), (.25, .26), (.43, .27), (.39, .15), (.58, .0)],
    "bloco": [(-.14, 0), (-.14, .25), (.0, .30), (.24, .30), (.38, .22), (.42, .10), (.42, 0)],
    "casca": smooth([(-.14, 0), (-.13, .24), (.04, .33), (.20, .29), (.34, .31), (.46, .17), (.47, 0)], 3)}
GUARDS = {  # (|z|, y) da gola alta
    "serra": [(0, .16), (.25, .10), (.30, .24), (.25, .33), (.20, .46), (.145, .37), (.09, .47), (0, .40)],
    "asa": smooth([(0, .14), (.24, .08), (.31, .24), (.27, .44), (.22, .55), (.12, .46), (0, .43)], 4),
    "lua": smooth([(0, .14), (.24, .10), (.30, .26), (.30, .50), (.22, .40), (.10, .34), (0, .33)], 4),
    "garra": [(0, .15), (.25, .10), (.33, .22), (.28, .30), (.31, .44), (.19, .36), (.15, .52), (.07, .37), (0, .40)],
    "bloco": [(0, .14), (.27, .08), (.31, .16), (.31, .36), (.22, .43), (0, .45)],
    "casca": smooth([(0, .14), (.25, .08), (.30, .27), (.24, .42), (.14, .37), (.05, .44), (0, .42)], 3)}
FORM = {"guerreiro": "serra", "paladino": "asa", "mago": "lua", "cacador": "garra", "ladino": "garra", "sacerdote": "bloco", "bruxo": "serra", "druida": "casca", "placas": "serra", "malha": "bloco", "couro": "garra", "tecido": "lua"}


def ombreira(name, cls, level):
    P, S, L, R, G = STYLE[cls]; form = FORM[cls]; o = OUTLINES[form]; s = Sculpt(name, [1900, 2400, 3000, 3600][level], 1024 if level > 1 else 512, 210); lo, hi = (-.30, -.42, -.48), (.68, .68, .48)
    worn = lambda p: .0035 * noise(p, 34, 5) + .0018 * noise(p, 80, 6)
    curl = {"serra": .05, "asa": .17, "lua": .12, "garra": .10, "bloco": .0, "casca": .11}[form]
    n = [2, 3, 3, 4][level]
    shrink = lambda k: [(-.14 + .05 * k + (x + .14) * (.74 + .085 * k), z * (.80 + .075 * k)) for x, z in o]
    for k in range(n):
        half = shrink(k); h = HH(k, curl); mat = [P, S, P, S][k] if level else P
        s.add(mat, lambda p, half=half, h=h: lame(p, half, h, .019) + worn(p) * .6, lo, hi, 1.0)
        if level: s.add(R, lambda p, half=half, h=h: hem(p, half[1:], h, .0175 if level > 1 else .014), lo, hi, .75)
        q = half[-1]
        if level: s.add(R, lambda p, h=h, q=q: np.hypot(np.abs(top(p)[..., 1]), (p[..., 1] - h(p[..., 0], top(p)[..., 1]) - .012)) - .020 + 9 * np.maximum(0, np.maximum(-.10 - p[..., 0], p[..., 0] - q[0])), lo, hi, .3)
        if level > 1:  # cravos na borda e gravura em V
            s.add(R, lambda p, half=half, h=h: np.min([ball(zz(p), (x * .88, h(np.float64(x * .88), np.float64(z * .80)) + .014, z * .80), .0165) for x, z in half[2:-1:max(1, len(half) // 6)]], axis=0), lo, hi, 0)
            s.add(R, lambda p, half=half, h=h: np.min([hem(p, [(x0, .04), (x0 + .09, .13), (x0 + .05, .22)], lambda x, z: h(x, z) + .016, .0075) for x0 in (.0, .14)], axis=0), lo, hi, 0)
    # gola alta
    if level:
        g = GUARDS[form]; lean = -.10; x0 = -.085; f = 1.0 if level > 1 else .84; g = [(a, .12 + (b - .12) * f) for a, b in g]
        s.add(P, lambda p: np.maximum(poly(wall(p, x0, lean), g), (np.abs(wall(p, x0, lean)[..., 2]) - .018) * .8) + worn(p) * .5, lo, hi, 1.0); s.add(R, lambda p: np.hypot(line2(wall(p, x0, lean), g[1:], 0), wall(p, x0, lean)[..., 2]) - .0185, lo, hi, .8)
        inner = [(a * .70, .12 + (b - .12) * .74) for a, b in g]
        if level > 1: s.add(S, lambda p: np.maximum(poly(wall(p, x0, lean), inner), np.abs(wall(p, x0, lean)[..., 2]) - .027), lo, hi, .6)
    # saia de couro ou malha sob as laminas
    s.add(L, lambda p: lame(p, [(-.12, 0), (-.12, .21), (.10, .27), (.27, .24), (.33, 0)], keel(.05 - .04 * (n - 2), .28, 1.7, .95), .014) + .004 * np.abs(np.sin(p[..., 0] * 70) * np.sin(p[..., 2] * 70)), lo, hi, .5)
    e = lambda x, z, k=0, up=0: (x, HH(k, curl)(np.float64(x), np.float64(z)) + up, z)
    if level == 0: s.add(R, lambda p: np.min([ball(zz(p), e(x, z, k), .018) for k in range(2) for x, z in ((.02, .17), (.20, .16))], axis=0), lo, hi, .4); return s
    spikes = lambda mat, items: s.add(mat, lambda p: np.min([cone(zz(p), a, b, r, .002) for a, b, r in items], axis=0), lo, hi, .9, 240)
    if level == 1:
        if cls == "placas": spikes(R, [(e(.24, .0), (.38, .44, 0), .034), (e(.20, .20, 1), (.36, .30, .30), .026)])
        elif cls == "malha": s.add("osso", lambda p: np.min([curve(zz(p), smooth([e(.10 + .11 * i, .16), (.16 + .12 * i, .34 - .05 * i, .23), (.22 + .13 * i, .42 - .07 * i, .20)], 4), [.030, .022, .002]) for i in range(2)], axis=0), lo, hi, .9, 240)
        elif cls == "couro": s.add("osso", lambda p: np.min([curve(zz(p), smooth([e(.05 + .10 * i, .07), (.10 + .12 * i, .42 - .05 * i, .10), (.20 + .13 * i, .50 - .08 * i, .10)], 4), [.028, .020, .002]) for i in range(3)], axis=0), lo, hi, 1.0, 240)
        else: s.add("arcano", lambda p: crystal(p, (.16, .40, 0), .045, .11), lo, hi, .4, 200); s.add(R, lambda p: np.minimum(ring(p, (.16, .40, 0), .10, .014), curve(p, [(.16, .24, 0), (.16, .31, 0)], [.030, .018])), lo, hi, .7, 240)
        return s
    L3 = level == 3; face = lambda sc, x, y, tilt=-14: (lambda p: skull(spin(np.stack([-p[..., 2], p[..., 1] - y, p[..., 0] - x], -1), tilt, 0), sc))
    if cls == "guerreiro":
        spikes("aco_forjado", [(e(.10, .16), (.15, .40, .30), .040), (e(.27, .10), (.42, .46, .20), .044), (e(.24, .22, 1), (.42, .27, .42), .038), (e(.42, .06, 1), (.64, .36, .10), .040)])
        if L3:
            s.add("osso_velho", face(1.15, .30, .15), (.14, -.06, -.17), (.56, .32, .17), 1.9, 190); s.add(G, lambda p: ball(zz(p), (.392, .140, .052), .022), (.33, .08, -.09), (.44, .20, .09), .3, 80)
            s.add("chifre", lambda p: curve(zz(p), smooth([(.20, .25, .10), (.28, .33, .20), (.42, .44, .24), (.50, .60, .18), (.44, .67, .11)], 6), [.056, .052, .042, .026, .002], None, 15, .2), lo, hi, 1.4, 260)
            s.add(G, lambda p: np.minimum(*[np.maximum(lame(p, shrink(k), lambda x, z, k=k: HH(k, curl)(x, z) + .006, .019), np.min([line2(top(p), q, .0085) for q in ([(-.04, .06), (.03, .12), (.01, .20), (.07, .26)], [(.03, .12), (.12, .14), (.18, .22)], [(.16, .05), (.25, .10), (.30, .18)])], axis=0)) for k in (0, 1)]), lo, hi, .5, 270)
            s.add("aco_escuro", lambda p: np.minimum(chain(p, [(-.06, .30, .26), (.10, .12, .37), (.28, .10, .33)]), chain(p, [(-.06, .30, -.26), (.10, .12, -.37), (.28, .10, -.33)])), lo, hi, .8, 270)
    elif cls == "paladino":
        s.add("marfim", lambda p: np.min([feather(zz(p), (.02 + .07 * i, .25 - .02 * i, .10 + .03 * i), (.18 + .13 * i, .60 - .085 * i, .22 + .05 * i), .050, (1, 0, -.3), .014) for i in range(4 if L3 else 3)], axis=0), lo, hi, 1.5, 270)
        if L3:
            c = (.33, .22, 0); w = lambda p: spin(p - A(c), -42); s.add(R, lambda p: np.minimum(rays(w(p), (0, 0, 0), .085, .25, 20, .026, .018, 0), np.minimum(ring(w(p), (.014, 0, 0), .088, .019, 0), ring(w(p), (.0, 0, 0), .150, .010, 0))), lo, hi, 1.4, 270); s.add(G, lambda p: ball(w(p), (.016, 0, 0), (.040, .070, .070)), (.20, .08, -.12), (.46, .36, .12), .5, 110)
            s.add("azul", lambda p: np.maximum(np.abs(p[..., 2] - .30 - .03 * np.sin(p[..., 1] * 16)) - .011, poly(p, [(.02, .10), (.18, .10), (.19, -.34), (.10, -.27), (.01, -.34)])), (-.02, -.36, .24), (.22, .12, .36), .7, 220); s.add(R, lambda p: np.hypot(line2(p, [(.02, .08), (.01, -.34), (.10, -.27), (.19, -.34), (.18, .08)], 0), p[..., 2] - .30 - .03 * np.sin(p[..., 1] * 16)) - .013, (-.02, -.37, .24), (.22, .12, .36), .4, 220)
    elif cls == "mago":
        s.add(R, lambda p: np.min([curve(zz(p), smooth([(.10, .20, .13), (.02, .36, .19), (.06, .55, .17), (.17, .66, .09)], 6), [.036, .034, .024, .002], None, 11, .12), curve(zz(p), smooth([(.26, .18, .13), (.40, .28, .19), (.45, .46, .16), (.38, .61, .08)], 6), [.036, .034, .022, .002], None, 11, .12)], axis=0), lo, hi, 1.2, 270)
        s.add(G, lambda p: crystal(p, (.24, .43, 0), .068, .150), lo, hi, .7, 220)
        if L3: s.add(R, lambda p: np.minimum(ring(spin(p - A((.24, .43, 0)), 24), (0, 0, 0), .150, .012, 1), ring(spin(p - A((.24, .43, 0)), -32, 0), (0, 0, 0), .122, .010, 1)), lo, hi, .8, 270); s.add(G, lambda p: np.min([crystal(zz(p), (.42, .13, .22), .030, .08, (1, .6, .5)), crystal(zz(p), (.20, .17, .34), .028, .07, (.2, .7, 1)), crystal(p, (.54, .14, 0), .034, .09, (1, .7, 0))], axis=0), lo, hi, .8, 250)
    elif cls == "cacador":
        s.add("osso_velho", face(1.35 if L3 else .95, .27, .20), lo, hi, 2.0, 230); s.add(G, lambda p: ball(zz(p), (.375, .195, .060), .024) if L3 else ball(zz(p), (.345, .195, .042), .016), lo, hi, .3, 200)
        s.add("chifre", lambda p: np.min([curve(zz(p), smooth(q, 5), r, None, 9, .15) for q, r in (([(.30, .12, .12), (.44, .08, .20), (.58, .16, .20), (.63, .30, .15)], [.044, .038, .026, .002]), ([(.10, .25, .17), (.12, .38, .27), (.20, .50, .30)], [.034, .025, .002]))], axis=0), lo, hi, 1.2, 250)
        if L3: s.add("pluma", lambda p: np.min([feather(zz(p), (.02 - .03 * i, .28 - .03 * i, .08 + .05 * i), (-.06 - .035 * i + .05, .66 - .07 * i, .16 + .08 * i), .050, (1, 0, .3), .013) for i in range(4)], axis=0), lo, hi, 1.5, 270); s.add(L, lambda p: lame(p, [(-.14, 0), (-.14, .26), (.02, .33), (.12, .30), (.10, 0)], keel(.315, .24, .95, .2), .034, .03) + .020 * np.abs(noise(p, 75, 4)), lo, hi, 1.0, 240)
    elif cls == "ladino":
        def knife(p, a, b, w=.050):
            a, b = A(a, float), A(b, float); y = b - a; K = np.linalg.norm(y); y /= K; x = np.cross(y, [0, 0, 1.0]); x /= np.linalg.norm(x); z = np.cross(x, y); q = p - a; u, v, m = q @ x, q @ y, q @ z; t = np.clip(v / K, 0, 1); u = u + .09 * np.sin(t * 2.4) * K; ww = w * (1 - t) ** .6 * (1 + .25 * (np.abs((t * 4) % 1 - .5) > .38)); return np.maximum(np.maximum(np.abs(u) - ww, np.abs(v - K / 2) - K / 2), np.abs(m) - .015 * np.clip((ww - np.abs(u)) / .02, 0, 1)) * .6
        bl = [((.02, .22, .10), (.13, .64, .22)), ((.14, .20, .15), (.34, .58, .32)), ((.26, .15, .10), (.54, .48, .20)), ((.34, .08, .0), (.66, .36, .0))]
        s.add("aco_forjado", lambda p: np.min([knife(zz(p), a, b) for a, b in bl[:4 if L3 else 3]], axis=0), lo, hi, 1.5, 290)
        if L3: s.add(G, lambda p: np.min([ball(zz(p), e(.06 + .13 * i, .21, 0, .020), (.030, .024, .030)) for i in range(3)], axis=0), lo, hi, .4, 230); s.add("aco_escuro", lambda p: np.minimum(chain(p, [(-.06, .26, .24), (.10, .02, .36), (.30, .02, .28)]), chain(p, [(-.06, .26, -.24), (.10, .02, -.36), (.30, .02, -.28)])), lo, hi, .8, 270)
    elif cls == "sacerdote":
        s.add("aco_escuro", lambda p: np.min([chain(p, [(-.08, .30, .28), (.10, .33, .12), (.22, .27, -.06), (.36, .10, -.26)], .020, 12), chain(p, [(-.08, .30, -.28), (.10, .33, -.12), (.22, .27, .06), (.36, .10, .26)], .020, 12)], axis=0), lo, hi, 1.2, 290)
        s.add(R, lambda p: np.minimum(ring(spin(p - A((.17, .345, 0)), -14), (0, 0, 0), .075, .020, 1), cone(p, (.17, .26, 0), (.18, .36, 0), .060, .042)), lo, hi, .8, 230); s.add(G, lambda p: ball(p, (.185, .375, 0), (.055, .042, .055)), lo, hi, .4, 200)
        if L3: s.add("marfim", lambda p: np.min([feather(zz(p), (-.04 + .05 * i, .24, .16 + .03 * i), (-.02 + .15 * i, .66 - .09 * i, .28 + .045 * i), .052, (1, 0, -.2), .014) for i in range(4)], axis=0), lo, hi, 1.7, 280); s.add("branco", lambda p: np.maximum(np.abs(np.abs(p[..., 2]) - .335 - .02 * np.sin(p[..., 1] * 20)) - .010, poly(p, [(-.04, .08), (.26, .06), (.24, -.36), (.16, -.30), (.10, -.39), (.02, -.31), (-.05, -.35)])), lo, hi, .7, 250)
    elif cls == "bruxo":
        s.add("demonio", lambda p: demon(spin(np.stack([-p[..., 2], p[..., 1] - .22, p[..., 0] - .24], -1), -10, 0), 1.55 if L3 else 1.1), lo, hi, 2.4, 250); s.add(G, lambda p: ball(zz(p), (.392, .252, .060), .021) if L3 else ball(zz(p), (.347, .243, .043), .015), lo, hi, .3, 200)
        s.add("chifre", lambda p: np.min([curve(zz(p), smooth(q, 6), r, None, 14, .2) for q, r in (([(.22, .32, .10), (.16, .42, .24), (.25, .57, .32), (.42, .66, .27), (.50, .65, .17)], [.058, .054, .042, .025, .001]), ([(.10, .22, .22), (.16, .22, .36), (.30, .28, .44)], [.036, .026, .001]))], axis=0), lo, hi, 1.4, 270)
        if L3: s.add(G, lambda p: np.min([curve(p, smooth([(.05, .30, .05 * j), (.02, .44, .09 * j), (.09, .54, .05 * j), (.05, .66, .07 * j)], 5), [.034, .032, .020, .001]) for j in (-1, 1)], axis=0), lo, hi, .6, 230)
    elif cls == "druida":
        s.add("casca", lambda p: np.min([curve(zz(p), smooth(q, 5), r) for q, r in (([(.08, .24, .10), (.15, .38, .18), (.11, .52, .27), (.22, .66, .30)], [.046, .036, .025, .001]), ([(.14, .38, .17), (.28, .45, .20), (.35, .58, .20)], [.028, .018, .001]), ([(.11, .50, .26), (.01, .58, .30), (.01, .67, .28)], [.021, .014, .001]))], axis=0) + .004 * noise(p, 50, 2), lo, hi, 1.4, 270)
        s.add("folhagem", lambda p: np.min([feather(p, (.16 + .12 * np.cos(a), .18 - .05 * (i % 2), .26 * np.sin(a)), (.34 + .16 * np.cos(a), .10 + .08 * (i % 3), .42 * np.sin(a)), .056, (.3, 1, 0), .011) for i, a in enumerate(np.linspace(-1.35, 1.35, 11 if L3 else 7))], axis=0), lo, hi, 1.5, 280)
        if L3: s.add("casca", lambda p: np.min([curve(p, smooth([(.27 + .10 * np.cos(a), .10, .10 * np.sin(a)), (.29 + .12 * np.cos(a), .24, .12 * np.sin(a)), (.28 + .05 * np.cos(a + .6), .36, .05 * np.sin(a + .6))], 4), [.030, .024, .010]) for a in np.arange(5) * 1.257], axis=0), lo, hi, .9, 240); s.add(G, lambda p: ball(p, (.28, .235, 0), .088) + .002 * noise(p, 60, 1), lo, hi, .6, 200)
        else: s.add(G, lambda p: crystal(p, (.24, .28, 0), .050, .09), lo, hi, .4, 200)
    return s


CLASSES = ["guerreiro", "paladino", "mago", "cacador", "ladino", "sacerdote", "bruxo", "druida"]
ALL = [ombreira("lend_ombro_" + c, c, 3) for c in CLASSES] + [ombreira("ombro_epico_" + c, c, 2) for c in CLASSES] + [ombreira("ombro_%s_%d" % (f, k), f, k) for f in ("placas", "malha", "couro", "tecido") for k in (1, 0)]
