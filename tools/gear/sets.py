"""Conjuntos de armadura em volume real, um por classe e um por familia simples.

Cada conjunto e um painel plano com nove pecas lado a lado; o jogo curva cada
uma sobre o corpo medido (scripts/characters/armor_volume.gd). x = contorno do
membro, y = comprimento, z = altura do relevo. Uma unidade = 0,3 da altura.
"""
import numpy as np
from sculpt import *
from legends import feather, crystal, ring, rays, demon

# nome: (centro x, largura, altura). Igual a PANELS em armor_volume.gd.
PANELS = {"peito": (0, 1.0, .95), "costas": (1.3, 1.0, .95), "cinto": (3.0, 2.0, .36), "coxa": (4.5, .62, .66),
          "joelho": (5.2, .46, .50), "canela": (6.1, .95, .70), "braco": (7.2, .75, .54), "mao": (7.9, .38, .34), "pe": (8.7, .74, .62)}


def sm(x): x = np.clip(x, 0, 1); return x * x * (3 - 2 * x)
def mx(p): return np.stack([np.abs(p[..., 0]), p[..., 1], p[..., 2]], -1)
def plate(p, out, top, bevel=.03, floor=-.012):
    """Chapa: contorno com borda boleada sobre um relevo top(x, y)."""
    d = poly(p, out); z = p[..., 2]; h = top(p[..., 0], p[..., 1]) * (.35 + .65 * sm(-d / bevel)); return np.maximum(np.maximum(d, (z - h) * .75), floor - z)
def trim(p, pts, z, r, closed=True, flat=.75):
    """Filete em relevo acompanhando um contorno."""
    q = list(pts) + ([pts[0]] if closed else []); h = z(p[..., 0], p[..., 1]) if callable(z) else z
    return np.hypot(line2(p, q, 0), (p[..., 2] - h) * flat) - r
def studs(p, pts, z, r): return np.min([ball(p, (x, y, z(np.float64(x), np.float64(y)) if callable(z) else z), r) for x, y in pts], axis=0)
def bump(x, y, cx, cy, rx, ry): return np.exp(-((x - cx) / rx) ** 2 - ((y - cy) / ry) ** 2)
def scroll(cx, cy, r, turns=1.5, flip=1, a0=0.0, n=26):
    return [(cx + flip * r * (1 - .82 * k / n) * np.cos(a0 + turns * 6.283 * k / n), cy + r * (1 - .82 * k / n) * np.sin(a0 + turns * 6.283 * k / n)) for k in range(n + 1)]


STYLE = {  # chapa, segunda, couro, filete, brilho
    "guerreiro": ("obsidiana", "aco_forjado", "couro_rubro", "ouro_velho", "lava"), "paladino": ("marfim", "aco_forjado", "couro", "ouro_velho", "sol"),
    "mago": ("azul_real", "roxo", "couro_escuro", "ouro_velho", "gelo"), "cacador": ("pena", "bronze", "couro", "ouro_velho", "ventania"),
    "ladino": ("aco_roxo", "aco_escuro", "couro_noite", "prata", "nevoa"), "sacerdote": ("marfim", "azul", "couro", "ouro_velho", "sol"),
    "bruxo": ("obsidiana", "demonio", "couro_noite", "aco_roxo", "abismo"), "druida": ("casca", "verde", "couro_escuro", "ouro_velho", "luar"),
    "placas": ("aco", "aco_escuro", "couro", "bronze", "gema"), "malha": ("ferro", "couro", "couro_escuro", "bronze", "gema"),
    "couro": ("couro", "couro_escuro", "couro_noite", "ferro", "gema"), "tecido": ("azul", "branco", "couro", "bronze", "gema")}
HEAVY = ("guerreiro", "paladino", "placas", "bruxo", "malha", "cacador")


