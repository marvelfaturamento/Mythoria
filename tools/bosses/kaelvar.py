"""Kaelvar, o Portador do Abismo.

Antigo comandante da Vigilia: placas escuras com filete de prata, a Ancora do
Limiar cravada no peito e rachaduras violeta que saem dela. 2 m, olhando para +Z.
"""
from forms import *
JOINTS = {"pelve": (0, 1.02, 0), "torso": (0, 1.10, 0), "cabeca": (0, 1.625, .01), "braco": (.245, 1.52, -.01), "antebraco": (.315, 1.225, -.02), "mao": (.345, .955, .03), "coxa": (.112, .99, 0), "canela": (.135, .56, .015), "pe": (.145, .115, -.01)}


def veins(body, p, seed, f=14, w=.0016, c=(0, 1.38, .15), R=.20): return np.maximum(np.abs(body(p)) - .0035, np.abs(noise(p, f, seed)) * .05 - w + .05 * np.clip(length(p - A(c)) - R, 0, 1))
def loft(p, rows, k=.0):
    """Corpo por secoes elipticas: (altura, meia largura, meia profundidade, z)."""
    rows = sorted(rows); y = p[..., 1]; H = [r[0] for r in rows]; a, b, z = [np.interp(y, H, [r[i] for r in rows]) for i in (1, 2, 3)]; q = np.sqrt((p[..., 0] / a) ** 2 + ((p[..., 2] - z) / b) ** 2); d = (q - 1) * np.minimum(a, b) * .9; return smax(d, np.maximum(H[0] - y, y - H[-1]), .012)
TRONCO = [(1.06, .135, .100, .0), (1.14, .140, .105, .005), (1.24, .165, .122, .010), (1.36, .200, .145, .012), (1.46, .205, .140, .002), (1.54, .170, .115, -.012), (1.60, .095, .085, -.012)]


