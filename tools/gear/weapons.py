"""Armas por acabamento (0 simples, 1 fina, 2 epica) e uma lendaria por classe."""
import math
from mathutils import Matrix, Vector as V
from kit import Piece

R = lambda deg, ax: Matrix.Rotation(math.radians(deg), 4, ax)
T = lambda *p: Matrix.Translation(V(p))


def grip(p, lo, hi, r, mat="couro", ring="ferro", turns=6):
    p.lathe([(lo, r * .92), (hi, r)], mat, n=8)
    for i in range(turns):
        y = lo + (hi - lo) * (i + .5) / turns
        p.lathe([(y - .008, r * 1.0), (y, r * 1.16), (y + .008, r * 1.0)], mat, n=8, cap=False)
    for y in (lo, hi): p.lathe([(y - .010, r * 1.05), (y - .006, r * 1.3), (y + .006, r * 1.3), (y + .010, r * 1.05)], ring, n=8)


def studs(p, pts, r, mat):
    for q, n in pts: p.lathe([(0, r), (r * .5, r * .75), (r * .8, r * .1)], mat, q, n, 6)


def sword(t):
    p = Piece(f"espada_{t}")
    m, e, g = [("ferro_velho", "ferro", "ferro_velho"), ("ferro", "aco", "bronze"), ("aco_escuro", "aco", "ouro")][t]
    grip(p, -.13, .085, .025, "couro_escuro" if t else "couro", g, 5)
    if t == 0:
        p.ball((0, -.165, 0), .040, g, flat=.7)
        p.slab([(-.15, .095), (.15, .095), (.15, .13), (-.15, .13)], .024, g, back=False); p.slab([(-.15, .095), (.15, .095), (.15, .13), (-.15, .13)], .024, g, xf=T(0, 0, 0) @ Matrix.Scale(-1, 4, (0, 0, 1)), back=False)
        p.blade([(.12, .062, 0), (.55, .057, 0), (.80, .050, 0), (.92, .028, 0), (.98, .002, 0)], .017, m, e)
        return p
    w = [.0, .078, .090][t]
    p.ball((0, -.175, 0), .047, g, flat=.8); p.gem((0, -.175, .034), .021, "gema" if t == 1 else "arcano", (0, 0, 1), .7)
    guard = [(-.21, .155), (-.16, .10), (-.05, .075), (.05, .075), (.16, .10), (.21, .155), (.13, .150), (.05, .175), (0, .20), (-.05, .175), (-.13, .150)]
    p.twin(guard, .033, m, g, inset=.22)
    p.gem((0, .125, .030), .024, "gema" if t == 1 else "arcano", (0, 0, 1), .8); p.gem((0, .125, -.030), .024, "gema" if t == 1 else "arcano", (0, 0, 1), .8)
    rows = [(.15, w * .80, 0), (.22, w * 1.05, 0), (.30, w * .80, 0), (.62, w * .80, 0), (.80, w * .92, 0), (.92, w * .55, 0), (1.02, .002, 0)]
    p.blade(rows, .021, m, e, "aco" if t == 1 else "arcano")
    if t == 2:
        for s in (-1, 1):
            p.horn((s * .17, .13, 0), (s * .25, .25, 0), .022, g, (s * .02, -.01, 0))
            p.blade([(.20, .018, s * .090), (.27, .030, s * .118), (.33, .002, s * .150)], .012, m, e)
    return p


def dagger(t):
    p = Piece(f"adaga_{t}")
    m, e, g = [("ferro_velho", "ferro", "ferro_velho"), ("ferro", "aco", "bronze"), ("aco_escuro", "aco", "ouro")][t]
    grip(p, -.12, .085, .025, "couro_escuro", g, 4); p.ball((0, -.15, 0), .034, g, flat=.7)
    k = .02 * t
    p.twin([(-.10 - k, .12 + k), (-.07, .085), (.07, .085), (.10 + k, .12 + k), (.05, .13), (0, .15), (-.05, .13)], .024, m, g)
    p.blade([(.12, .050, 0), (.22, .056 + k * .4, .004), (.38, .046, .012 * t), (.50, .030, .024 * t), (.60, .002, .044 * t)], .015, m, e, None if t == 0 else ("aco" if t == 1 else "vazio"))
    if t:
        p.gem((0, .115, .024), .018, "gema" if t == 1 else "vazio", (0, 0, 1), .8)
    if t == 2:
        for s in (-1, 1): p.horn((s * .09, .11, 0), (s * .13, .22, 0), .018, g, (s * .02, 0, 0))
    return p


