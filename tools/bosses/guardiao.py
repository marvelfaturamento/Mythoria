"""Guardiao de Bronze: o automato da Camara do Sino Cego.

Torso em forma de sino rachado, tres circuitos ligados ao nucleo, rosto sem
olhos e um sino de ferro no lugar da mao direita. 2 m de altura, olhando para +Z.
"""
from forms import *
JOINTS = {"pelve": (0, .90, 0), "torso": (0, .96, 0), "cabeca": (0, 1.63, .05), "braco": (.47, 1.44, 0), "antebraco": (.575, 1.10, 0), "mao": (.60, .76, .04), "coxa": (.20, .84, 0), "canela": (.225, .50, .02), "pe": (.235, .13, 0)}
SINO = smooth([(.455, .985), (.445, 1.02), (.395, 1.08), (.365, 1.18), (.352, 1.30), (.335, 1.42), (.285, 1.53), (.18, 1.60), (.0, 1.625)], 5)


def sino(p):
    d = turn(p, (0, 0, 0), SINO + [(0, 1.55), (.15, 1.53), (.25, 1.47), (.295, 1.38), (.315, 1.2), (.35, 1.08), (.40, 1.0)])
    wide = p.copy(); return d
def torso():
    s = Sculpt("guardiao_torso", 9000, 1024, 230); lo, hi = (-.50, .93, -.50), (.50, 1.72, .50)
    shell = lambda p: sino(p * A((.94, 1, 1.06)))
    crack = [[(.05, 1.58), (.09, 1.50), (.06, 1.44), (.12, 1.36), (.10, 1.30)], [(.12, 1.36), (.18, 1.33)], [(-.22, .97), (-.20, 1.05), (-.25, 1.11), (-.21, 1.17)]]
    def body(p):
        d = shell(p); r = np.hypot(p[..., 0], p[..., 2]); d = smax(d, -drum(p, (0, 1.27, .36), 2, .118, .10), .006)
        for y, w in ((1.075, .007), (1.155, .0045), (1.43, .0045), (1.455, .003)): d = d + .009 * np.exp(-((p[..., 1] - y) / w) ** 2)
        return d + .012 * np.exp(-(np.maximum(np.min([line2(p, c, 0) for c in crack], axis=0), 0) / .005) ** 2) * (p[..., 2] > 0) + .0022 * noise(p, 34, 1) + .0035 * np.clip(noise(p, 15, 2) - .35, 0, 1)
    s.add("bronze_velho", body, lo, hi, 2.2, 300); s.add("verdete", crust(body, 4, 11, 0.39), lo, hi, 0)
    # Faixa de inscricoes: marcas de manutencao de Nhal.
    def runes(p):
        t = np.arctan2(p[..., 0], p[..., 2]); cell = np.floor(t / (math.tau / 36)); u = (t / (math.tau / 36) - cell - .5) * .072; v = p[..., 1] - 1.115; h = (np.sin(cell * 12.9898) * 43758.5) % 1; g = (np.sin(cell * 78.233) * 12543.1) % 1
        m = np.abs(u + .008 * (h - .5)) - .0028; m = np.where(h > .35, np.minimum(m, np.maximum(np.abs(v - .012 * (g - .5)) - .0028, np.abs(u) - .016)), m); m = np.where(g > .5, np.minimum(m, np.abs(np.hypot(u, v - .012) - .009) - .0025), np.minimum(m, np.abs(np.abs(u) + np.abs(v + .010) - .012) - .0025)); return np.maximum(np.maximum(m, np.abs(v) - .025), np.abs(shell(p)) - .004)
    s.add("nucleo", runes, lo, hi, 0, 330)
    def trim(p):
        q = p * A((.94, 1, 1.06)); d = torus(q, (0, 1.0, 0), 1, .449, .020); d = np.minimum(d, torus(q, (0, 1.195, 0), 1, .366, .010)); d = np.minimum(d, torus(q, (0, 1.56, 0), 1, .258, .013))
        d = np.minimum(d, torus(p, (0, 1.27, .372), 2, .128, .020)); d = np.minimum(d, torus(p, (0, 1.27, .385), 2, .100, .007)); return np.minimum(d, studs(p, around((0, 1.27, .385), 2, .128, 12), .0095))
    s.add("bronze_claro", trim, lo, hi, 1.6, 300); s.add("ferro_negro", lambda p: studs(p * A((.94, 1, 1.06)), around((0, 1.0, 0), 1, .467, 28) + around((0, 1.56, 0), 1, .27, 16), .010), lo, hi, .5, 300)
    # Nucleo atras da grade e engrenagem que o regula.
    s.add("nucleo", lambda p: ball(p, (0, 1.27, .315), (.074, .074, .045)), (-.1, 1.17, .24), (.1, 1.37, .38), .6, 90); s.add("ferro_negro", lambda p: np.minimum(gear(p, (0, 1.27, .345), 2, .100, 10, .010, .22, .70), np.minimum(np.maximum(np.minimum(np.abs(p[..., 0]), np.abs(p[..., 1] - 1.27)) - .0055, drum(p, (0, 1.27, .372), 2, .10, .007)), drum(p, (0, 1.27, .378), 2, .022, .010))), (-.13, 1.13, .30), (.13, 1.41, .42), .9, 150)
    # Os tres circuitos: saem do nucleo e dao a volta no sino ate a caldeira.
    def route(side): return smooth([(side * .115, 1.315, .375), (side * .22, 1.365, .335), (side * .335, 1.36, .19), (side * .385, 1.33, .0), (side * .31, 1.32, -.22), (side * .17, 1.34, -.35)], 5)
    low = smooth([(0, 1.15, .385), (0, 1.09, .425), (.0, 1.04, .455)], 4)
    pipes = lambda p: np.minimum(np.minimum(curve(p, route(1), [.020]), curve(p, route(-1), [.020])), curve(p, low, [.020]))
    s.add("bronze_claro", lambda p: np.maximum(pipes(p), .008 - np.abs(((p[..., 0] + p[..., 2] * .7 + p[..., 1]) * 13 % 1) - .5) * .05), lo, hi, 1.2, 280); s.add("nucleo", lambda p: pipes(p) + .0065, lo, hi, .6, 280)
    # Caldeira, chamines e valvulas nas costas.
    s.add("ferro_negro", lambda p: np.minimum(drum(mirror(p), (.0, 1.33, -.36), 1, .135, .17, .03), curve(mirror(p), [(.155, 1.30, -.34), (.19, 1.50, -.35), (.185, 1.70, -.37)], [.040, .038, .042])), (-.26, 1.1, -.52), (.26, 1.74, -.18), 1.1, 190); s.add("bronze_claro", lambda p: np.minimum(np.minimum(torus(p, (0, 1.22, -.36), 1, .136, .012), torus(p, (0, 1.44, -.36), 1, .136, .012)), np.minimum(torus(mirror(p), (.185, 1.70, -.37), 1, .042, .010), gear(p, (0, 1.33, -.50), 2, .065, 9, .010))), (-.26, 1.1, -.53), (.26, 1.74, -.18), .9, 220)
    # Colar de engrenagem onde o pescoco encaixa.
    s.add("bronze_claro", lambda p: gear(p, (0, 1.625, .02), 1, .165, 18, .018, .18, .55), (-.2, 1.58, -.18), (.2, 1.67, .22), .8, 170); return s