def torso():
    s = Sculpt("t", 8600, 1024, 240); lo, hi = (-.34, 1.02, -.30), (.34, 1.84, .34); base = lambda p: loft(p, TRONCO)
    def cuir(p):
        q = mirror(p); d = base(p) - .014; d = smin(d, ball(q, (.085, 1.40, .095), (.095, .085, .070)), .03); d = smax(d, 1.215 + .10 * q[..., 0] - p[..., 1], .006); d = smax(d, p[..., 1] - 1.575, .006); d = d + .006 * np.exp(-((q[..., 0] - .11 - .35 * (p[..., 1] - 1.30)) / .0035) ** 2) * (p[..., 2] > 0); return smax(d, -drum(p, (0, 1.385, .165), 2, .066, .035), .005)
    s.add("placa_noite", cuir, lo, hi, 1.8, 300); s.add("limiar", lambda p: veins(cuir, p, 51, 15, .0022), lo, hi, 0, 300)
    # Abdome em laminas sobrepostas.
    def belly(p):
        y = p[..., 1]; k = np.clip(np.floor((y - 1.075) / .038), 0, 4); t = (y - 1.075) / .038 - k; d = base(p) - .012 - .010 * (1 - t); return np.maximum(d, np.maximum(1.072 - y, y - 1.262 - .10 * np.abs(p[..., 0])))
    s.add("aco_escuro", belly, lo, hi, 1.1, 280); s.add("pano_noite", lambda p: np.minimum(base(p), drum(p, (0, 1.61, -.005), 1, .066, .05, .01)), lo, hi, .3)
    filet = [smooth([(0, 1.505), (.035, 1.48), (.10, 1.50), (.165, 1.47), (.185, 1.40), (.160, 1.30), (.10, 1.255), (.045, 1.262), (0, 1.235)], 6), smooth([(.075, 1.44), (.115, 1.455), (.145, 1.42), (.125, 1.385), (.10, 1.40), (.112, 1.42)], 5), smooth([(.085, 1.325), (.12, 1.34), (.135, 1.31), (.11, 1.285), (.075, 1.29)], 5)]
    s.add("fio_prata", lambda p: np.maximum(np.min([line2(mirror(p), q, w) for q, w in zip(filet, (.0045, .0030, .0030))], axis=0), np.maximum(np.abs(cuir(p)) - .0055, -p[..., 2])), lo, hi, .5, 320)
    # Ancora do Limiar: aro quebrado, garras cravadas na placa e o nucleo.
    c = (0, 1.385, .178)
    def anchor(p):
        q = p - A(c); d = torus(p, c, 2, .068, .0115)
        claws = np.min([cone(p, tuple(A(c) + A((math.cos(a) * .070, math.sin(a) * .070, .006))), tuple(A(c) + A((math.cos(a + .25) * .125, math.sin(a + .25) * .125, -.030))), .012, .003) for a in np.radians((30, 90, 150, 210, 270, 330))], axis=0); return np.minimum(np.minimum(d, claws), torus(p, tuple(A(c) + A((0, 0, .004))), 2, .043, .0055))
    s.add("fio_prata", anchor, (-.18, 1.22, .06), (.18, 1.56, .28), 1.2, 200); s.add("limiar", lambda p: np.minimum(ball(p, tuple(A(c) + A((0, 0, -.012))), (.036, .036, .026)), np.abs(ball(p, tuple(A(c) + A((0, 0, -.016))), (.060, .060, .012))) - .002), (-.18, 1.22, .06), (.18, 1.56, .28), .6, 140)
    # Gola alta, fecho e costas.
    def collar(p): r = np.hypot(p[..., 0], (p[..., 2] + .020) * 1.05); R = .108 + .35 * np.clip(p[..., 1] - 1.56, 0, 1); t = np.abs(np.arctan2(p[..., 0], p[..., 2])); return np.maximum(np.maximum(np.abs(r - R) - .007, 1.545 - p[..., 1]), np.maximum(p[..., 1] - 1.635 - .085 * np.clip((t - .5) / 1.5, 0, 1) - .012 * np.cos(t * 9), .030 * (1 - t / .42)))
    s.add("placa_noite", collar, lo, hi, .8, 300); s.add("fio_prata", lambda p: np.maximum(np.abs(collar(p)) - .003, 1.627 + .085 * np.clip((np.abs(np.arctan2(p[..., 0], p[..., 2])) - .5) / 1.5, 0, 1) + .012 * np.cos(np.arctan2(p[..., 0], p[..., 2]) * 9) - .010 - p[..., 1]), lo, hi, .3, 320)
    s.add("aco_escuro", lambda p: np.min([cone(p, (0, y, -.118 - .02 * math.sin((y - 1.1) * 7)), (0, y + .03, -.165 - .03 * math.sin((y - 1.1) * 7)), .020, .004) for y in np.arange(1.14, 1.54, .05)], axis=0), lo, hi, .5, 260); s.add("fio_prata", lambda p: np.minimum(ball(mirror(p), (.155, 1.525, .095), (.026, .026, .012)), np.abs(ball(mirror(p), (.155, 1.525, .100), (.017, .017, .012))) - .002), lo, hi, .3, 280); return s
