"""Ombreiras. O ombro cabe numa esfera de raio 1: X para fora, Y para cima, Z para a frente."""
import math
from mathutils import Matrix, Vector as V
from kit import Piece

R = lambda deg, ax: Matrix.Rotation(math.radians(deg), 4, ax)
T = lambda *p: Matrix.Translation(V(p))
U = .30  # escala de modelagem; o jogo reajusta ao ombro de cada raca


def cap(p, r, mat, rim, low=-.10, tilt=0, n=14, lip=.05, at=(0, 0, 0), sx=1.0):
    """Calota com borda saltada."""
    q = Piece("q"); a0 = math.asin(low); rows = [(low - .05, r * .90, rim), (low - .06, r + lip, rim), (low + .07, r + lip, rim), (low + .09, r * 1.0)]
    for k in range(1, 6):
        a = a0 + (math.pi / 2 - a0) * k / 6 + .06; rows.append((math.sin(min(a, 1.5)) * r, math.cos(min(a, 1.5)) * r))
    rows.append((r * 1.01, .02)); q.lathe(rows, mat, n=n)
    return p.merge(q, T(*at) @ R(tilt, "Z") @ Matrix.Scale(sx, 4, (1, 0, 0)))


def lame(p, r, y, h, mat, rim, a=100, seg=8, flare=.10, center=0):
    """Lamina curva que desce pelo lado de fora do braco."""
    q = Piece("q"); V_ = []; n = seg + 1
    for rr, yy in ((r, y), (r + .05, y - .02), (r + .06 + flare * .7, y - h * .78), (r + .10 + flare, y - h * .82), (r + .10 + flare, y - h), (r + flare, y - h), (r - .02, y - .05)):
        for i in range(n):
            t = math.radians(center - a + 2 * a * i / seg); drop = .10 * h * math.cos(t - math.radians(center))
            V_.append((math.cos(t) * rr, yy - drop * (yy < y - .03), math.sin(t) * rr))
    F, M = [], []
    for k in range(7):
        for i in range(seg):
            b = (k + 1) % 7; F.append([k * n + i, k * n + i + 1, b * n + i + 1, b * n + i]); M.append(rim if k in (2, 3, 4) else mat)
    F += [[k * n for k in range(7)], [k * n + seg for k in reversed(range(7))]]; M += [rim, rim]
    o = len(p.v); p.v += [V(x) for x in V_]; p.f += [[o + i for i in f] for f in F]; p.m += M


def done(p):
    p.v = [v * U for v in p.v]; return p


def plate(t):
    p = Piece(f"ombro_placas_{t}"); m, a, g = [("ferro_velho", "ferro", "ferro_velho"), ("ferro", "aco", "bronze"), ("aco_escuro", "aco", "ouro")][t]
    lame(p, .92, .02, .38, m, g); lame(p, .96, .24, .36, a, g)
    cap(p, 1.0, m, g, .12, -14)
    if t == 0:
        for z in (-.6, 0, .6): p.ball((.80, .55, z), .07, g)
        return done(p)
    p.slab([(-.30, -.1), (.30, -.1), (.42, .30), (.20, .62), (0, .86 + .1 * t), (-.20, .62), (-.42, .30)], .09, a, g, xf=T(.50, .78, 0) @ R(90, "Y") @ R(-38, "X"), back=True)
    p.gem((.88, .92, 0), .14, "gema" if t == 1 else "arcano", (1, .7, 0), .7)
    if t == 2:
        for z in (-.62, 0, .62): p.horn((.55, .80, z), (1.20, 1.62 - abs(z) * .5, z * 1.35), .16, g, (.16, -.05, 0), tipmat="aco")
        p.slab([(-.5, 0), (.5, 0), (.4, .55), (0, .8), (-.4, .55)], .08, m, g, xf=T(-.52, .55, 0) @ R(-90, "Y") @ R(-6, "X"))
    return done(p)