def hammer(t):
    p = Piece(f"martelo_{t}")
    m, r, g = [("ferro_velho", "ferro", "ferro_velho"), ("ferro", "aco", "bronze"), ("aco_escuro", "ouro_claro", "ouro")][t]
    p.lathe([(-.18, .026), (.74, .024)], "madeira" if t < 2 else "madeira_escura", n=8)
    grip(p, -.16, .16, .029, "couro_escuro", g, 7); p.ball((0, -.20, 0), .040, g, flat=.7)
    p.lathe([(.50, .034), (.53, .045), (.57, .036)], g, n=8)
    h = .70
    for s in (-1, 1):
        rows = [(0, .070), (.05, .072), (.07, .098, r), (.10, .100, r), (.115, .080), (.17, .088), (.185, .112, r), (.215, .108, r), (.228, .070)]
        if t == 0: rows = [(0, .072), (.13, .076), (.14, .092, r), (.18, .090, r), (.19, .070)]
        p.lathe(rows, m, (0, h, 0), (s, 0, 0), 8 if t else 6, cap=True, spin=math.pi / 8)
        if t: p.gem((s * .225, h, 0), .030, "gema" if t == 1 else "luz", (1, 0, 0), .5)
    if t:
        for z in (-1, 1): p.slab([(-.05, h - .07), (.05, h - .07), (.065, h), (0, h + .09), (-.065, h)], .018, m, g, xf=T(0, 0, z * .068) if z > 0 else T(0, 0, -.068) @ Matrix.Scale(-1, 4, (0, 0, 1)))
        p.lathe([(.76, .030), (.80, .044, g), (.83, .028), (.90 + .05 * t, .002)], g, n=6)
    if t == 2:
        for s in (-1, 1):
            for z in (-1, 1): p.horn((s * .10, h + .06, z * .03), (s * .17, h + .19, z * .05), .022, g, (s * -.02, .02, 0))
    return p


def axe(t):
    p = Piece(f"machado_{t}")
    m, e, g = [("ferro_velho", "ferro", "ferro_velho"), ("ferro", "aco", "bronze"), ("aco_escuro", "aco", "ouro")][t]
    p.sweep([(0, -.18, 0), (.008, .1, 0), (0, .45, 0), (-.006, .92, 0)], [.028, .026, .025, .026], "madeira" if t < 2 else "madeira_escura", 8)
    grip(p, -.15, .13, .031, "couro_escuro", g, 6); p.ball((0, -.19, 0), .036, g, flat=.7)
    k = t * .03
    head = [(-.02, .68), (.10, .67), (.20, .60 - k), (.30, .50 - k), (.345 + k, .60), (.36 + k, .74), (.345 + k, .88), (.30, .98 + k), (.20, .88 + k), (.10, .81), (-.02, .80)]
    p.twin(head, .030, m, e, inset=.24)
    if t:
        p.twin([(.0, .69), (-.10, .67), (-.22, .74), (-.10, .81), (0, .79)], .026, m, g)
        p.gem((.06, .74, .036), .026, "gema" if t == 1 else "brasa", (0, 0, 1), .7); p.gem((.06, .74, -.036), .026, "gema" if t == 1 else "brasa", (0, 0, 1), .7)
        p.lathe([(.88, .034), (.92, .042), (.95, .028), (1.02 + k, .002)], g, n=6)
    else: p.lathe([(.66, .038), (.82, .038)], m, n=6)
    if t == 2: p.twin([(-.02, .64), (-.12, .58), (-.20, .46), (-.27, .60), (-.29, .75), (-.26, .90), (-.18, 1.0), (-.10, .88), (-.02, .82)], .024, m, e, inset=.24)
    return p


def staff(t):
    p = Piece(f"cajado_{t}")
    w, g, gem = [("madeira", "ferro_velho", "osso"), ("madeira_escura", "bronze", "arcano"), ("madeira_escura", "ouro", "arcano")][t]
    p.sweep([(.012, -.50, 0), (-.012, -.2, .006), (.010, .12, 0), (-.006, .4, 0), (0, .60, 0)], [.024, .029, .028, .030, .036], w, 7)
    grip(p, -.08, .12, .032, "couro_escuro", g, 5)
    p.lathe([(-.53, .012), (-.50, .032), (-.45, .030)], g, n=7)
    if t == 0:
        p.horn((0, .58, 0), (.09, .72, 0), .034, w, (.05, .0, 0)); p.horn((0, .58, 0), (-.08, .74, 0), .034, w, (-.05, 0, 0))
        p.ball((0, .69, 0), .040, gem)
        return p
    p.lathe([(.50, .036), (.53, .052), (.56, .040), (.60, .058), (.63, .044)], g, n=8)
    a = 3 if t == 1 else 4
    for i in range(a):
        d = V((math.cos(math.tau * i / a), 0, math.sin(math.tau * i / a)))
        p.sweep([V((0, .60, 0)) + d * .03, V((0, .68, 0)) + d * (.10 + .02 * t), V((0, .78 + .03 * t, 0)) + d * (.10 + .02 * t), V((0, .88 + .05 * t, 0)) + d * .035], [.022, .020, .015, .003], g, 5)
    p.gem((0, .75 + .02 * t, 0), .050 + .008 * t, gem, tall=1.7)
    if t == 2:
        for s in (-1, 1): p.slab([(s * .03, .52), (s * .13, .50), (s * .24, .62), (s * .16, .60), (s * .19, .74), (s * .09, .62)][::s], .014, "azul", g); 
        for s in (-1, 1): p.gem((s * .20, .84, 0), .018, gem, tall=2)
    return p