def cabeca():
    s = Sculpt("c", 9000, 1024, 270); lo, hi = (-.21, 1.50, -.22), (.21, 2.10, .24)
    def face(p):
        q = mirror(p); d = ball(p, (0, 1.805, -.005), (.078, .100, .098)); d = smin(d, cone(p, (0, 1.77, .045), (0, 1.695, .070), .058, .027), .035); d = smin(d, cone(q, (.040, 1.765, .068), (.064, 1.775, .020), .018, .016), .018); d = smin(d, cone(q, (.046, 1.735, .02), (.022, 1.690, .070), .022, .016), .02)
        d = smin(d, cone(p, (0, 1.815, .088), (0, 1.765, .112), .0085, .0120), .010); d = smin(d, ball(q, (.010, 1.762, .100), (.0085, .007, .009)), .006); d = smin(d, cone(q, (.008, 1.822, .092), (.050, 1.830, .066), .0105, .008), .010); d = smax(d, -ball(q, (.031, 1.803, .100), (.0185, .0105, .020)), .007); d = smin(d, ball(q, (.031, 1.802, .074), (.0155, .0125, .0125)), .002)
        d = smin(d, ball(p, (0, 1.735, .088), (.021, .0055, .012)), .005); d = smin(d, ball(p, (0, 1.724, .088), (.017, .0060, .011)), .004); d = smax(d, -cone(q, (0, 1.7298, .106), (.020, 1.7290, .092), .0016, .0010), .002); d = smax(d, -ball(q, (.046, 1.748, .070), (.012, .020, .010)), .014); d = smin(d, ball(p, (0, 1.700, .082), (.017, .012, .012)), .010); d = smin(d, ball(q, (.082, 1.785, -.012), (.007, .026, .016)), .006); return smin(d, cone(p, (0, 1.72, -.015), (0, 1.60, -.015), .050, .056), .02)
    s.add("pele_cinza", face, lo, hi, 4.2, 360); s.add("limiar", lambda p: np.minimum(ball(mirror(p), (.031, 1.802, .0785), (.0088, .0078, .0090)), np.maximum(np.abs(face(p)) - .0028, np.maximum(np.abs(noise(p, 30, 62)) * .03 - .0011, np.maximum(-p[..., 0] - .0 + .004, np.abs(p[..., 1] - 1.765) - .065)))), lo, hi, .2, 330)
    # Cabelo longo e barba rala, em mechas.
    rng = np.random.default_rng(3); H = []
    for i in range(46):
        a = math.radians(rng.uniform(62, 298)); up = rng.uniform(.05, .95); x, z = math.sin(a), math.cos(a); r0 = math.sqrt(1 - (up * .96) ** 2); A0 = A((x * .078 * r0, 1.812 + .100 * up, z * .098 * r0 - .006)); L = rng.uniform(.20, .30) * (1.1 if z < 0 else .9); o = A((x * .105, 0, z * .118 - .012)); H.append((smooth([tuple(A0), (o[0] * 1.0, 1.80, o[2]), (o[0] * 1.08 + rng.uniform(-.01, .01), 1.80 - L * .55, o[2] * 1.02 - .01), (o[0] * .95 + rng.uniform(-.02, .02), 1.80 - L, o[2] - .012)], 3), [.014, .019, .015, .003]))
    for i in range(16): a = math.radians(-70 + 140 * i / 15); x = math.sin(a); H.append((smooth([(x * .030, 1.905 - .012 * abs(x), .052), (x * .075, 1.900, .020), (x * .100, 1.82, -.020), (x * .108, 1.72, -.035), (x * .100 + rng.uniform(-.01, .01), 1.62 + rng.uniform(-.03, .03), -.040)], 3), [.012, .016, .015, .012, .003]))
    hair = lambda p: np.min([curve(p, a, b, None) for a, b in H], axis=0) + .0022 * np.sin(p[..., 0] * 420 + 9 * noise(p, 12, 4)); cap = lambda p: smax(ball(p, (0, 1.815, -.014), (.086, .104, .102)), p[..., 2] - .040 + .55 * (1.86 - p[..., 1]), .01)
    s.add("cabelo_cinza", lambda p: np.minimum(hair(p), cap(p) + .0025 * np.sin(p[..., 0] * 300)), lo, hi, 1.9, 300); rb = []
    for i in range(17): x = -.040 + .005 * i; rb.append((smooth([(x, 1.712 - .004 * abs(i - 8), .080 - abs(x) * .55), (x * .9, 1.690, .088 - abs(x) * .6), (x * .55, 1.655 + abs(x) * .5, .086 - abs(x) * .4)], 3), [.0065, .006, .0015]))
    s.add("cabelo_cinza", lambda p: np.minimum(np.min([curve(p, a, b) for a, b in rb], axis=0), np.minimum(curve(mirror(p), smooth([(.004, 1.7475, .106), (.020, 1.745, .099), (.030, 1.725, .084)], 3), [.005, .005, .002]), curve(mirror(p), [(.010, 1.826, .101), (.034, 1.834, .087), (.053, 1.826, .066)], [.0032, .0044, .0020]))), lo, hi, .8, 330)
    # Coroa partida da Vigilia: pontas desiguais, uma delas quebrada.
    def crown(p):
        t = np.arctan2(p[..., 0], p[..., 2] + .008); q = p - A((0, 1.868, -.008)); r = np.hypot(q[..., 0] * 1.12, q[..., 2] * .98); n = 9; c = np.abs(((t / math.tau * n) % 1) - .5) * 2; k = np.floor((t / math.tau * n) % n); tall = np.array([.100, .062, .085, .055, .070, .060, .020, .066, .050])[k.astype(int) % n]; top = .012 + tall * np.clip(1 - c * 1.25, 0, 1) ** 1.1; y = q[..., 1] + .10 * q[..., 2]; return np.maximum(np.maximum(np.abs(r - .106 - .30 * np.clip(y, 0, 1)) - .0050, y - top), -.014 - y) * .7
    s.add("aco_escuro", crown, lo, hi, 1.1, 330); s.add("fio_prata", lambda p: np.maximum(np.abs(crown(p)) - .0025, np.abs(p[..., 1] - 1.866 + .10 * (p[..., 2] + .008)) - .0045), lo, hi, .3, 330); s.add("limiar", lambda p: ball(p, (0, 1.868, .102), (.0085, .013, .006)), lo, hi, .1, 330); return s