def cabeca():
    s = Sculpt("guardiao_cabeca", 3600, 1024, 210); lo, hi = (-.24, 1.58, -.22), (.24, 2.06, .28); c = (0, 1.775, .05)
    def helm(p):
        q = mirror(p); d = ball(q, c, (.128, .150, .138)); d = smin(d, drum(p, (0, 1.68, .055), 1, .105, .05, .02), .03); d = smax(d, -(p[..., 1] - 1.632), .008); d = smin(d, cone(p, (0, 1.90, .02), (0, 1.74, .198), .014, .016), .018)
        for y in (1.845, 1.70): d = d + .006 * np.exp(-((p[..., 1] - y) / .004) ** 2)
        return d + .0016 * noise(p, 46, 2)
    s.add("bronze_velho", helm, lo, hi, 1.5); s.add("verdete", crust(helm, 6, 15, 0.43, .002), lo, hi, 0)
    # Sem olhos: palpebras fechadas em metal e uma grade por onde sai a voz.
    def lids(p): q = mirror(p); d = ball(q, (.052, 1.775, .158), (.036, .020, .024)); return smax(d, -(np.abs(q[..., 1] - 1.768 - .22 * (q[..., 0] - .052) ** 2 * 10) - .0022), .002)
    s.add("bronze_claro", lambda p: np.minimum(lids(p), curve(mirror(p), smooth([(.006, 1.80, .190), (.045, 1.815, .176), (.095, 1.80, .125)], 4), [.010, .011, .007])), lo, hi, 1.0, 260)
    s.add("nucleo", lambda p: np.maximum(np.abs(p[..., 1] - 1.685) - .020, np.maximum(np.abs(p[..., 0]) - .045, np.abs(helm(p)) - .004)), lo, hi, 0, 260); s.add("ferro_negro", lambda p: np.min([cone(p, (x, 1.655, .168 - abs(x) * .28), (x, 1.715, .172 - abs(x) * .28), .0055, .0055) for x in (-.042, -.021, 0, .021, .042)], axis=0), lo, hi, .6, 260)
    # Aro dentado atras da cabeca e a argola por onde o sino pendia.
    s.add("bronze_claro", lambda p: gear(p, (0, 1.80, -.055), 2, .205, 22, .011, .17, .74), lo, hi, 1.1, 240); s.add("ferro_negro", lambda p: np.minimum(torus(p, (0, 1.965, .045), 2, .034, .012), drum(p, (0, 1.925, .045), 1, .030, .012)), lo, hi, .5, 220); return s