def wand(t):
    p = Piece(f"varinha_{t}")
    w, g, gem = [("madeira", "ferro_velho", "osso"), ("madeira_escura", "bronze", "vazio"), ("aco_escuro", "ouro", "vazio")][t]
    p.sweep([(0, -.16, 0), (.008, .05, 0), (-.008, .25, 0), (0, .42, 0)], [.024, .026, .020, .018], w, 7)
    grip(p, -.11, .10, .029, "couro_escuro", g, 4); p.ball((0, -.17, 0), .032, g)
    p.lathe([(.39, .022), (.42, .036), (.45, .024)], g, n=7)
    for i in range(0 if t == 0 else 3):
        d = V((math.cos(math.tau * i / 3), 0, math.sin(math.tau * i / 3)))
        p.sweep([V((0, .43, 0)) + d * .015, V((0, .49, 0)) + d * .062, V((0, .58 + .03 * t, 0)) + d * .030], [.014, .013, .002], g, 5)
    p.gem((0, .515, 0), .034 + .005 * t, gem, tall=1.5)
    return p


def bow(t):
    p = Piece(f"arco_{t}")
    w, g = [("madeira", "couro"), ("madeira_escura", "bronze"), ("madeira_escura", "ouro")][t]
    k = .03 * t
    for s in (-1, 1):
        pts = [(0, 0, .18), (0, s * .20, .165), (0, s * .42, .085), (0, s * .60, -.045), (0, s * (.68 + k), -.10), (0, s * (.74 + k), -.06 + k)]
        p.sweep(pts, [.034, .032, .027, .020, .015, .006], w, 7, (.8, 1.25), (1, 0, 0))
        p.lathe([(-.018, .032), (0, .040), (.018, .032)], g, (0, s * .24, .150), (0, 1, -.25 * s), 7)
        if t:
            p.sweep([(0, s * .24, .165), (0, s * .36, .165), (0, s * .50, .10), (0, s * .60, .02)], [.012, .024, .018, .002], g, 5, (.6, 1.3), (1, 0, 0))
            p.gem((0, s * .33, .150), .018, "gema" if t == 1 else "vento", (0, 0, 1), 1)
        if t == 2:
            for i in range(3): p.slab([(0, 0), (.02, .06), (0, .17), (-.02, .06)], .006, "pena", xf=T(0, s * (.40 + i * .07), .10 - i * .055) @ R(-s * (60 + 8 * i) if s > 0 else 120 + 8 * i, "X"))
    p.lathe([(-.09, .036), (.09, .036)], "couro_escuro", (0, 0, .18), n=8)
    for y in (-.09, 0, .09): p.lathe([(-.008, .037), (0, .043), (.008, .037)], g if y else "couro", (0, y, .18), n=8)
    p.sweep([(0, -.68 - k, -.10), (0, 0, -.10), (0, .68 + k, -.10)], [.004] * 3, "osso", 4)
    return p


def shield(t):
    p = Piece(f"escudo_{t}")
    face, rim = [("madeira", "ferro_velho"), ("azul", "bronze"), ("azul", "ouro")][t]
    if t == 0:
        out = [(math.cos(a) * .40, math.sin(a) * .40) for a in [math.tau * i / 16 for i in range(16)]]
    else:
        half = [(0, .48), (.14, .44), (.30, .47 + .02 * t), (.36, .30), (.33, .02), (.25, -.22), (.12, -.40), (0, -.50 - .02 * t)]
        out = half + [(-x, y) for x, y in half[-2:0:-1]]
    out = out[::-1] if sum(a[0] * b[1] - b[0] * a[1] for a, b in zip(out, out[1:] + out[:1])) < 0 else out
    p.slab(out, .055, face, rim, inset=.17, rise=.45)
    p.lathe([(.02, .15), (.06, .13), (.08, .11), (.12, .05), (.13, .005)], "ferro" if t < 2 else rim, (0, .03 if t else 0, 0), (0, 0, 1), 12)
    pts = [(V((x * .92, y * .92, .058)), (0, 0, 1)) for x, y in (out[::2])]
    studs(p, pts, .019, rim)
    if t:
        for a in range(4 if t == 1 else 8):
            q = math.tau * a / (4 if t == 1 else 8) + (math.pi / 2)
            L = .27 if a % 2 == 0 else .19
            p.slab([(-.035, .12), (.035, .12), (0, L)], .022, rim, xf=T(0, .03, .035) @ R(math.degrees(q) - 90, "Z"), back=False)
        p.gem((0, .03, .125), .036, "gema" if t == 1 else "luz", (0, 0, 1), .7)
    if t == 2:
        for s in (-1, 1): p.horn((s * .30, .44, .03), (s * .40, .62, .06), .032, rim, (s * .03, 0, 0))
    for y in (-.10, .11): p.sweep([(-.13, y, 0), (-.10, y, -.05), (.10, y, -.05), (.13, y, 0)], [.018] * 4, "couro", 5)
    return p