def pelve():
    s = Sculpt("p", 5200, 1024, 230); lo, hi = (-.32, .46, -.26), (.32, 1.12, .28); s.add("pano_noite", lambda p: smin(ball(p, (0, 1.00, 0), (.150, .090, .115)), ball(mirror(p), (.10, .96, 0), .088), .03), lo, hi, .4); s.add("aco_escuro", lambda p: np.maximum(np.abs(np.hypot(p[..., 0] / .158, p[..., 2] / .122) - 1) * .12 - .010, np.abs(p[..., 1] - 1.055) - .024), lo, hi, .6)
    s.add("fio_prata", lambda p: np.minimum(smax(ball(p, (0, 1.055, .128), (.044, .040, .016)), -ball(p, (0, 1.055, .145), (.026, .024, .012)), .003), np.min([ball(mirror(p), (.145 * math.sin(a), 1.055, .128 * math.cos(a)), .0085) for a in (.5, .85, 1.2, 1.6, 2.0, 2.4)], axis=0)), lo, hi, .5, 260); s.add("limiar", lambda p: ball(p, (0, 1.055, .134), (.016, .015, .008)), lo, hi, .1, 260)
    def hip(p):
        q = mirror(p); out = []
        for i in range(3): c = A((.150 + .022 * i, 1.005 - .070 * i, .020)); r = spin(q - c, 15, 2); rad = np.hypot(r[..., 0] + .10, r[..., 2]); out.append(np.maximum(np.maximum(np.abs(rad - .128) - .007, np.abs(r[..., 1]) - .047), np.maximum(-r[..., 0] - .035, np.abs(r[..., 2]) - .105 + .25 * np.clip(-r[..., 1], 0, 1))))
        return np.min(out, axis=0)
    s.add("placa_noite", hip, lo, hi, 1.4, 260); s.add("fio_prata", lambda p: np.maximum(np.abs(hip(p)) - .003, .0385 - np.abs(((np.abs(p[..., 1] - 1.005 + .0) + .035) % .070) - .035) - .0035), lo, hi, .3, 280)
    def cloth(p, z, y0, w, seed): x = p[..., 0]; y = p[..., 1]; fold = .012 * np.sin(x * 52 + seed) * np.clip((1.02 - y) * 3, 0, 1); zz = z * (1 + .35 * np.clip(1.02 - y, 0, 1)) + np.sign(z) * fold; hem = y0 + .018 * np.sin(x * 95 + seed) + .012 * np.sin(x * 190); return np.maximum(np.maximum(np.abs(p[..., 2] - zz) - .0045, np.abs(x) - w - .05 * (1.02 - y)), np.maximum(hem - y, y - 1.045)) * .8
    both = lambda p: np.minimum(cloth(p, .132, .52, .070, 1), cloth(p, -.125, .50, .095, 2)); s.add("pano_rubro", both, lo, hi, 1.2, 260); s.add("fio_prata", lambda p: np.maximum(np.abs(both(p)) - .0025, np.maximum(np.abs(np.abs(p[..., 0]) - .060 - .05 * (1.02 - p[..., 1])) - .0035, -p[..., 2])), lo, hi, .25, 260); return s