def pelve():
    s = Sculpt("guardiao_pelve", 3000, 512, 200); lo, hi = (-.36, .62, -.34), (.36, 1.02, .34)
    s.add("ferro_negro", lambda p: smin(drum(p, (0, .93, 0), 1, .215, .06, .02), smin(ball(p, (0, .84, 0), (.20, .09, .16)), ball(mirror(p), (.20, .84, 0), .095), .03), .03), lo, hi, .8); s.add("bronze_claro", lambda p: gear(p, (0, .955, 0), 1, .285, 26, .016, .14, .6), lo, hi, .9)
    def tasset(p):
        t = np.arctan2(p[..., 0], p[..., 2] * 1.12); n = np.round(t / (math.pi / 4)); a = t - n * math.pi / 4; r = np.hypot(p[..., 0], p[..., 2] * 1.12); y = p[..., 1]; R = .245 + .30 * (.92 - y) * .55; front = np.abs(n) % 4 == 0; w = np.where(front, .088, .070) - .05 * np.clip(.80 - y, 0, 1); low = np.where(front, .655, .735); d = np.maximum(np.maximum(np.abs(r - R) - .011, np.abs(a) * r - w), np.maximum(low + np.abs(a) * r * .6 - y, y - .925)); return d * .8
    s.add("bronze_velho", lambda p: tasset(p) + .0015 * noise(p, 40, 3), lo, hi, 1.5, 230); s.add("verdete", crust(tasset, 8, 13, 0.41, .002), lo, hi, 0); s.add("bronze_claro", lambda p: np.maximum(np.abs(tasset(p) + .010) - .004, np.abs(np.hypot(p[..., 0], p[..., 2] * 1.12) - .262 - .165 * (.92 - p[..., 1])) - .017), lo, hi, .7, 230); return s
def braco():
    s = Sculpt("guardiao_braco", 4200, 1024, 210); lo, hi = (.24, 1.02, -.28), (.80, 1.74, .28)
    q = lambda p: spin(p - A((.50, 1.47, 0)), 24, 2)
    def pad(p):
        u = q(p); d = None
        for i, (y, R) in enumerate(((.085, .135), (.015, .190), (-.060, .215))): e = turn(u, (0, 0, 0), smooth([(0, y + .085), (R * .55, y + .070), (R * .9, y + .020), (R, y - .040)], 4) + [(R * .93, y - .042), (R * .80, y + .008), (0, y + .05)]); d = e if d is None else np.minimum(d, e)
        return d + .0015 * noise(p, 36, 5)
    s.add("bronze_velho", pad, lo, hi, 1.8, 240); s.add("verdete", crust(pad, 3, 12, 0.39), lo, hi, 0); s.add("bronze_claro", lambda p: np.min([torus(q(p), (0, y, 0), 1, R, .010) for y, R in ((.045, .134), (-.025, .189), (-.100, .214))], axis=0), lo, hi, 1.2, 240)
    s.add("ferro_negro", lambda p: np.minimum(studs(q(p), around((0, -.085, 0), 1, .222, 14), .009), np.minimum(cone(p, (.47, 1.44, 0), (.57, 1.12, 0), .070, .058), ball(p, (.575, 1.10, 0), .080))), lo, hi, 1.0, 220)
    s.add("bronze_claro", lambda p: np.minimum(np.minimum(gear(p, (.66, 1.10, 0), 0, .078, 11, .014), gear(p, (.49, 1.10, 0), 0, .078, 11, .014)), turn(q(p), (0, 0, 0), [(0, .19), (.030, .185), (.040, .225), (.018, .27), (0, .30)])), lo, hi, .9, 230); s.add("fio_prata", lambda p: np.minimum(cone(p, (.50, 1.34, .085), (.575, 1.15, .085), .016, .016), cone(p, (.50, 1.34, -.085), (.575, 1.15, -.085), .016, .016)), lo, hi, .5); return s