# --------------------------------------------------------------- lendarias
def lend_guerreiro():
    p = Piece("lend_guerreiro", 1024)
    grip(p, -.15, .10, .029, "couro_escuro", "ouro", 6)
    p.lathe([(-.23, .012), (-.20, .046), (-.17, .050), (-.155, .030)], "ouro", n=8); p.gem((0, -.19, .045), .022, "brasa", (0, 0, 1), .6)
    g = [(-.27, .20), (-.24, .11), (-.12, .085), (0, .06), (.12, .085), (.24, .11), (.27, .20), (.17, .165), (.09, .20), (0, .27), (-.09, .20), (-.17, .165)]
    p.twin(g, .044, "aco_escuro", "ouro", inset=.24)
    for z in (-1, 1): p.gem((0, .15, z * .045), .034, "brasa", (0, 0, 1), .7)
    p.blade([(.20, .100, 0), (.30, .118, 0), (.36, .094, 0), (.52, .108, 0), (.57, .092, 0), (.76, .118, 0), (.90, .128, 0), (.98, .090, .012), (1.10, .002, .035)], .028, "aco_escuro", "aco", "brasa")
    for s in (-1, 1):
        for y, l in ((.33, .11), (.55, .09)): p.horn((s * .085, y, 0), (s * (.085 + l), y + .10, 0), .024, "aco", (s * .02, -.02, 0))
        p.horn((s * .23, .14, 0), (s * .33, .30, 0), .030, "ouro", (s * .04, -.01, 0))
    for i in range(3):
        for z in (-1, 1): p.gem((0, .42 + i * .16, z * .027), .020, "brasa", (0, 0, 1), .35, 4)
    return p


def lend_paladino():
    p = Piece("lend_paladino", 1024)
    p.lathe([(-.20, .027), (.80, .026)], "branco", n=8); grip(p, -.17, .17, .031, "couro", "ouro", 7)
    p.lathe([(-.28, .004), (-.24, .030), (-.21, .045), (-.18, .030)], "ouro", n=8)
    for y in (.30, .48): p.lathe([(y - .025, .028), (y, .044), (y + .025, .028)], "ouro", n=8)
    h = .72
    for s in (-1, 1):
        p.lathe([(0, .082), (.05, .085), (.065, .118, "ouro"), (.10, .120, "ouro"), (.115, .094), (.18, .102), (.195, .138, "ouro"), (.235, .134, "ouro"), (.25, .095, "luz"), (.262, .02, "luz")], "branco", (0, h, 0), (s, 0, 0), 8, spin=math.pi / 8)
    for z in (-1, 1):
        flip = Matrix.Identity(4) if z > 0 else Matrix.Scale(-1, 4, (0, 0, 1))
        for i in range(12):
            L = .215 if i % 2 == 0 else .15
            p.slab([(-.024, .06), (.024, .06), (0, L)], .020, "ouro_claro" if i % 2 == 0 else "ouro", xf=flip @ T(0, h, .080) @ R(30 * i, "Z"), back=False)
        p.lathe([(0, .078), (.03, .070), (.042, .050, "luz"), (.058, .004, "luz")], "ouro", (0, h, z * .080), (0, 0, z), 12)
    p.lathe([(.80, .034), (.84, .052), (.87, .034), (1.0, .002)], "ouro", n=6)
    for s in (-1, 1):
        for i in range(3): p.slab([(0, 0), (.035, .05), (.02, .20 - i * .03), (-.02, .08)][::1], .012, "ouro_claro", xf=T(s * .045, h + .09, 0) @ R(-s * (24 + i * 24), "Z"))
    return p


def lend_mago():
    p = Piece("lend_mago", 1024)
    p.sweep([(0, -.52, 0), (0, -.1, 0), (0, .3, 0), (0, .58, 0)], [.022, .030, .028, .036], "azul", 8)
    for i in range(3):
        a0 = math.tau * i / 3
        p.sweep([V((math.cos(a0 + k * .9) * .036, -.44 + k * .11, math.sin(a0 + k * .9) * .036)) for k in range(10)], [.007] * 10, "ouro", 4)
    grip(p, -.10, .12, .034, "couro_escuro", "ouro", 5); p.gem((0, -.55, 0), .030, "arcano", tall=2)
    p.lathe([(.50, .038), (.54, .066), (.57, .046), (.61, .072), (.65, .040)], "ouro", n=8)
    for s in (-1, 1):
        p.sweep([(s * .03, .60, 0), (s * .14, .64, 0), (s * .235, .76, 0), (s * .235, .92, 0), (s * .14, 1.04, 0), (s * .05, 1.07, 0)], [.026, .034, .036, .030, .018, .002], "ouro", 6, (1, .7))
        p.sweep([(s * .06, .66, 0), (s * .145, .74, 0), (s * .175, .84, 0), (s * .13, .95, 0)], [.012, .018, .015, .002], "arcano", 5)
        p.horn((s * .22, .72, 0), (s * .34, .80, 0), .024, "ouro", (0, -.03, 0)); p.gem((s * .29, .96, 0), .020, "arcano", tall=2.2)
    p.gem((0, .85, 0), .078, "arcano", tall=1.75, n=6)
    for z in (-1, 1): p.gem((0, .85, z * .13), .017, "arcano", tall=2.2)
    return p