def braco():
    s = Sculpt("b", 5200, 1024, 240); lo, hi = (.10, 1.16, -.20), (.54, 1.80, .20); arm = lambda p: smin(cone(p, (.245, 1.52, -.01), (.315, 1.225, -.02), .058, .046), ball(p, (.262, 1.44, -.008), (.062, .075, .062)), .02); s.add("pano_noite", arm, lo, hi, .4); s.add("aco_escuro", lambda p: np.maximum(arm(p) - .010, np.maximum(1.275 - p[..., 1], p[..., 1] - 1.425)) + .004 * np.exp(-((p[..., 1] - 1.35) / .003) ** 2), lo, hi, .7)
    def pad(p):
        u = spin(p - A((.265, 1.535, -.01)), 28, 2); out = []
        for i, (y, R, lift) in enumerate(((.040, .098, 0), (-.012, .118, .010), (-.062, .128, .020))): r = length((u - A((lift, y - .045, 0))) * A((1, 1.05, .95))); d = np.maximum(np.abs(r - R) - .0065, -(u[..., 1] - y + .040 - .30 * np.clip(np.abs(u[..., 2]) - .02, 0, 1) * .5)); out.append(np.maximum(d, -u[..., 0] - .055))
        d = np.min(out, axis=0); return d
    blade = lambda p: np.min([curve(p, smooth(a, 5), [.020, .019, .012, .002]) for a in ([(.30, 1.60, .02), (.37, 1.66, .01), (.42, 1.725, -.01), (.435, 1.795, -.03)], [(.35, 1.56, .02), (.42, 1.595, .01), (.475, 1.65, -.01), (.50, 1.715, -.03)], [(.37, 1.50, .01), (.44, 1.515, .0), (.495, 1.555, -.02), (.525, 1.61, -.04)])], axis=0)
    s.add("placa_noite", lambda p: pad(p), lo, hi, 1.8, 290); s.add("fio_prata", lambda p: np.maximum(np.abs(pad(p) - .002) - .004, np.min([np.abs(spin(p - A((.265, 1.535, -.01)), 28, 2)[..., 1] - y + .030 - .15 * np.clip(np.abs(p[..., 2] + .01) - .02, 0, 1)) for y in (.040, -.012, -.062)], axis=0) - .0055), lo, hi, .6, 300); s.add("aco_escuro", blade, lo, hi, 1.1, 280); s.add("limiar", lambda p: np.maximum(np.abs(pad(p)) - .0075, np.abs(noise(p, 20, 66)) * .05 - .0018), lo, hi, 0, 300)
    s.add("fio_prata", lambda p: np.minimum(ball(p, (.345, 1.52, .080), (.026, .032, .014)), np.abs(torus(p, (.345, 1.52, .084), 2, .030, .004)) - .001), lo, hi, .3, 260); return s
def antebraco():
    s = Sculpt("a", 3400, 1024, 220); lo, hi = (.19, .90, -.17), (.47, 1.34, .17); ax = unit3((.03, -.27, .05)); O = A((.315, 1.225, -.02)); hh = lambda p: (p - O) @ ax; rr = lambda p: length(p - O - hh(p)[..., None] * ax)
    guard = lambda p: poly(np.stack([rr(p), hh(p)], -1), [(0, .035), (.046, .035), (.062, .06), (.060, .13), (.048, .22), (.060, .262), (.0, .262)]); s.add("placa_noite", lambda p: guard(p) + .005 * np.exp(-((hh(p) - .10) / .0035) ** 2), lo, hi, 1.3); s.add("limiar", lambda p: np.maximum(np.abs(guard(p)) - .0035, np.abs(noise(p, 22, 67)) * .05 - .0018), lo, hi, 0, 260); s.add("fio_prata", lambda p: np.minimum(np.maximum(np.abs(guard(p)) - .0035, np.minimum(np.abs(hh(p) - .048), np.abs(hh(p) - .250)) - .0050), np.abs(torus(p, (.345, 1.11, .035), 2, .018, .003)) - .0005), lo, hi, .5, 260)
    s.add("aco_escuro", lambda p: np.minimum(smax(ball(p, (.322, 1.225, -.030), (.056, .060, .058)), -ball(p, (.322, 1.225, .045), (.05, .05, .03)), .01), np.min([cone(p, tuple(O + ax * t + A((.045, 0, -.030))), tuple(O + ax * (t - .055) + A((.085, 0, -.095))), .013, .002) for t in (.07, .12, .17)], axis=0)), lo, hi, .9); return s