def antebraco():
    s = Sculpt("guardiao_antebraco", 3000, 1024, 200); lo, hi = (.42, .72, -.19), (.78, 1.12, .22)
    def tube(p): q = p - A((.575, 1.10, 0)); ax = unit3((.025, -.34, .04)); t = q @ ax; r = length(q - t[..., None] * ax); return poly(np.stack([r, t], -1), [(0, .035), (.075, .035), (.108, .09), (.128, .20), (.118, .295), (.098, .325), (0, .325)])
    def body(p): d = tube(p); return d + .0016 * noise(p, 40, 4) + .008 * np.exp(-((np.abs(np.arctan2(p[..., 2] - .02, p[..., 0] - .59)) % (math.pi / 4) - math.pi / 8) / .035) ** 2)
    s.add("bronze_velho", body, lo, hi, 1.6); s.add("verdete", crust(body, 2, 14, 0.39, .002), lo, hi, 0); ax = unit3((.025, -.34, .04)); at = lambda t: tuple(A((.575, 1.10, 0)) + ax * t)
    def ring(p, t, R, r): q = p - A(at(t)); h = q @ ax; return np.hypot(length(q - h[..., None] * ax) - R, h) - r
    s.add("bronze_claro", lambda p: np.min([ring(p, .095, .108, .012), ring(p, .205, .127, .010), ring(p, .318, .101, .013)], axis=0), lo, hi, 1.1); s.add("nucleo", lambda p: np.maximum(np.abs(body(p)) - .004, np.maximum(np.abs((p - A(at(.15))) @ ax) - .028, np.abs(p[..., 0] - .58) - .010)), lo, hi, 0, 220); s.add("ferro_negro", lambda p: np.minimum(cone(p, (.50, 1.06, -.11), (.53, .84, -.10), .020, .020), cone(p, (.66, 1.06, -.11), (.68, .84, -.09), .020, .020)), lo, hi, .6); return s
def unit3(v): return A(v, float) / np.linalg.norm(v)
def garra():
    s = Sculpt("guardiao_garra", 2600, 512, 200); lo, hi = (.42, .46, -.14), (.78, .82, .26)
    s.add("ferro_negro", lambda p: np.minimum(drum(p, (.60, .755, .04), 1, .075, .030, .012), ball(p, (.60, .71, .045), (.085, .050, .075))), lo, hi, .8)
    def finger(p, a): r = spin(p - A((.60, .70, .045)), a, 1); return np.minimum(np.minimum(cone(r, (0, 0, .06), (0, -.07, .115), .030, .026), ball(r, (0, -.075, .118), .033)), cone(r, (0, -.08, .118), (0, -.185, .062), .027, .010))
    s.add("bronze_velho", lambda p: np.min([finger(p, a) for a in (0, 125, 235)], axis=0), lo, hi, 1.6); s.add("bronze_claro", lambda p: np.min([drum(spin(p - A((.60, .70, .045)), a, 1), (0, -.075, .118), 0, .020, .037, .004) for a in (0, 125, 235)] + [torus(p, (.60, .745, .042), 1, .080, .009)], axis=0), lo, hi, .9); return s
def martelo():
    """Mao direita: o sino de ferro com o badalo aceso."""
    s = Sculpt("guardiao_martelo", 3600, 1024, 220); lo, hi = (.32, .28, -.24), (.90, .84, .33); c = (.60, 0, .045); prof = smooth([(.0, .775), (.060, .765), (.105, .72), (.125, .62), (.145, .52), (.185, .44), (.215, .415)], 5) + [(.215, .395), (.185, .395), (.150, .44), (.112, .54), (.09, .66), (.0, .72)]
    def bell(p): d = turn(p, c, prof); return d + .0015 * noise(p, 34, 6) + np.sum([.007 * np.exp(-((p[..., 1] - y) / .004) ** 2) for y in (.50, .655)], axis=0)
    s.add("ferro_negro", bell, lo, hi, 1.7); s.add("bronze_claro", lambda p: np.minimum(np.minimum(torus(p, (.60, .405, .045), 1, .212, .014), torus(p, (.60, .705, .045), 1, .112, .010)), studs(p, around((.60, .575, .045), 1, .139, 8), .014)), lo, hi, 1.1); s.add("nucleo", lambda p: np.minimum(ball(p, (.60, .415, .045), (.060, .070, .060)), np.maximum(np.abs(bell(p)) - .004, np.maximum(np.abs(p[..., 1] - .575) - .008, -studs(p, around((.60, .575, .045), 1, .139, 8), .024)))), lo, hi, .7); s.add("bronze_velho", lambda p: np.minimum(cone(p, (.60, .70, .045), (.60, .47, .045), .016, .018), drum(p, (.60, .775, .043), 1, .070, .020, .006)), lo, hi, .5); return s