def motif(s, cls, cx, cy, z, k, res=150):
    """Emblema da classe em tres dimensoes: cranio, sol, cristal, asas..."""
    P, S, L, R, G = STYLE[cls]; at = lambda p: (p - A((cx, cy, z))) / k; r = .34 * k; lo, hi = (cx - r, cy - r, z - .02), (cx + r, cy + r, z + .34 * k)
    def put(mat, f, share=1.0, grow=1.0): s.add(mat, lambda p: f(at(p)) * k, (cx - r * grow, cy - r * grow, max(-.02, z - .16 * k)), (cx + r * grow, cy + r * grow, z + .40 * k), share, res)
    if cls == "guerreiro":
        put("osso_velho", lambda q: skull(q - A((0, .05, .05)), 1.25), 2.0); put(G, lambda q: ball(mirror(q), (.055, .060, .150), .026), .4)
        put("chifre", lambda q: curve(mirror(q), smooth([(.09, .11, .05), (.19, .12, .09), (.25, .20, .11), (.23, .30, .10)], 5), [.044, .038, .025, .002], None, 9, .2), 1.0)
    elif cls in ("paladino", "sacerdote"):
        put(R, lambda q: np.minimum(rays(q, (0, 0, .05), .085, .31, 16, .030, .030), ring(q, (0, 0, .06), .095, .022)), 1.6); put(G, lambda q: ball(q, (0, 0, .055), (.078, .078, .065)), .5)
        if cls == "sacerdote": put("marfim", lambda q: np.min([feather(mirror(q), (.08, -.02 + .035 * i, .05), (.30 - .02 * i, .02 + .095 * i, .03), .036, (0, 0, 1), .016) for i in range(4)], axis=0), 1.3, 1.05)
    elif cls == "mago":
        put(R, lambda q: np.min([ring(q, (0, 0, .05), .20, .020), ring(q, (0, 0, .055), .130, .014)] + [curve(q, [(.19 * np.cos(a), .19 * np.sin(a), .05), (.30 * np.cos(a), .30 * np.sin(a), .07)], [.028, .002]) for a in np.arange(8) * np.pi / 4], axis=0), 1.5)
        put(G, lambda q: np.min([crystal(q, (0, 0, .07), .070, .155), crystal(q, (.10, -.01, .05), .032, .075, (.3, 1, 0)), crystal(q, (-.10, -.01, .05), .032, .075, (-.3, 1, 0))], axis=0), .9)
    elif cls == "cacador":
        put("osso_velho", lambda q: skull(q - A((0, .03, .04)), 1.15, False), 1.7); put(G, lambda q: ball(mirror(q), (.050, .040, .132), .024), .4)
        put("pluma", lambda q: np.min([feather(mirror(q), (.07, .04 + .03 * i, .05), (.31 - .03 * i, -.04 + .11 * i, .03), .042, (0, 0, 1), .015) for i in range(4)], axis=0), 1.4, 1.05)
    elif cls == "ladino":
        put("aco_forjado", lambda q: np.min([np.maximum(poly(w, [(0, .31), (.036, .10), (.030, -.05), (-.030, -.05), (-.036, .10)]), np.abs(w[..., 2] - .06) - .040 * np.clip(1 - np.abs(w[..., 0]) / .045, .1, 1)) * .7 for w in (spin(q, a) for a in (0, 42, -42, 180, 138, 222))], axis=0), 1.5)
        put(R, lambda q: ring(q, (0, 0, .07), .085, .024), .8); put(G, lambda q: ball(q, (0, 0, .07), (.064, .064, .055)), .5)
    elif cls == "bruxo":
        put("demonio", lambda q: demon(q - A((0, .04, .06)), 1.35), 2.0); put(G, lambda q: ball(mirror(q), (.052, .055, .185), .022), .4)
        put("chifre", lambda q: curve(mirror(q), smooth([(.07, .13, .07), (.14, .22, .12), (.22, .25, .12), (.28, .20, .10)], 5), [.042, .036, .024, .002], None, 9, .2), 1.0)
    elif cls == "druida":
        put("folha", lambda q: np.min([feather(mirror(q), (.02, -.02, .04), (.30 * np.cos(a), .30 * np.sin(a), .03), .058, (0, 0, 1), .018) for a in (-1.1, -.45, .25, .95)], axis=0), 1.5, 1.05)
        put("casca", lambda q: curve(mirror(q), smooth([(.03, .06, .07), (.09, .17, .10), (.17, .22, .10), (.19, .31, .09)], 5), [.032, .026, .018, .002]), .9); put(G, lambda q: crystal(q, (0, .02, .08), .070, .115), .6)
    else:
        put(R, lambda q: ring(q, (0, 0, .03), .135, .032), 1.0); put(P, lambda q: ball(q, (0, 0, .01), (.12, .12, .055)), .6)
        if cls in ("placas", "malha"): put(R, lambda q: np.min([cone(q, (.14 * np.cos(a), .14 * np.sin(a), .03), (.22 * np.cos(a), .22 * np.sin(a), .025), .030, .010) for a in np.arange(4) * np.pi / 2 + .785], axis=0), .6)