def unit3(v): return A(v, float) / np.linalg.norm(v)
def grip(p):
    """Punho fechado em volta de um eixo ao longo de Z."""
    c = A((.350, .905, .045)); q = p - c; d = ball(p, (.346, .925, .035), (.034, .046, .046))
    for i, z in enumerate((-.032, -.011, .010, .031)):
        r = curve(q, smooth([(.022, .020, z), (.036, -.010, z), (.022, -.036, z), (-.006, -.036, z), (-.014, -.016, z)], 3), [.0125, .0125, .0115, .0100]); d = np.minimum(d, r)
    return np.minimum(d, curve(q, smooth([(-.018, .018, .040), (-.030, -.006, .044), (-.016, -.030, .036), (.006, -.040, .028)], 3), [.014, .0135, .011]))
def mao():
    s = Sculpt("m", 2400, 512, 200); lo, hi = (.25, .82, -.08), (.45, 1.02, .16); s.add("aco_escuro", grip, lo, hi, 1.5); s.add("placa_noite", lambda p: smax(ball(p, (.362, .935, .040), (.034, .046, .054)), .358 - p[..., 0], .004), lo, hi, .7); s.add("fio_prata", lambda p: np.min([ball(p, (.388, .918 - .004 * i, .045 + z), .0075) for i, z in enumerate((-.032, -.011, .010, .031))], axis=0), lo, hi, .3, 220); return s
def mao_espada():
    """Mesmo punho, com a espada da antiga Vigilia rachada pelo Limiar."""
    s = Sculpt("me", 5200, 1024, 300); lo, hi = (.14, .74, -.40), (.56, 1.07, 1.42); s.add("aco_escuro", grip, (.25, .82, -.08), (.45, 1.02, .16), .8, 170); s.add("placa_noite", lambda p: smax(ball(p, (.362, .935, .040), (.034, .046, .054)), .358 - p[..., 0], .004), (.25, .82, -.08), (.45, 1.02, .16), .4, 150)
    # eixo da lamina em +Z: u = altura da lamina, v = espessura, t = comprimento
    T = lambda p: np.stack([p[..., 1] - .893, p[..., 2] - .17, p[..., 0] - .352], -1); edge = [(-.045, 0), (-.062, .10), (-.048, .22), (-.052, .50), (-.046, .80), (-.040, 1.02), (-.012, 1.20), (.004, 1.235), (.030, 1.12), (.046, .95), (.052, .70), (.050, .42), (.070, .30), (.050, .20), (.058, .08), (.045, 0)]
    notch = lambda q: np.min([length((q[..., :2] - A(c)) * A(k)) - r for c, k, r in (((.055, .60), (1, .6), .014), ((-.055, .74), (1, .7), .013), ((.050, .84), (1, .5), .010))], axis=0)
    def blade(p): q = T(p); d, inner = slab(q, edge, .014, .42, .016, .0045 * np.exp(-(q[..., 0] / .010) ** 2) * (q[..., 1] < .85)); return np.maximum(d, -notch(q) * .7)
    s.add("aco_forjado", blade, lo, hi, 1.8, 420); crack = [[(0, .0), (.006, .16), (-.008, .30), (.010, .46), (-.004, .62), (.012, .78), (0, .95)], [(.010, .46), (.035, .53), (.050, .60)], [(-.008, .30), (-.03, .36), (-.045, .44)], [(.012, .78), (.032, .83)], [(-.004, .62), (-.034, .69), (-.05, .74)]]
    s.add("limiar", lambda p: np.maximum(np.min([line2(T(p), q, .0042) for q in crack], axis=0), np.abs(p[..., 0] - .352) - .0125), lo, hi, .25, 420)
    s.add("placa_noite", lambda p: np.min([curve(T(p), smooth(a, 5), [.020, .017, .012, .004]) for a in ([(0, -.01, 0), (.07, -.005, 0), (.125, .03, 0), (.150, .09, 0)], [(0, -.01, 0), (-.07, -.005, 0), (-.125, .03, 0), (-.150, .09, 0)])], axis=0), lo, hi, .6, 380); s.add("fio_prata", lambda p: np.minimum(torus(p, (.352, .893, .168), 0, .030, .008), np.minimum(ball(p, (.352, .893, -.235), (.022, .026, .026)), np.min([torus(p, (.352, .893, z), 2, .0175, .004) for z in (-.20, -.07, .135)], axis=0))), lo, hi, .5, 420); s.add("limiar", lambda p: ball(p, (.352, .893, .168), (.019, .019, .019)), lo, hi, .15, 420); s.add("couro_escuro", lambda p: cone(p, (.352, .893, -.22), (.352, .893, .15), .0150, .0155) + .0022 * np.sin(p[..., 2] * 190 + np.arctan2(p[..., 1] - .893, p[..., 0] - .352)), lo, hi, .4, 420); return s