def coxa():
    s = Sculpt("guardiao_coxa", 2400, 512, 190); lo, hi = (.06, .42, -.17), (.38, .90, .19)
    s.add("ferro_negro", lambda p: np.minimum(cone(p, (.20, .84, 0), (.225, .50, .02), .072, .058), ball(p, (.225, .50, .02), .072)), lo, hi, .8)
    def plate(p): q = p - A((.212, .69, .012)); r = np.hypot(q[..., 0], q[..., 2]); d = np.abs(r - .100 - .10 * q[..., 1]) - .012; return np.maximum(np.maximum(d, np.abs(q[..., 1]) - .125), -(q[..., 2] + .035))
    s.add("bronze_velho", lambda p: plate(p) + .0014 * noise(p, 40, 7), lo, hi, 1.5); s.add("verdete", crust(plate, 9, 14, 0.39, .002), lo, hi, 0); s.add("bronze_claro", lambda p: np.minimum(np.minimum(gear(p, (.312, .50, .02), 0, .064, 9, .012), gear(p, (.138, .50, .02), 0, .064, 9, .012)), np.maximum(np.minimum(np.abs(p[..., 1] - .812), np.abs(p[..., 1] - .570)) - .009, plate(p) - .006)), lo, hi, .9); return s
def canela():
    s = Sculpt("guardiao_canela", 3000, 512, 200); lo, hi = (.02, .08, -.22), (.45, .60, .24)
    def greave(p): q = p - A((.23, 0, .005)); r = np.hypot(q[..., 0], q[..., 2] * .94); return poly(np.stack([r, p[..., 1]], -1), smooth([(.070, .475), (.108, .44), (.126, .34), (.135, .24), (.158, .165), (.166, .14)], 4) + [(.0, .14), (.0, .475)])
    s.add("bronze_velho", lambda p: greave(p) + .0015 * noise(p, 38, 8) + .006 * np.exp(-((p[..., 0] - .23) / .005) ** 2) * (p[..., 2] > 0), lo, hi, 1.7); s.add("verdete", crust(greave, 5, 12, 0.37, .0022), lo, hi, 0); s.add("bronze_claro", lambda p: np.min([torus(p * A((1, 1, .94)), (.23, y, .005), 1, R, .010) for y, R in ((.15, .164), (.235, .137), (.435, .109))], axis=0), lo, hi, 1.0)
    s.add("bronze_claro", lambda p: smax(ball(p, (.228, .50, .078), (.066, .080, .042)), -ball(p, (.228, .50, .125), (.030, .036, .03)), .006), lo, hi, .7); s.add("nucleo", lambda p: ball(p, (.228, .50, .100), (.022, .026, .012)), lo, hi, .3); s.add("ferro_negro", lambda p: np.minimum(cone(p, (.17, .44, -.11), (.17, .19, -.13), .020, .020), cone(p, (.29, .44, -.11), (.29, .19, -.13), .020, .020)), lo, hi, .6); return s
def pe():
    s = Sculpt("guardiao_pe", 1700, 512, 180); lo, hi = (.06, -.02, -.20), (.42, .18, .36)
    def sole(p): q = p - A((.238, 0, .05)); w = .098 + .020 * np.clip(q[..., 2] / .2, -1, 1); d = np.maximum(np.maximum(np.abs(q[..., 0]) - w, np.abs(q[..., 2]) - .205), p[..., 1] - .130 + .36 * np.clip(q[..., 2] + .02, 0, 1)); return smax(d, -p[..., 1], .006)
    s.add("bronze_velho", lambda p: sole(p) + .0015 * noise(p, 40, 9) + .010 * np.exp(-((np.abs((p[..., 2] - .06) % .07 - .035)) / .004) ** 2) * (p[..., 2] > .05), lo, hi, 1.5); s.add("ferro_negro", lambda p: np.minimum(box(p, (.238, .016, .05), (.126, .016, .215), .008), ball(p, (.235, .135, 0), .060)), lo, hi, .8); s.add("bronze_claro", lambda p: studs(p, [(.238 + x, .045, .262) for x in (-.07, -.035, 0, .035, .07)], .013), lo, hi, .4); return s
ALL = [torso, cabeca, pelve, braco, antebraco, garra, martelo, coxa, canela, pe]