def lend_cacador():
    p = Piece("lend_cacador", 1024)
    for s in (-1, 1):
        p.sweep([(0, 0, .18), (0, s * .18, .19), (0, s * .38, .135), (0, s * .57, 0), (0, s * .71, -.11), (0, s * .81, -.09), (0, s * .86, .0)], [.036, .040, .034, .027, .020, .014, .002], "madeira_escura", 7, (.85, 1.3), (1, 0, 0))
        p.sweep([(0, s * .14, .215), (0, s * .28, .225), (0, s * .46, .15), (0, s * .62, .02), (0, s * .68, -.02)], [.008, .022, .020, .014, .002], "ouro", 5, (.7, 1.2), (1, 0, 0))
        for i in range(5):
            xf = T(0, s * (.26 + i * .095), .185 - i * .052 - max(0, i - 2) * .02) @ R(90 - s * (90 - 38 + 7 * i) if s > 0 else 90 + (90 - 38 + 7 * i), "X")
            p.slab([(0, 0), (.026, .07), (.016, .16), (0, .24 - i * .022), (-.016, .16), (-.026, .07)], .008, "pena" if i % 2 == 0 else "vento", xf=xf)
        p.gem((0, s * .22, .205), .022, "vento", (0, 0, 1), 1.2)
        p.lathe([(-.022, .036), (0, .048), (.022, .036)], "ouro", (0, s * .125, .185), n=7)
    p.lathe([(-.10, .037), (.10, .037)], "couro", (0, 0, .18), n=8)
    for i in range(5): p.lathe([(-.009, .038), (0, .043), (.009, .038)], "couro_escuro", (0, -.07 + i * .035, .18), n=8, cap=False)
    # cabeca de ave de rapina voltada para o alvo
    p.lathe([(0, .036), (.05, .046), (.085, .036), (.11, .012)], "ouro", (0, .0, .205), (0, .1, 1), 7); p.horn((0, .012, .30), (0, -.035, .36), .020, "ouro_claro", (0, .018, 0))
    for x in (-1, 1): p.gem((x * .034, .018, .268), .010, "vento", (1, 0, 0), .8)
    p.sweep([(0, -.71, -.11), (0, 0, -.11), (0, .71, -.11)], [.005] * 3, "vento", 4)
    return p


def lend_ladino():
    """Laminas-geminas: arco aberto com dois gumes e punho atravessado no meio."""
    p = Piece("lend_ladino", 1024)
    grip(p, -.105, .105, .027, "couro_escuro", "roxo", 5)
    def crescent(rows, thick, core):
        prof = [(-1, 0), (-.45, 1), (.30, .8), (1, 0), (.30, -.8), (-.45, -1)]; n = 6
        pts = [V((x, y, 0)) for x, y, _ in rows]; verts, faces, mats = [], [], []
        for k, q in enumerate(pts):
            d = (pts[min(k + 1, len(pts) - 1)] - pts[max(k - 1, 0)]).normalized(); out = V((d.y, -d.x, 0)); w = rows[k][2]
            verts += [q + out * a * w + V((0, 0, b * thick * min(1, w / .05))) for a, b in prof]
        for k in range(len(pts) - 1):
            for i in range(n):
                faces.append([k * n + i, k * n + (i + 1) % n, (k + 1) * n + (i + 1) % n, (k + 1) * n + i])
                mats.append("aco" if i in (2, 3) else (core if i in (1, 4) and 2 <= k < len(pts) - 4 else "aco_escuro"))
        faces += [list(range(n)), list(range((len(pts) - 1) * n, len(pts) * n))]; mats += ["aco_escuro"] * 2
        o = len(p.v); p.v += verts; p.f += [[o + i for i in f] for f in faces]; p.m += mats
    crescent([(.02, .13, .030), (.10, .17, .050), (.185, .25, .066), (.235, .36, .072), (.245, .48, .066), (.215, .60, .054), (.15, .71, .036), (.06, .80, .003)], .017, "bruma")
    crescent([(.02, -.13, .026), (.09, -.17, .042), (.155, -.24, .050), (.185, -.33, .046), (.17, -.43, .033), (.11, -.52, .003)], .015, "bruma")
    p.sweep([(0, .115, 0), (.07, .10, 0), (.10, 0, 0), (.07, -.10, 0), (0, -.115, 0)], [.024, .020, .016, .020, .024], "aco_escuro", 6)
    for y in (-.125, .125): p.ball((0, y, 0), .042, "roxo", flat=.8); [p.gem((0, y, z * .036), .018, "bruma", (0, 0, 1), .7) for z in (-1, 1)]
    for (x, y), (u, v), r in (((.27, .30), (.38, .29), .024), ((.295, .42), (.41, .46), .024), ((.265, .57), (.36, .66), .020), ((.21, -.30), (.30, -.34), .020)):
        p.horn((x, y, 0), (u, v, 0), r, "aco", (0, -.015, 0))
    p.horn((-.01, .14, 0), (-.13, .24, 0), .022, "roxo", (-.03, -.02, 0)); p.horn((-.01, -.14, 0), (-.10, -.21, 0), .020, "roxo", (-.02, .015, 0))
    return p