def mail(t):
    p = Piece(f"ombro_malha_{t}"); m, g = [("couro", "ferro_velho"), ("aco_escuro", "bronze"), ("aco_escuro", "ouro")][t]
    cap(p, .98, "couro_escuro" if t else "couro", g, .05, -10)
    for r in range(2 + t):
        for i in range(7):
            a = -78 + 26 * i + (13 if r % 2 else 0)
            if a > 80: continue
            p.slab([(0, -.34), (.17, -.16), (.18, .10), (-.18, .10), (-.17, -.16)], .06, m if (i + r) % 3 else "ferro" if t < 2 else "aco", g if t else None,
                   xf=R(-a, "Y") @ T(.93 + .05 * (3 - r) * .5, .02 + r * .24, 0) @ R(90, "Y") @ R(-(8 + r * 17), "X"), back=False)
    if t:
        p.slab([(-.34, 0), (.34, 0), (.26, .30), (0, .50), (-.26, .30)], .08, m, g, xf=T(.60, .78, 0) @ R(90, "Y") @ R(-42, "X"))
        for i, z in enumerate((-.42, -.14, .14, .42)): p.horn((.52, .92, z), (1.02, 1.30 + .16 * t, z * 1.4), .075, "osso", (.12, -.04, 0))
    if t == 2:
        for i in range(5): p.slab([(0, 0), (.10, .22), (.03, .66), (0, .74), (-.03, .66), (-.10, .22)], .025, "pena" if i % 2 else "verde", xf=T(-.15, .90, -.55 + i * .27) @ R(-26, "Z") @ R((i - 2) * 14, "X") @ R(90, "Y"))
        p.gem((.86, .92, 0), .12, "vento", (1, .8, 0), .7)
    return done(p)


def leather(t):
    p = Piece(f"ombro_couro_{t}"); m, a, g = [("couro", "couro_escuro", "ferro_velho"), ("couro_escuro", "couro", "bronze"), ("couro_escuro", "roxo", "aco")][t]
    lame(p, .90, .06, .34, a, m, 88); lame(p, .95, .30, .36, m, a, 92); cap(p, .98, m, a, .22, -16)
    p.sweep([(.0, 1.0, -.1), (.55, .84, -.12), (.95, .35, -.12), (1.08, -.05, -.12)], [.07] * 4, a, 4, (1.6, .5)); p.lathe([(-.03, .13), (.03, .13)], g, (.80, .68, -.12), (.8, .7, 0), 8)
    for i in range(3 + t): p.lathe([(0, .055), (.05, .035), (.06, .002)], g, (.98, .16, -.55 + i * 1.1 / (2 + t)), (1, .2, 0), 6)
    if t:
        for i in range(2 + t): p.blade([(0, .11, 0), (.30, .10, .02), (.58 + .1 * t, .002, .06)], .04, "aco_escuro", "aco") if False else p.horn((.45, .86, -.40 + i * .8 / (1 + t)), (.98, 1.28 + .14 * t, -.62 + i * 1.24 / (1 + t)), .11, "aco_escuro" if t == 2 else "osso", (.14, -.06, 0), tipmat="aco")
    if t == 2:
        p.slab([(0, -.30), (.20, 0), (0, .30), (-.20, 0)], .07, "roxo", g, xf=T(.80, .78, 0) @ R(90, "Y") @ R(-45, "X")); p.gem((.93, .92, 0), .09, "bruma", (1, 1, 0), .6)
    return done(p)


def cloth(t):
    p = Piece(f"ombro_tecido_{t}"); m, a, g = [("pele", "couro", "couro_escuro"), ("azul", "branco", "bronze"), ("roxo", "azul", "ouro")][t]
    lame(p, .88, .10, .52, m, g if t else a, 96, 10, .16); cap(p, .94, m, g, .24, -12)
    if t == 0: p.sweep([(math.cos(q) * .95, .24, math.sin(q) * .95) for q in [math.tau * i / 14 for i in range(15)]], [.07] * 15, a, 5); return done(p)
    p.slab([(-.55, 0), (.55, 0), (.66, .34), (.34, .30), (0, .58 + .12 * t), (-.34, .30), (-.66, .34)], .06, a, g, xf=T(.38, .82, 0) @ R(90, "Y") @ R(-30, "X"))
    p.gem((.72, .98, 0), .13, "gema" if t == 1 else "arcano", (1, .8, 0), 1.2)
    if t == 2:
        p.sweep([(.30 + math.cos(q) * .30, 1.42 + math.sin(q) * .30, 0) for q in [math.radians(-250 + i * 25) for i in range(14)]], [.012] + [.05] * 12 + [.004], g, 5); p.gem((.30, 1.42, 0), .12, "arcano", tall=1.8)
        for z in (-1, 1): p.gem((.55, 1.22, z * .55), .075, "arcano", tall=2)
    return done(p)


def espinho(p, base, tip, r, bend=(0, 0, 0), mat="aco_escuro", ponta="ouro"): p.horn(base, tip, r, mat, bend, tipmat=ponta)