def conjunto(cls, size=1536, tris=7000):
    P, S, L, R, G = STYLE[cls]; rich = cls not in ("placas", "malha", "couro", "tecido"); heavy = cls in HEAVY; s = Sculpt("set_" + cls, tris if rich else 4200, size if rich else 1024, 200); s.flat = True; f = 1.0 if heavy else .72
    hammer = lambda x, y: .0022 * np.sin(x * 61 + 2 * np.sin(y * 47)) * np.sin(y * 55 + 1.7 * np.sin(x * 39))
    def put(n, mat, fn, share=1.0, zmax=.16, pad=.05, res=210, mir=True):
        cx, w, h = PANELS[n]; s.add(mat, lambda p: fn(mx(p - A((cx, 0, 0))) if mir else p - A((cx, 0, 0))), (cx - w / 2 - pad, -pad, -.03), (cx + w / 2 + pad, h + pad, zmax), share, res)
    # PEITO ------------------------------------------------------------------
    pec = smooth([(.012, .46), (.13, .41), (.30, .45), (.425, .55), (.445, .70), (.37, .865), (.22, .915), (.10, .845), (.012, .80)], 5)
    def ptop(x, y): return f * (.050 + .050 * bump(x, y, .21, .63, .17, .15) + .016 * np.cos(np.clip((np.hypot(x - .02, (y - .44) * .9) % .115) / .115, 0, 1) * 6.283)) + hammer(x, y)
    put("peito", P, lambda p: plate(p, pec, ptop, .035), 1.3, .20); put("peito", R, lambda p: trim(p, pec, lambda x, y: .034 * f, .017), .9)
    put("peito", R, lambda p: np.min([trim(p, scroll(.255, .655, .088, 1.35, 1, -1.9), ptop, .0085, False), trim(p, smooth([(.10, .50), (.20, .475), (.33, .53), (.375, .64), (.35, .76)], 5), ptop, .0085, False)], axis=0), 0, .20, .05, 260)
    for k in range(3):
        y = .025 + .128 * k; w = .25 + .035 * k; lame = [(0, y - .030), (w * .6, y - .012), (w, y + .030), (w + .02, y + .135), (0, y + .135)]; z = (.052 + .012 * k) * f
        put("peito", S if k % 2 == 0 or rich else P, lambda p, lame=lame, z=z: plate(p, lame, lambda x, y: z + .012 * np.exp(-(x / .018) ** 2) + hammer(x, y), .022), .6, .14); put("peito", R, lambda p, lame=lame, z=z: trim(p, lame[:4], z * .75, .0115, False), .45, .14)
    side = [(.315, -.01), (.50, .0), (.50, .50), (.42, .50), (.335, .41)]
    put("peito", L, lambda p: plate(p, side, lambda x, y: .026 + .006 * np.abs(np.sin(x * 46)) * np.abs(np.sin(y * 46)), .018), .4, .10)
    for y in (.10, .25, .39): put("peito", L, lambda p, y=y: box(p, (.415, y, .036), (.090, .019, .012), .008), .25, .10, .05, 150); put("peito", R, lambda p, y=y: np.maximum(np.abs(box(p, (.40, y, .048), (.030, .026, .010), .006)) - .007, p[..., 2] - .062), .3, .10, .05, 190)
    col = smooth([(.0, .845), (.10, .875), (.20, .945), (.36, .925)], 6)
    put("peito", P, lambda p: trim(p, col, .075 * f, .036, False, .45), .7, .20, .09); put("peito", R, lambda p: trim(p, [(x, y + .030) for x, y in col], .125 * f, .0135, False), .5, .20, .09)
    put("peito", R, lambda p: studs(p, [(.055, .435), (.20, .418), (.34, .475), (.43, .57), (.435, .72), (.36, .845)], .050 * f, .0125), 0, .14, .05, 240)
    motif(s, cls, 0, .625, .050 * f, .80 if rich else .55, 170)
    # COSTAS -----------------------------------------------------------------
    esc = smooth([(.012, .42), (.16, .46), (.36, .52), (.44, .70), (.36, .87), (.16, .90), (.012, .86)], 5)
    put("costas", P, lambda p: plate(p, esc, lambda x, y: .046 * f + .020 * bump(x, y, .22, .68, .14, .16) + hammer(x, y), .035), .9, .12); put("costas", R, lambda p: trim(p, esc, .032 * f, .015), .6, .12)
    for k in range(5):
        y = .0 + .088 * k; v = [(0, y - .018), (.10 + .014 * k, y + .012), (.13 + .014 * k, y + .070), (0, y + .088)]
        put("costas", S, lambda p, v=v: plate(p, v, lambda x, y: .050 * f + .022 * np.exp(-(x / .020) ** 2), .018), .35, .12, .05, 170)
    put("costas", L, lambda p: plate(p, [(.20, -.01), (.50, .0), (.50, .50), (.34, .48)], lambda x, y: .022 + .006 * np.abs(np.sin(x * 46)) * np.abs(np.sin(y * 46)), .018), .3, .10)
    # CINTO ------------------------------------------------------------------
    put("cinto", L, lambda p: plate(p, [(0, .06), (1.0, .06), (1.0, .30), (0, .30)], lambda x, y: .042 + .005 * np.sin(x * 140) * (np.abs(y - .18) < .07), .018), .8, .12, .02, 420)
    put("cinto", R, lambda p: np.minimum(trim(p, [(0, .065), (1.0, .065)], .040, .016, False), trim(p, [(0, .295), (1.0, .295)], .040, .016, False)), .7, .10, .03, 420)
    for x in (.30, .52, .76, .94):
        tab = [(x - .085, .035), (x, -.005), (x + .085, .035), (x + .085, .325), (x, .355), (x - .085, .325)]
        put("cinto", P, lambda p, tab=tab, x=x: plate(p, tab, lambda a, y: .058 * f + .018 * np.exp(-((a - x) / .016) ** 2) + hammer(a, y), .020), .35, .14, .03, 420); put("cinto", R, lambda p, tab=tab: trim(p, tab, .045 * f, .0105), .35, .12, .03, 420)
        if rich: put("cinto", G, lambda p, x=x: ball(p, (x, .18, .080 * f), (.024, .042, .026)), .12, .12, .03, 420)
    buck = smooth([(0, -.01), (.11, .02), (.19, .10), (.20, .25), (.12, .34), (0, .37)], 5)
    put("cinto", P, lambda p: plate(p, buck, lambda x, y: .080 * f + .018 * bump(x, y, 0, .18, .1, .1), .030), .5, .16, .03, 420); put("cinto", R, lambda p: trim(p, buck, .066 * f, .020, False), .5, .16, .03, 420)
    motif(s, cls, PANELS["cinto"][0], .175, .075 * f, .56, 140)
    # COXA (placas em camadas que descem do cinto) ----------------------------
    for k in range(3):
        y = .46 - .205 * k; w = .285 - .022 * k; lame = [(0, y - .070), (w * .55, y - .035), (w, y + .020), (w + .008, y + .20), (0, y + .20)]; z = (.070 - .014 * k) * f
        put("coxa", [P, S, P][k], lambda p, lame=lame, z=z: plate(p, lame, lambda x, y: z + .016 * np.exp(-(x / .020) ** 2) + .008 * np.cos(x * 30) + hammer(x, y), .026), .8, .14); put("coxa", R, lambda p, lame=lame, z=z: trim(p, lame[:4], z * .78, .0145, False), .6, .14)
        put("coxa", R, lambda p, y=y, w=w, z=z: studs(p, [(w * .82, y + .045), (w * .82, y + .13)], z * .95, .014), 0, .14, .05, 200)
        if rich: put("coxa", G, lambda p, y=y, z=z: ball(p, (0, y + .045, z), (.026, .046, .026)), .2, .14, .05, 150)
    # JOELHO -----------------------------------------------------------------
    cop = smooth([(0, .02), (.10, .06), (.20, .17), (.205, .32), (.12, .44), (0, .49)], 5)
    put("joelho", P, lambda p: plate(p, cop, lambda x, y: f * (.060 + .070 * bump(x, y, 0, .27, .12, .13)) + hammer(x, y), .040), 1.0, .22); put("joelho", R, lambda p: trim(p, cop, .042 * f, .018, False), .8, .16)
    wing = [(.17, .16), (.235, .20), (.245, .33), (.18, .35)]; put("joelho", S, lambda p: plate(p, wing, lambda x, y: .05 * f, .016), .3, .14)
    motif(s, cls, PANELS["joelho"][0], .27, .105 * f, .42, 120)
    # CANELA -----------------------------------------------------------------
    put("canela", L, lambda p: plate(p, [(0, .03), (.475, .03), (.475, .62), (0, .62)], lambda x, y: .024 + .005 * np.abs(np.sin(x * 40)) * np.abs(np.sin(y * 40)), .012), .7, .10, .0, 260)
    gre = smooth([(0, -.01), (.13, .015), (.20, .10), (.235, .36), (.255, .57), (.16, .66), (0, .70)], 5)
    gtop = lambda x, y: f * (.052 + .030 * np.exp(-(x / .030) ** 2) + .030 * bump(x, y, .0, .58, .22, .10) + .010 * np.cos(np.clip(((y - x * .7) % .16) / .16, 0, 1) * 6.283)) + hammer(x, y)
    put("canela", P, lambda p: plate(p, gre, gtop, .034), 1.2, .18); put("canela", R, lambda p: trim(p, gre, .038 * f, .017, False), .8, .14)
    put("canela", R, lambda p: np.min([trim(p, [(0, .10 + .13 * i), (.13, .17 + .13 * i), (.20, .24 + .13 * i)], gtop, .009, False) for i in range(3)], axis=0), 0, .16, .05, 250)
    for y in (.13, .33, .53): put("canela", S, lambda p, y=y: box(p, (.36, y, .030), (.125, .026, .016), .010), .25, .10, .0, 220); put("canela", R, lambda p, y=y: np.maximum(np.abs(box(p, (.335, y, .046), (.030, .036, .010), .006)) - .007, p[..., 2] - .062), .25, .10, .0, 260)
    put("canela", R, lambda p: trim(p, [(0, .64), (.475, .64)], .062 * f, .022, False, .6), .5, .14, .03)
    if rich: motif(s, cls, PANELS["canela"][0], .53, .085 * f, .46, 120)
    # BRACO: punho aberto no cotovelo ------------------------------------------
    flare = lambda y: .085 * sm((y - .20) / .34) ** 1.4 * (1.0 if rich else .55)
    put("braco", L, lambda p: plate(p, [(0, .0), (.375, .0), (.375, .30), (0, .30)], lambda x, y: .024 + .005 * np.sin((x + y) * 90), .012), .5, .10, .0, 230)
    for k in range(3):
        y = .03 + .155 * k; lame = [(0, y - .035), (.20, y), (.375, y + .012), (.375, y + .165), (.20, y + .175), (0, y + .215)]
        put("braco", [S, P, P][k], lambda p, lame=lame, k=k: plate(p, lame, lambda x, y: f * (.040 + .010 * k) + flare(y) + .014 * np.exp(-(x / .020) ** 2) + hammer(x, y), .022), .8, .24, .0, 230)
        put("braco", R, lambda p, lame=lame, k=k: trim(p, lame[3:] , lambda x, y: f * (.036 + .010 * k) + flare(y), .0145, False), .6, .24, .03, 230)
    if rich: motif(s, cls, PANELS["braco"][0], .33, .100, .48, 120)
    put("braco", R, lambda p: studs(p, [(.10 + .09 * i, .10) for i in range(3)], .050 * f, .0125), 0, .12, .0, 230)
    # MAO --------------------------------------------------------------------
    for k in range(3):
        y = .015 + .10 * k; lame = [(0, y), (.15, y + .012), (.165, y + .10), (0, y + .125)]
        put("mao", [S, P, P][k], lambda p, lame=lame, k=k: plate(p, lame, lambda x, y: .034 * f + .008 * k + .010 * np.cos(x * 62), .016), .5, .10, .03, 170); put("mao", R, lambda p, lame=lame, k=k: trim(p, lame[2:], .030 * f + .008 * k, .0085, False), .3, .10, .03, 190)
    put("mao", R if not rich else P, lambda p: np.min([cone(p, (x, .285, .030), (x, .315, .085 if rich and heavy else .050), .022, .004 if heavy else .014) for x in (.045, .125)], axis=0), .4, .13, .03, 170)
    # PE: bico de chapa e laminas sobre o peito do pe (y = ponta) ---------------
    put("pe", L, lambda p: plate(p, [(0, -.01), (.37, -.01), (.37, .56), (.20, .62), (0, .63)], lambda x, y: .026 + .004 * np.sin(y * 80), .012), .5, .10, .0, 200)
    toe = [(0, .36), (.20, .38), (.35, .36), (.36, .54), (.20, .62), (0, .645)]
    put("pe", P, lambda p: plate(p, toe, lambda x, y: f * (.056 + .022 * np.exp(-(x / .028) ** 2)) + hammer(x, y), .034), .8, .14, .02); put("pe", R, lambda p: trim(p, toe, .042 * f, .0155, False), .6, .12, .03)
    for k in range(3):
        y = .02 + .115 * k; lame = [(0, y - .005), (.20, y), (.355, y - .012), (.355, y + .125), (.20, y + .13), (0, y + .15)]
        put("pe", S if k % 2 == 0 else P, lambda p, lame=lame, k=k: plate(p, lame, lambda x, y: f * (.046 - .003 * k) + .014 * np.exp(-(x / .024) ** 2), .020), .5, .12, .02); put("pe", R, lambda p, lame=lame: trim(p, lame[3:], .040 * f, .0105, False), .4, .12, .03)
    return s


ALL = [conjunto(c) for c in STYLE]
