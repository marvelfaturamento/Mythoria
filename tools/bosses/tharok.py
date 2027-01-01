"""Tharok, o ultimo guardiao: pedra, madeira viva e a ancora de Elaris no peito.

Costas de montanha com mata propria, galhada de galhos, barba de raizes e
bracos longos que terminam em blocos de rocha. 2 m de altura de referencia.
"""
from forms import *
JOINTS = {"pelve": (0, .80, 0), "torso": (0, .88, 0), "cabeca": (0, 1.43, .22), "braco": (.47, 1.38, .02), "antebraco": (.66, .94, .05), "mao": (.70, .50, .10), "coxa": (.22, .76, 0), "canela": (.26, .42, .03), "pe": (.28, .13, 0)}


def wood(s, rows, lo, hi, share=1.0, seed=1, mat="tronco", res=None, k=.014):
    main = A(rows[0][0][-1]) - A(rows[0][0][0]); fn = lambda p: bark(bundle(p, rows, k), p, main, seed, .0065, 80); s.add(mat, fn, lo, hi, share, res); return fn
def torso():
    s = Sculpt("t", 11000, 1024, 230); lo, hi = (-.66, .80, -.62), (.66, 1.98, .50)
    blocks = [((0, 1.20, -.06), (.36, .30, .28), 1), ((.27, 1.37, -.05), (.24, .20, .25), 2), ((-.27, 1.38, -.05), (.25, .21, .25), 3), ((0, 1.45, -.24), (.30, .24, .25), 4), ((.16, 1.60, -.24), (.18, .15, .17), 5), ((-.15, 1.63, -.27), (.19, .17, .18), 6), ((.18, 1.10, .13), (.17, .16, .15), 7), ((-.18, 1.11, .13), (.17, .17, .15), 8), ((0, .98, .0), (.24, .14, .20), 9), ((0, 1.74, -.28), (.13, .12, .12), 10)]
    rocks = lambda p: np.min([boulder(p, c, r, 20 + n) for c, r, n in blocks], axis=0)
    def chest(p): d = rocks(p); return smax(d, -ball(p, (0, 1.21, .30), (.115, .135, .16)), .02)
    s.add("rocha", chest, lo, hi, 2.2, 300); s.add("musgo", lambda p: np.maximum(crust(chest, 31, 9, .02, .006)(p), (1.28 + .25 * noise(p, 7, 2) + .25 * np.clip(p[..., 2], 0, 1) * 2 - p[..., 1]) * .35), lo, hi, .9, 260); s.add("rocha_clara", crust(chest, 12, 14, .52, .003), lo, hi, 0)
    # Raizes que costuram as pedras e abracam o nucleo.
    R = [([(0, .86, .16), (.11, 1.02, .30), (.155, 1.20, .33), (.10, 1.36, .30), (.0, 1.42, .24)], .030), ([(.02, .86, .14), (-.12, 1.03, .30), (-.16, 1.21, .33), (-.11, 1.37, .30), (.0, 1.43, .22)], .030), ([(.44, 1.52, .04), (.30, 1.42, .22), (.16, 1.33, .31), (.05, 1.36, .30)], .024), ([(-.45, 1.53, .03), (-.31, 1.41, .22), (-.16, 1.31, .32)], .024), ([(.36, 1.05, -.05), (.30, 1.10, .17), (.16, 1.07, .30), (.03, 1.00, .28)], .022), ([(-.37, 1.06, -.05), (-.30, 1.12, .17), (-.16, 1.09, .30)], .022), ([(.05, .90, -.22), (.18, 1.2, -.36), (.24, 1.5, -.42), (.12, 1.74, -.38)], .032), ([(-.06, .90, -.22), (-.20, 1.2, -.36), (-.26, 1.52, -.44), (-.10, 1.76, -.38)], .032), ([(-.3, 1.3, -.28), (0, 1.38, -.48), (.3, 1.28, -.28)], .026)]
    roots = lambda p: np.min([curve(p, smooth(pts, 5), [w, w * 1.1, w * .9, w * .6]) for pts, w in R], axis=0); s.add("tronco", lambda p: bark(roots(p), p, (.2, 1, .1), 4, .006, 85), lo, hi, 1.6, 300)
    # Ancora de Elaris: cristal vivo dentro do peito, presa por um aro.
    s.add("seiva", lambda p: np.min([np.maximum(length((q := spin(p - A(c), a, 2))[..., [0, 2]]) - w * np.clip(1 - np.abs(q[..., 1]) / h, 0, 1) ** .6, np.abs(q[..., 1]) - h) * .7 for c, w, h, a in (((0, 1.215, .255), .046, .125, 0), ((.048, 1.17, .245), .030, .080, -28), ((-.050, 1.18, .245), .030, .085, 30), ((.02, 1.14, .275), .020, .052, -60))], axis=0), (-.2, 1.0, .1), (.2, 1.4, .42), .9, 150)
    s.add("tronco_claro", lambda p: torus(p, (0, 1.21, .295), 2, .128, .015) + .004 * np.sin(np.arctan2(p[..., 1] - 1.21, p[..., 0]) * 22), (-.2, 1.0, .1), (.2, 1.4, .42), .6, 170); s.add("seiva", lambda p: np.maximum(np.abs(rocks(p)) - .004, np.abs(noise(p, 13, 44)) * .05 - .0022 + .05 * np.clip(length(p - A((0, 1.2, .2))) - .30, 0, 1)), lo, hi, 0, 300)
    # Mata das costas: arvorezinhas, cogumelos e folhas.
    for i, (x, y, z, h, a) in enumerate(((.17, 1.70, -.30, .17, -14), (-.16, 1.76, -.33, .20, 12), (.33, 1.52, -.20, .12, -26), (-.36, 1.54, -.22, .13, 24), (.0, 1.84, -.34, .11, 3))):
        top = (x - h * math.sin(math.radians(a)), y + h, z - .02); s.add("tronco_claro", lambda p, a0=(x, y - .05, z), b0=top: cone(p, a0, b0, .017, .008), lo, hi, .15, 260)
    caps = [(.30, 1.20, .17, .034), (.345, 1.25, .12, .024), (-.33, 1.24, .15, .030), (.25, 1.60, -.06, .030), (-.27, 1.61, -.06, .034), (-.22, 1.655, -.10, .022)]
    s.add("cogumelo", lambda p: np.min([smax(ball(p, (x, y + .02, z), (r, r * .62, r)), -(p[..., 1] - y - .014), .003) for x, y, z, r in caps], axis=0), lo, hi, .35, 300); s.add("marfim", lambda p: np.min([cone(p, (x * .96, y - .02, z * .95), (x, y + .02, z), r * .30, r * .24) for x, y, z, r in caps], axis=0), lo, hi, .2, 300); return s