def lend(cls):
    p = Piece("lend_ombro_" + cls, 1024)
    if cls == "guerreiro":  # muralha com brasas
        lame(p, .94, .0, .40, "aco_escuro", "ouro"); lame(p, .99, .26, .40, "aco", "ouro"); cap(p, 1.04, "aco_escuro", "ouro", .14, -14)
        for z, h in ((-.72, 1.5), (-.26, 1.95), (.26, 1.95), (.72, 1.5)): p.horn((.50, .74, z), (1.42, h, z * 1.5), .20, "aco_escuro", (.24, -.12, 0), tipmat="aco")
        p.slab([(-.5, 0), (.5, 0), (.62, .42), (.30, .52), (0, .90), (-.30, .52), (-.62, .42)], .12, "aco_escuro", "ouro", xf=T(.60, .72, 0) @ R(90, "Y") @ R(-34, "X")); p.gem((1.0, .98, 0), .18, "brasa", (1, .6, 0), .7)
        for z in (-.5, .5): p.gem((1.10, .28, z), .09, "brasa", (1, 0, 0), .6)
    elif cls == "paladino":  # sol nascente
        lame(p, .94, .02, .40, "branco", "ouro"); lame(p, .99, .28, .38, "ouro_claro", "ouro"); cap(p, 1.03, "branco", "ouro", .16, -14)
        for i in range(9):
            a = -80 + 20 * i; L = 1.0 if i % 2 == 0 else .72
            p.slab([(-.11, 0), (.11, 0), (.08, L * .5), (0, L), (-.08, L * .5)], .06, "ouro_claro" if i % 2 == 0 else "ouro", xf=T(.42, .86, 0) @ R(-20, "Z") @ R(a, "X") @ R(90, "Y"))
        p.lathe([(0, .42), (.10, .38), (.14, .28, "luz"), (.20, .02, "luz")], "ouro", (.62, .92, 0), (1, .45, 0), 12)
    elif cls == "mago":  # cristais em orbita
        lame(p, .90, .10, .52, "azul", "ouro", 96, 10, .18); cap(p, .97, "azul", "ouro", .24, -12)
        p.slab([(-.6, 0), (.6, 0), (.78, .46), (.36, .36), (0, .74), (-.36, .36), (-.78, .46)], .07, "azul", "ouro", xf=T(.40, .82, 0) @ R(90, "Y") @ R(-28, "X"))
        for tilt in (20, -35): p.sweep([T(.38, 1.55, 0) @ R(tilt, "Z") @ V((math.cos(q) * .50, 0, math.sin(q) * .50)) for q in [math.tau * i / 18 for i in range(19)]], [.032] * 19, "ouro", 4, side=(0, 1, 0))
        p.gem((.38, 1.55, 0), .20, "arcano", tall=1.9)
        for z in (-1, 1): p.gem((.78, 1.25, z * .62), .10, "arcano", (.3, 1, z * .3), 2)
    elif cls == "cacador":  # malha com cabeca de fera e penas
        cap(p, 1.0, "couro_escuro", "ouro", .05, -10)
        for r in range(3):
            for i in range(7):
                a = -78 + 26 * i + (13 if r % 2 else 0)
                if a < 80: p.slab([(0, -.34), (.17, -.16), (.18, .10), (-.18, .10), (-.17, -.16)], .06, "aco_escuro" if (i + r) % 2 else "verde", "ouro", xf=R(-a, "Y") @ T(.98, .02 + r * .24, 0) @ R(90, "Y") @ R(-(8 + r * 17), "X"), back=False)
        p.lathe([(-.34, .34), (-.05, .46), (.24, .40), (.48, .26), (.66, .19), (.76, .08)], "osso", (.42, 1.02, 0), (1, .10, 0), 9, (1, .85))
        for z in (-1, 1):
            p.gem((.80, 1.17, z * .24), .075, "vento", (.4, .3, z), .6); p.horn((.30, 1.32, z * .24), (-.10, 1.90, z * .50), .13, "osso", (-.06, .1, z * .12)); p.horn((1.04, .86, z * .12), (1.10, .60, z * .12), .05, "ouro_claro")
            for i in range(3): p.slab([(0, 0), (.12, .26), (.04, .92 - i * .1), (-.12, .26)], .03, "pena" if i % 2 == 0 else "vento", xf=T(-.05 - .12 * i, .92, z * .52) @ R(z * (24 + i * 16), "X") @ R(24, "Z") @ R(90, "Y"))
    elif cls == "ladino":  # laminas da bruma
        lame(p, .90, .06, .36, "couro_escuro", "roxo", 90); lame(p, .96, .30, .38, "aco_escuro", "roxo", 94); cap(p, .99, "couro_escuro", "aco_escuro", .22, -16)
        for i in range(4):
            q = Piece("q").blade([(0, .17, 0), (.40, .19, .06), (.80, .12, .18), (1.18 - abs(i - 1.5) * .16, .003, .42)], .05, "aco_escuro", "aco", "bruma"); p.merge(q, T(.46, .74, -.54 + i * .36) @ R((i - 1.5) * 17, "X") @ R(-42, "Z"))
        p.slab([(0, -.34), (.26, 0), (0, .34), (-.26, 0)], .08, "roxo", "aco", xf=T(.92, .60, 0) @ R(90, "Y") @ R(-28, "X")); p.gem((1.04, .64, 0), .11, "bruma", (1, .5, 0), .7)
    elif cls == "sacerdote":  # asas de luz
        lame(p, .90, .10, .50, "branco", "ouro", 96, 10, .18); cap(p, .97, "branco", "ouro", .24, -12)
        for z in (-1, 1):
            for i in range(5): p.slab([(0, 0), (.13, .28), (.10, .80 - i * .06), (0, 1.12 - i * .12), (-.10, .70), (-.13, .28)], .045, "branco" if i % 2 == 0 else "ouro_claro", "ouro_claro", xf=T(.20 + i * .07, .82 - i * .05, z * .34) @ R(z * (14 + i * 17), "X") @ R(-24 - i * 7, "Z") @ R(90, "Y"))
        p.lathe([(0, .30), (.08, .26), (.12, .18, "luz"), (.20, .02, "luz")], "ouro", (.74, .80, 0), (1, .6, 0), 10)
    elif cls == "bruxo":  # cranio e chifres do vazio
        lame(p, .90, .08, .50, "roxo", "aco_escuro", 96, 10, .18); cap(p, .97, "aco_escuro", "roxo", .22, -12)
        p.lathe([(-.42, .20), (-.22, .40), (.06, .46), (.32, .38), (.50, .14)], "osso", (.48, 1.12, 0), (.35, 1, 0), 9)
        p.slab([(-.20, -.24), (.20, -.24), (.26, .08), (-.26, .08)], .16, "osso", xf=T(.72, .90, 0) @ R(90, "Y") @ R(-15, "X"))
        for z in (-1, 1):
            p.gem((.88, 1.18, z * .18), .11, "vazio", (1, .1, z * .3), .6); p.sweep([(.42, 1.30, z * .32), (.36, 1.42, z * .74), (.56, 1.78, z * .92), (.92, 2.0, z * .72)], [.16, .15, .10, .01], "aco_escuro", 6); espinho(p, (.60, .60, z * .72), (1.25, .92, z * 1.05), .13, (.05, -.1, 0), "aco_escuro", "vazio")
    else:  # druida: galhada, casca e folhas
        lame(p, .92, .04, .40, "madeira_viva", "folha", 94); lame(p, .97, .30, .38, "madeira", "madeira_viva", 94); cap(p, 1.0, "madeira_viva", "madeira", .20, -14)
        for z in (-1, 1):
            p.sweep([(.30, .90, z * .30), (.48, 1.30, z * .50), (.40, 1.72, z * .80), (.66, 2.02, z * .86)], [.13, .11, .08, .01], "madeira_viva", 6)
            for a, b in (((.46, 1.24, z * .48), (.95, 1.46, z * .56)), ((.41, 1.62, z * .74), (.04, 1.92, z * .92))): p.horn(a, b, .075, "madeira_viva", (.05, -.05, 0))
        for i in range(9):
            a = math.radians(-80 + i * 20); p.slab([(0, 0), (.16, .20), (.05, .52), (0, .60), (-.05, .52), (-.16, .20)], .025, "folha" if i % 2 else "verde", xf=R(-math.degrees(a), "Y") @ T(.78, .66, 0) @ R(-104 + (i % 3) * 14, "Z") @ R(90, "Y"))
        p.gem((.84, .84, 0), .17, "lua", (1, .8, 0), 1.0)
    return done(p)


ALL = [f(t) for f in (plate, mail, leather, cloth) for t in range(3)] + [lend(c) for c in ("guerreiro", "paladino", "mago", "cacador", "ladino", "sacerdote", "bruxo", "druida")]