def lend_sacerdote():
    p = Piece("lend_sacerdote", 1024)
    p.lathe([(-.52, .020), (-.1, .029), (.5, .027), (.62, .034)], "branco", n=8); grip(p, -.10, .12, .033, "couro", "ouro", 5)
    p.lathe([(-.58, .002), (-.52, .034), (-.47, .024)], "ouro", n=8)
    for y in (.26, .44): p.lathe([(y - .02, .029), (y, .045), (y + .02, .029)], "ouro", n=8)
    c = V((0, .86, 0))
    ring = [c + V((math.cos(a), math.sin(a), 0)) * .19 for a in [math.tau * i / 20 - math.pi / 2 for i in range(21)]]
    p.sweep(ring, [.026] * 21, "ouro", 6, (1, .8)); inner = [c + (q - c) * .80 for q in ring]
    p.sweep(inner, [.010] * 21, "luz", 4)
    for i in range(9):
        a = math.pi * i / 8; d = V((math.cos(a), math.sin(a), 0))
        p.lathe([(0, .020), (.03, .026), (.13 if i % 2 == 0 else .085, .002)], "ouro_claro", c + d * .20, d, 4, (1, .6))
    p.lathe([(0, .040), (.04, .060), (.07, .035)], "ouro", (0, .60, 0), n=8)
    p.gem(c, .066, "luz", tall=1.6, n=6)
    for s in (-1, 1):
        p.sweep([(s * .03, .62, 0), (s * .12, .60, .01), (s * .19, .52, 0), (s * .17, .40, .015), (s * .22, .29, 0)], [.004, .030, .034, .030, .003], "branco", 4, (1, .18))
        p.horn((s * .06, .67, 0), (s * .20, .68, 0), .022, "ouro", (0, -.03, 0))
    return p


def lend_bruxo():
    p = Piece("lend_bruxo", 1024)
    p.sweep([(0, -.17, 0), (.012, .02, 0), (-.012, .20, 0), (0, .36, 0)], [.026, .028, .024, .030], "osso", 7)
    grip(p, -.11, .10, .031, "couro_escuro", "aco_escuro", 4); p.horn((0, -.16, 0), (.03, -.28, 0), .032, "aco_escuro", (-.03, 0, 0))
    # cranio com chifres guardando a chama
    p.lathe([(-.055, .036), (-.02, .060), (.03, .072), (.075, .060), (.10, .022)], "osso", (0, .42, 0), n=9, squash=(1, 1.12))
    p.slab([(-.030, -.05), (.030, -.05), (.036, .0), (-.036, .0)], .020, "osso", xf=T(0, .39, .052))
    for s in (-1, 1):
        p.gem((s * .028, .435, .070), .016, "vazio", (0, 0, 1), .6)
        p.sweep([(s * .05, .47, 0), (s * .13, .50, -.01), (s * .17, .60, 0), (s * .12, .70, .01), (s * .075, .74, .01)], [.026, .025, .020, .012, .001], "aco_escuro", 6)
        p.horn((s * .055, .41, 0), (s * .14, .37, .02), .016, "aco_escuro", (0, -.01, 0))
    p.lathe([(.30, .030), (.335, .050), (.365, .034)], "roxo", n=8)
    for i in range(3):
        a = math.tau * i / 3 + .4
        p.sweep([(math.cos(a) * .02, .51, math.sin(a) * .02), (math.cos(a + .7) * .045, .57, math.sin(a + .7) * .045), (math.cos(a + 1.5) * .028, .64, math.sin(a + 1.5) * .028), (0, .73 - i * .03, 0)], [.026, .024, .015, .001], "vazio", 5)
    return p