def cabeca():
    s = Sculpt("c", 5600, 1024, 230); lo, hi = (-.56, 1.08, -.16), (.56, 2.10, .52)
    def face(p):
        q = mirror(p); d = boulder(p, (0, 1.53, .24), (.155, .165, .150), 61, 9, .8); d = smin(d, cone(q, (.018, 1.605, .365), (.125, 1.625, .285), .034, .026), .018); d = smin(d, cone(p, (0, 1.59, .37), (0, 1.49, .405), .024, .034), .02); d = smin(d, ball(q, (.085, 1.485, .335), (.045, .036, .04)), .02)
        d = smax(d, -ball(q, (.064, 1.562, .375), (.034, .019, .045)), .008); return smax(d, -ball(p, (0, 1.425, .375), (.060, .014, .05)), .008)
    s.add("rocha", face, lo, hi, 1.7, 300); s.add("seiva", lambda p: ball(mirror(p), (.064, 1.560, .350), (.024, .014, .016)), lo, hi, .35, 300); s.add("musgo", lambda p: np.maximum(crust(face, 7, 15, .05, .006)(p), (1.60 - p[..., 1]) * .5), lo, hi, .5)
    brow = [(smooth([(.01, 1.625, .385), (.07, 1.645, .36), (.145, 1.63, .27), (.17, 1.56, .18)], 4), [.018, .024, .020, .012])]; s.add("tronco", lambda p: bark(curve(mirror(p), *brow[0]), p, (1, 0, 0), 2, .004, 120), lo, hi, .6, 280)
    # Galhada: dois galhos mestres com ramos.
    H = [([(.08, 1.66, .20), (.19, 1.79, .15), (.30, 1.86, .10), (.36, 1.97, .08), (.345, 2.07, .10)], [.036, .030, .024, .016, .006]), ([(.20, 1.795, .145), (.235, 1.90, .19), (.215, 1.99, .215)], [.020, .014, .004]), ([(.295, 1.86, .10), (.41, 1.88, .12), (.485, 1.95, .145)], [.019, .013, .004]), ([(.13, 1.73, .18), (.115, 1.82, .22), (.145, 1.90, .245)], [.016, .011, .004]), ([(.35, 1.95, .085), (.43, 2.00, .05), (.465, 2.07, .035)], [.013, .009, .003])]
    s.add("tronco", lambda p: bark(np.min([curve(mirror(p), smooth(a, 4), b) for a, b in H], axis=0), p, (.5, 1, 0), 5, .004, 110), lo, hi, 1.4, 330)
    # Barba de raizes.
    rng = np.random.default_rng(5); B = []
    for i in range(11): x = -.10 + .02 * i; L = .16 + .15 * (1 - abs(x) / .11) + rng.uniform(-.03, .03); B.append((smooth([(x, 1.445 - .02 * (1 - abs(x) / .1), .325 + .035 * (1 - abs(x) / .1)), (x * 1.15 + rng.uniform(-.01, .01), 1.445 - L * .45, .385), (x * .9 + rng.uniform(-.025, .025), 1.445 - L * .8, .365), (x * .7 + rng.uniform(-.03, .03), 1.445 - L, .385)], 3), [.017, .014, .009, .003]))
    s.add("tronco_claro", lambda p: bark(np.min([curve(p, a, b) for a, b in B], axis=0), p, (0, 1, 0), 8, .003, 130), lo, hi, 1.1, 320); s.add("rocha", lambda p: boulder(p, (0, 1.42, .10), (.13, .12, .13), 70), lo, hi, .5); return s