def coxa():
    s = Sculpt("x", 2600, 512, 210); lo, hi = (-.02, .48, -.14), (.26, 1.04, .16); leg = lambda p: smin(cone(p, (.112, .98, 0), (.135, .56, .015), .085, .054), ball(p, (.118, .85, .010), (.086, .13, .088)), .03); s.add("pano_noite", leg, lo, hi, .6)
    def cuis(p): y = p[..., 1]; return np.maximum(np.maximum(np.abs(leg(p) - .010) - .006, np.maximum(.640 - y, y - .90 + .5 * np.abs(p[..., 0] - .12))), -(p[..., 2] + .015))
    s.add("placa_noite", cuis, lo, hi, 1.3, 240); s.add("fio_prata", lambda p: np.maximum(np.abs(cuis(p)) - .003, np.abs(p[..., 1] - .890 + .5 * np.abs(p[..., 0] - .12)) - .005), lo, hi, .3, 240); return s
def canela():
    s = Sculpt("n", 3200, 512, 220); lo, hi = (.02, .08, -.14), (.27, .68, .17); leg = lambda p: smin(cone(p, (.135, .56, .015), (.145, .12, -.01), .050, .038), ball(p, (.138, .41, -.018), (.056, .11, .060)), .03); s.add("pano_noite", leg, lo, hi, .3)
    def greave(p): y = p[..., 1]; return np.maximum(leg(p) - .014 - .010 * np.exp(-((p[..., 0] - .14) / .010) ** 2) * (p[..., 2] > 0), np.maximum(.125 - y, y - .50 - .3 * np.clip(p[..., 2], 0, 1)))
    s.add("placa_noite", greave, lo, hi, 1.3, 240); knee = lambda p: np.minimum(smax(ball(p, (.136, .565, .050), (.055, .070, .040)), -ball(p, (.136, .565, .015), (.050, .062, .034)), .005), cone(p, (.136, .60, .080), (.136, .665, .105), .020, .003)); s.add("aco_escuro", knee, lo, hi, .8, 240); s.add("fio_prata", lambda p: np.minimum(ball(p, (.136, .565, .090), (.016, .020, .008)), np.maximum(np.abs(greave(p)) - .003, np.abs(p[..., 1] - .15) - .006)), lo, hi, .3, 240); s.add("limiar", lambda p: np.maximum(np.abs(greave(p)) - .0035, np.abs(noise(p, 22, 69)) * .05 - .0016), lo, hi, 0, 240); return s
def pe():
    s = Sculpt("e", 1800, 512, 200); lo, hi = (.04, -.02, -.14), (.26, .17, .28)
    def sab(p): z = p[..., 2]; w = np.interp(z, [-.09, .0, .10, .19, .245], [.040, .046, .056, .040, .004]); h = np.interp(z, [-.09, -.01, .08, .17, .245], [.100, .125, .085, .048, .018]); d = np.sqrt(((p[..., 0] - .148) / w) ** 2 + (np.clip(p[..., 1], 0, 1) / h) ** 2) - 1; k = ((z + .02) / .038) % 1; return np.maximum(smax(d * np.minimum(w, h) * .8, -p[..., 1], .004) - .004 * k * (z > -.02), np.abs(z - .077) - .168)
    s.add("placa_noite", sab, lo, hi, 1.4, 230); s.add("aco_escuro", lambda p: np.minimum(ball(p, (.145, .112, -.01), .050), box(p, (.148, .008, .04), (.050, .010, .135), .006)), lo, hi, .5); s.add("fio_prata", lambda p: np.maximum(np.abs(sab(p)) - .003, np.abs(p[..., 2] - .165) - .005), lo, hi, .3, 230); return s
ALL = [torso, cabeca, pelve, braco, antebraco, mao, mao_espada, coxa, canela, pe]