def lend_druida():
    p = Piece("lend_druida", 1024)
    for i in range(3):
        a0 = math.tau * i / 3
        pts = [V((math.cos(a0 + k * .55) * (.020 + .004 * (k % 2)), -.52 + k * .115, math.sin(a0 + k * .55) * .022)) for k in range(11)]
        p.sweep(pts, [.010] + [.019] * 9 + [.022], "madeira_viva", 5)
    grip(p, -.09, .12, .040, "couro", "folha", 4)
    for s in (-1, 1):
        p.sweep([(s * .02, .60, 0), (s * .12, .64, 0), (s * .22, .74, 0), (s * .235, .88, 0), (s * .16, 1.0, 0), (s * .07, 1.04, 0)], [.030, .032, .030, .024, .015, .002], "madeira_viva", 6)
        for q, r, l in (((.19, .70), (.31, .70), .022), ((.235, .84), (.34, .92), .020), ((.18, .97), (.25, 1.09), .016)):
            p.horn((s * q[0], q[1], 0), (s * r[0], r[1], 0), l, "madeira_viva", (0, .015, 0))
        for i, (x, y) in enumerate(((.30, .72), (.33, .90), (.24, 1.06), (.12, .62))):
            p.slab([(0, 0), (.030, .04), (.012, .11), (0, .125), (-.012, .11), (-.030, .04)], .008, "folha", xf=T(s * x, y, .01) @ R(-s * (40 + 25 * i), "Z") @ R(18, "X"))
    # lua crescente
    out = [(math.cos(a) * .125, math.sin(a) * .125) for a in [math.radians(40 + i * 28) for i in range(11)]]
    inn = [(math.cos(a) * .090 + .038, math.sin(a) * .090 ) for a in [math.radians(300 - i * 30) for i in range(9)]]
    m = Piece("m"); n = len(out)
    L = [V((*q, z)) for z in (.018, -.018) for q in out + inn]; k = len(out) + len(inn)
    faces = [[i, (i + 1) % k, (i + 1) % k + k, i + k] for i in range(k)] + [list(range(k)), [i + k for i in reversed(range(k))]]
    p.merge(m.add(L, faces, "lua"), T(0, .84, 0)); p.gem((.028, .84, 0), .030, "lua", tall=1.5)
    for q in ((.0, .30, .03), (.02, .44, -.03)): p.slab([(0, 0), (.026, .035), (0, .10), (-.026, .035)], .008, "folha", xf=T(*q) @ R(35, "X"))
    return p


def lend_faca(nome, metal, trim, cor, glow, forma):
    p = Piece("lend_faca_" + nome, 1024)
    grip(p, -.12, .085, .025, cor, trim, 4)
    p.lathe([(-.19, .003), (-.16, .034), (-.135, .026)], trim, n=7)
    if forma == "lua":
        p.sweep([(-.13, .23, 0), (-.13, .13, 0), (-.05, .09, 0), (.05, .09, 0), (.13, .13, 0), (.13, .23, 0)], [.003, .020, .027, .027, .020, .003], trim, 6)
        p.blade([(.12, .050, 0), (.22, .062, 0), (.40, .048, 0), (.52, .030, 0), (.62, .002, 0)], .017, metal, "prata", glow)
    elif forma == "asa":
        for s in (-1, 1):
            for i in range(3): p.slab([(0, 0), (.022, .05), (.004, .16 - i * .025), (-.018, .06)], .012, trim, xf=T(s * .025, .105, 0) @ R(-s * (42 + 24 * i), "Z"))
        p.blade([(.12, .040, 0), (.20, .056, 0), (.44, .042, 0), (.64, .002, 0)], .016, metal, "ouro_claro", glow)
    else:
        p.horn((-.03, .10, 0), (-.16, .19, 0), .028, trim, (-.02, -.03, 0)); p.horn((.03, .10, 0), (.15, .05, 0), .026, trim, (.02, .02, 0))
        p.blade([(.12, .048, 0), (.22, .058, .018), (.33, .050, -.012), (.44, .040, .020), (.54, .024, .0), (.64, .002, .030)], .016, metal, "aco", glow)
    for z in (-1, 1): p.gem((0, .115, z * .026), .024, glow, (0, 0, 1), .8)
    return p


def lend_varinha(nome, corpo, trim, glow, forma):
    p = Piece("lend_varinha_" + nome, 1024)
    p.sweep([(0, -.17, 0), (.006, .02, 0), (-.006, .22, 0), (0, .40, 0)], [.022, .026, .021, .022], corpo, 8)
    grip(p, -.11, .10, .030, "couro_escuro", trim, 4); p.gem((0, -.20, 0), .024, glow, tall=1.6)
    for y in (.20, .38): p.lathe([(y - .02, .023), (y, .038), (y + .02, .023)], trim, n=8)
    if forma == "orbita":
        for tilt in (25, 95, 155):
            ring = [T(0, .56, 0) @ R(tilt, "Y") @ R(28, "X") @ V((math.cos(a) * .105, 0, math.sin(a) * .105)) for a in [math.tau * i / 14 for i in range(15)]]
            p.sweep(ring, [.0085] * 15, trim, 4, side=(0, 1, 0))
        p.gem((0, .56, 0), .046, glow, tall=1.7)
        for a in range(3): p.gem(T(0, .56, 0) @ R(120 * a, "Y") @ V((.105, .03, 0)), .014, glow, tall=2)
        p.lathe([(.40, .030), (.44, .020)], trim, n=8)
    else:
        for i in range(8):
            d = V((math.cos(math.tau * i / 8), 0, math.sin(math.tau * i / 8)))
            p.sweep([V((0, .41, 0)) + d * .018, V((0, .46, 0)) + d * .066, V((0, .53 + .03 * (i % 2), 0)) + d * .092], [.012, .017, .002], trim, 4)
        p.gem((0, .52, 0), .046, glow, tall=1.8); p.lathe([(.60, .010), (.63, .016), (.70, .001)], trim, n=6)
    return p