def pelve():
    s = Sculpt("p", 3600, 1024, 210); lo, hi = (-.40, .48, -.34), (.40, 1.00, .36); s.add("rocha", lambda p: np.minimum(boulder(p, (0, .82, 0), (.26, .13, .20), 81), np.minimum(boulder(mirror(p), (.21, .77, .01), (.13, .12, .14), 82), boulder(p, (0, .74, .12), (.12, .12, .10), 83))), lo, hi, 1.5)
    rng = np.random.default_rng(8); K = []
    for i in range(20): a = math.tau * i / 20; L = rng.uniform(.16, .32); x, z = .245 * math.sin(a), .205 * math.cos(a); K.append((smooth([(x * .9, .90, z * .9), (x * 1.12, .83, z * 1.14), (x * 1.1 + rng.uniform(-.02, .02), .90 - L * .7, z * 1.12), (x * 1.0 + rng.uniform(-.03, .03), .90 - L, z * 1.1)], 3), [.020, .019, .012, .004]))
    s.add("tronco", lambda p: bark(np.min([curve(p, a, b) for a, b in K] + [torus(p * A((1, 1, 1.18)), (0, .885, 0), 1, .252, .026)], axis=0), p, (0, 1, 0), 6, .004, 110), lo, hi, 1.4, 280); return s
def braco():
    s = Sculpt("b", 5200, 1024, 220); lo, hi = (.22, .80, -.32), (.90, 1.80, .34); rows = strands((.44, 1.42, .01), (.66, .94, .05), .105, 7, 2.2, .3, 11, .78); wood(s, rows, lo, hi, 1.4, 3)
    stone = lambda p: np.minimum(boulder(p, (.50, 1.47, .0), (.225, .185, .215), 91), np.minimum(boulder(p, (.64, 1.36, .05), (.13, .12, .14), 92), boulder(p, (.66, .95, .03), (.11, .10, .11), 93))); s.add("rocha", stone, lo, hi, 1.7, 260); s.add("musgo", lambda p: np.maximum(crust(stone, 5, 10, -.05, .007)(p), (1.50 + .2 * noise(p, 9, 3) - p[..., 1]) * .4), lo, hi, .6)
    s.add("seiva", lambda p: np.maximum(np.abs(stone(p)) - .004, np.abs(noise(p, 15, 48)) * .05 - .0020), lo, hi, 0, 260)
    s.add("tronco_claro", lambda p: np.min([curve(p, smooth(a, 4), [.016, .012, .004]) for a in ([(.55, 1.60, -.10), (.64, 1.70, -.16), (.68, 1.79, -.17)], [(.66, 1.50, -.05), (.77, 1.57, -.06), (.84, 1.66, -.05)])], axis=0), lo, hi, .3, 280); return s
def antebraco():
    s = Sculpt("a", 4200, 1024, 210); lo, hi = (.44, .42, -.18), (.94, 1.06, .32); wood(s, strands((.66, .97, .05), (.70, .50, .10), .125, 8, -2.4, .3, 21, .92), lo, hi, 1.5, 9); stone = lambda p: np.minimum(boulder(p, (.735, .74, .07), (.105, .17, .13), 95), boulder(p, (.63, .66, .13), (.08, .12, .085), 96)); s.add("rocha", stone, lo, hi, 1.1, 240); s.add("musgo", crust(stone, 6, 12, .12, .005), lo, hi, .3); s.add("seiva", lambda p: np.maximum(np.abs(stone(p)) - .004, np.abs(noise(p, 17, 49)) * .05 - .0020), lo, hi, 0, 240)
    s.add("cogumelo", lambda p: np.min([smax(ball(p, (x, y + .016, z), (r, r * .6, r)), -(p[..., 1] - y - .010), .003) for x, y, z, r in ((.82, .86, .06, .030), (.80, .90, .12, .022), (.845, .81, .10, .020))], axis=0), lo, hi, .2, 240); return s
def mao():
    s = Sculpt("m", 4200, 1024, 210); lo, hi = (.44, .06, -.16), (.98, .60, .40); s.add("rocha", lambda p: np.min([boulder(p, (.71, .40, .10), (.135, .12, .135), 97)] + [boulder(p, c, r, 100 + n, 9, .78) for n, (c, r) in enumerate((((.60, .30, .205), (.050, .085, .055)), ((.685, .285, .225), (.050, .090, .058)), ((.775, .295, .210), (.050, .085, .055)), ((.60, .185, .185), (.043, .065, .046)), ((.685, .165, .20), (.044, .070, .048)), ((.775, .18, .185), (.043, .065, .046)), ((.555, .33, .08), (.055, .075, .06)), ((.545, .235, .115), (.043, .062, .046))))], axis=0), lo, hi, 2.0, 260)
    s.add("tronco", lambda p: bark(np.min([curve(p, smooth(a, 4), [.018, .016, .010]) for a in ([(.68, .52, .02), (.80, .44, .06), (.79, .34, .17)], [(.72, .53, .17), (.69, .42, .24), (.685, .30, .28)], [(.62, .50, .05), (.56, .40, .08), (.55, .28, .14)])] + [torus(p, (.70, .505, .10), 1, .105, .022)], axis=0), p, (0, 1, 0), 4, .004, 110), lo, hi, 1.0, 250); s.add("seiva", lambda p: np.maximum(np.abs(boulder(p, (.71, .40, .10), (.135, .12, .135), 97)) - .004, np.abs(noise(p, 18, 50)) * .05 - .0022), lo, hi, 0, 250); return s
def coxa():
    s = Sculpt("x", 3000, 512, 200); lo, hi = (.04, .32, -.22), (.48, .88, .24); wood(s, strands((.22, .80, 0), (.26, .42, .03), .115, 7, 1.8, .25, 31, .9), lo, hi, 1.4, 7); stone = lambda p: np.minimum(boulder(p, (.285, .62, .06), (.10, .14, .10), 111), boulder(p, (.262, .42, .06), (.095, .085, .09), 112)); s.add("rocha", stone, lo, hi, 1.2); s.add("musgo", crust(stone, 8, 12, .15, .005), lo, hi, .3); return s
def canela():
    s = Sculpt("n", 3200, 512, 200); lo, hi = (.04, .04, -.22), (.52, .52, .28); stone = lambda p: np.min([boulder(p, (.27, .30, .03), (.125, .14, .13), 113), boulder(p, (.285, .18, .0), (.135, .11, .14), 114), boulder(p, (.25, .24, .12), (.07, .09, .06), 115)], axis=0); s.add("rocha", stone, lo, hi, 1.6, 230); s.add("tronco", lambda p: bark(np.min([curve(p, smooth(a, 4), [.022, .022, .016, .008]) for a in ([(.18, .44, .0), (.15, .32, .08), (.20, .20, .15), (.24, .08, .17)], [(.34, .44, .02), (.40, .30, .05), (.37, .16, .11), (.32, .07, .15)], [(.26, .44, -.08), (.24, .30, -.13), (.30, .16, -.15), (.33, .07, -.13)])], axis=0), p, (0, 1, 0), 5, .004, 100), lo, hi, 1.0); s.add("musgo", crust(stone, 9, 11, .10, .005), lo, hi, .4); return s
def pe():
    s = Sculpt("e", 2600, 512, 190); lo, hi = (.02, -.03, -.24), (.56, .24, .44); flat = lambda d, p: smax(d, -p[..., 1], .006); s.add("rocha", lambda p: flat(np.min([boulder(p, (.28, .09, .03), (.15, .10, .17), 121)] + [boulder(p, c, r, 122 + n, 8, .8) for n, (c, r) in enumerate((((.19, .05, .22), (.055, .055, .075)), ((.28, .055, .25), (.055, .058, .080)), ((.37, .05, .22), (.052, .052, .075))))], axis=0), p), lo, hi, 1.7); s.add("tronco", lambda p: flat(bark(np.min([curve(p, smooth(a, 4), [.024, .020, .008]) for a in ([(.16, .14, .0), (.09, .05, .08), (.06, .015, .17)], [(.40, .14, .0), (.47, .05, .07), (.51, .015, .15)], [(.28, .16, -.10), (.27, .05, -.17), (.25, .01, -.22)])], axis=0), p, (0, 0, 1), 6, .004, 100), p), lo, hi, .8); return s
ALL = [torso, cabeca, pelve, braco, antebraco, mao, coxa, canela, pe]