def lend_escudo_tanque():
    p = Piece("lend_escudo_tanque", 1024)
    half = [(0, .56), (.10, .46), (.24, .50), (.40, .58), (.44, .36), (.38, .12), (.42, -.08), (.32, -.32), (.17, -.48), (0, -.62)]
    out = (half + [(-x, y) for x, y in half[-2:0:-1]])[::-1]
    p.slab(out, .075, "aco_escuro", "ouro", inset=.15, rise=.4)
    # tres laminas de blindagem sobrepostas e um coracao de forja
    for i, (y, w) in enumerate(((-.36, .17), (-.18, .25), (.02, .28))):
        p.slab([(0, y - .13), (w, y), (w * .92, y + .13), (0, y + .06), (-w * .92, y + .13), (-w, y)], .030, "aco", "aco_escuro", xf=T(0, 0, .05 + i * .012), back=False, inset=.12)
    p.slab([(0, -.15), (.10, .02), (.14, .20), (.06, .16), (0, .24), (-.06, .16), (-.14, .20), (-.10, .02)], .050, "ouro", "ouro", xf=T(0, .06, .088), back=False)
    p.gem((0, .10, .150), .048, "brasa", (0, 0, 1), .8)
    for s in (-1, 1):
        p.horn((s * .36, .50, .04), (s * .52, .74, .10), .046, "ouro", (s * .05, 0, 0)); p.horn((s * .40, -.06, .04), (s * .55, -.14, .08), .036, "ouro", (0, .03, 0))
        p.gem((s * .24, .36, .075), .024, "brasa", (0, 0, 1), .6)
    for y in (-.10, .11): p.sweep([(-.13, y, 0), (-.10, y, -.05), (.10, y, -.05), (.13, y, 0)], [.018] * 4, "couro", 5)
    return p


def lend_escudo_curandeiro():
    p = Piece("lend_escudo_curandeiro", 1024)
    out = [(math.cos(a) * r, math.sin(a) * r * 1.12) for a, r in [(math.tau * i / 24 + math.pi / 2, .40 if i % 3 else .47) for i in range(24)]]
    p.slab(out, .055, "branco", "ouro", inset=.15, rise=.45)
    for i in range(8):
        L = .33 if i % 2 == 0 else .25
        p.slab([(0, .10), (.045, .17), (.016, L * .86), (0, L), (-.016, L * .86), (-.045, .17)], .026, "ouro_claro" if i % 2 == 0 else "lua", xf=T(0, 0, .036) @ R(45 * i, "Z"), back=False)
    p.sweep([(math.cos(a) * .125, math.sin(a) * .125, .078) for a in [math.tau * i / 16 for i in range(17)]], [.016] * 17, "ouro", 5)
    p.lathe([(.05, .10), (.09, .075), (.115, .04), (.125, .004)], "lua", (0, 0, 0), (0, 0, 1), 10)
    for s in (-1, 1):
        for i in range(3): p.slab([(0, 0), (.040, .08), (.012, .26 - i * .04), (-.030, .10)], .016, "branco", "ouro", xf=T(s * .30, .22 - i * .10, .015) @ R(-s * (22 + 22 * i), "Z"))
    p.gem((0, .52, .03), .032, "lua", tall=1.8); p.gem((0, -.50, .03), .026, "lua", tall=1.8)
    for y in (-.10, .11): p.sweep([(-.13, y, 0), (-.10, y, -.05), (.10, y, -.05), (.13, y, 0)], [.018] * 4, "couro", 5)
    return p


ALL = [f(t) for f in (sword, dagger, hammer, axe, staff, wand, bow, shield) for t in range(3)] + [
    lend_guerreiro(), lend_paladino(), lend_mago(), lend_cacador(), lend_ladino(), lend_sacerdote(), lend_bruxo(), lend_druida(),
    lend_escudo_tanque(), lend_escudo_curandeiro(),
    lend_faca("mago", "azul", "ouro", "couro_escuro", "arcano", "lua"), lend_faca("sacerdote", "branco", "ouro", "couro", "luz", "asa"),
    lend_faca("bruxo", "aco_escuro", "osso", "roxo", "vazio", "garra"),
    lend_varinha("mago", "azul", "ouro", "arcano", "orbita"), lend_varinha("sacerdote", "branco", "ouro_claro", "luz", "flor")]
