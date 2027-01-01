"""Lendarias esculpidas."""
import math
import numpy as np
from sculpt import *


def handle(s, r=.030, lo=-.15, hi=.11, mat="couro_rubro"):
    s.add(mat, lambda p: cone(p, (0, lo, 0), (0, hi, 0), r * .95, r) + .0045 * np.abs(np.sin((p[..., 1] * 62 + np.arctan2(p[..., 0], p[..., 2])) * 1.0)), (-.05, lo - .04, -.05), (.05, hi + .04, .05), .5, 120)


def cracks(paths, w, inner, z=.0035): return lambda p: np.maximum(np.min([line2(p, q, w) for q in paths], axis=0), np.abs(p[..., 2]) - inner(p) - z)


def guerreiro():
    s = Sculpt("lend_guerreiro", 3000); handle(s, .031)
    half = [(.0, 1.24), (.050, 1.13), (.118, 1.03), (.098, .965), (.158, .90), (.122, .83), (.112, .74), (.158, .69), (.108, .62), (.098, .52), (.140, .46), (.092, .40), (.098, .30), (.078, .20), (0, .16)]
    out = half + [(-x * (1.0 if i % 2 else .94), y - .015 * (i % 3)) for i, (x, y) in reversed(list(enumerate(half[1:-1], 1)))]
    def blade(p):
        d, inner = slab(p, out, .030, .62, .034, .010 * np.exp(-(p[..., 0] / .026) ** 2) * (p[..., 1] < 1.02)); nick = .0035 * np.clip(noise(p, 42, 1), 0, 1) + .0022 * noise(p, 95, 2); return d + nick * .8
    s.add("obsidiana", blade, (-.19, .13, -.05), (.19, 1.27, .05), 1.0, 300)
    paths = [smooth([(0, .30), (.012, .44), (-.014, .57), (.010, .72), (-.008, .88), (.004, 1.03)], 5), [(.010, .42), (.052, .47), (.066, .52)], [(-.012, .55), (-.050, .60), (-.058, .66)], [(.010, .70), (.056, .77), (.062, .83)], [(-.008, .84), (-.050, .89), (-.066, .95)], [(-.006, .38), (-.044, .41)], [(.004, .93), (.034, .98)]]
    s.add("lava", cracks(paths, .0105, lambda p: slab(p, out, .030, .62, .034, .010 * np.exp(-(p[..., 0] / .026) ** 2))[1]), (-.09, .28, -.05), (.09, 1.06, .05), .5, 260)
    # cranio-guarda, com chifres que abracam a lamina
    s.add("osso_velho", lambda p: np.minimum(skull(np.stack([p[..., 0], p[..., 1] - .165, p[..., 2] + .0], -1), .92), skull(np.stack([-p[..., 0], p[..., 1] - .165, -p[..., 2]], -1), .92)), (-.13, .00, -.17), (.13, .29, .17), 1.5, 170)
    s.add("lava", lambda p: ball(mirror(np.stack([p[..., 0], p[..., 1], np.abs(p[..., 2])], -1)), (.040, .172, .072), .0165), (-.07, .14, -.10), (.07, .20, .10), .3, 90)
    s.add("chifre", lambda p: curve(mirror(p), smooth([(.070, .185, 0), (.165, .165, .0), (.255, .215, .0), (.285, .330, .0), (.245, .440, .0), (.265, .500, 0)], 6), [.046, .044, .037, .028, .016, .002], None, 15, .20), (-.33, .10, -.06), (.33, .52, .06), 1.2, 230)
    s.add("ouro_velho", lambda p: smin(np.abs(ball(np.stack([p[..., 0], p[..., 1] * 1.0, p[..., 2]], -1), (0, .085, 0), (.075, .030, .062))) - .010, curve(mirror(p), [(.075, .190, 0), (.100, .182, 0)], [.054, .053]), .012), (-.17, .03, -.08), (.17, .26, .08), .7, 170)
    s.add("ouro_velho", lambda p: np.minimum(smin(ball(p, (0, -.185, 0), (.040, .032, .040)), cone(p, (0, -.16, 0), (0, -.145, 0), .034, .036), .01), np.min([curve(spin(p, 120 * k, 1), smooth([(.020, -.195, 0), (.052, -.225, 0), (.046, -.275, 0), (.016, -.300, 0)], 4), [.015, .014, .010, .001]) for k in range(3)], axis=0)), (-.08, -.32, -.08), (.08, -.12, .08), .8, 150)
    s.add("lava", lambda p: ball(p, (0, -.243, 0), .030), (-.05, -.29, -.05), (.05, -.20, .05), .3, 70)
    return s


def ombro(cls, s, plate, rim):
    """Base comum: calota martelada, aba com filete e duas laminas inferiores."""
    U = .30
    def shell(p, r, low, high, flare=0.0, t=.055):
        q = p / U; d = np.abs(length(q) - (r + flare * np.clip(-(q[..., 1] - low - .25), 0, 1))) - t * .5
        d = smax(d, low - q[..., 1] - .10 * np.cos(np.arctan2(q[..., 2], q[..., 0]) * 1.0) * 1.0, .03); d = smax(d, q[..., 1] - high, .03); d = smax(d, -q[..., 0] - .62, .05); return d
    def edge(p, r, low, t=.050, flare=0.0):
        q = p / U; y = low - .10 * np.cos(np.arctan2(q[..., 2], q[..., 0])); rr = np.sqrt(np.clip((r + flare * .25) ** 2 - y ** 2, .01, 9)); rad = np.hypot(q[..., 0], q[..., 2])
        return smax(np.hypot(rad - rr, q[..., 1] - y) - t, -q[..., 0] - .64, .03) * U
    lo, hi = (-.24, -.24, -.40), (.42, .40, .40)
    def work(p):
        """Quilha central, gomos em leque e sulcos gravados."""
        q = p / U; ang = np.arctan2(q[..., 2], q[..., 0] + .35); up = np.clip((q[..., 1] - .22) / .5, 0, 1)
        gomo = np.abs(np.sin(ang * 3.0)); keel = np.exp(-(q[..., 2] / .055) ** 2) * (q[..., 0] > -.3)
        rune = np.exp(-((np.abs(q[..., 1] - .36 - .05 * np.cos(ang * 9)) - .0) / .016) ** 2)
        return .075 * gomo ** .5 * (.35 + .65 * up) + .085 * keel * up - .030 * rune
    s.add(plate, lambda p: (shell(p, 1.00, .16, 2) - work(p) + .010 * noise(p, 30, 5) + .006 * noise(p, 70, 6)) * U * .8, lo, hi, 1.0, 220)
    def rivets(p):
        q = p / U; rad = np.hypot(q[..., 0], q[..., 2]); k = np.round(np.arctan2(q[..., 2], q[..., 0]) / .30) * .30; k = np.clip(k, -1.8, 1.8)
        return np.min([length(q - np.stack([R * np.cos(k), y - .10 * np.cos(k), R * np.sin(k)], -1)) - .038 for R, y in ((1.09, .30), (1.10, -.05), (1.07, -.34))], axis=0) * U
    s.add(rim, rivets, lo, hi, .35, 230)
    s.add(rim, lambda p: edge(p, 1.07, .16), lo, hi, .6, 200)
    for k, (r, a, b) in enumerate(((1.02, -.16, .20), (.97, -.46, -.08))):
        s.add(plate, lambda p, r=r, a=a, b=b: (shell(p, r, a, b, .10) + .008 * noise(p, 34, 8)) * U, lo, hi, .6, 170); s.add(rim, lambda p, r=r, a=a: edge(p, r, a, .036, .10), lo, hi, .4, 180)
    return U


def ombro_guerreiro():
    s = Sculpt("lend_ombro_guerreiro", 3000); U = ombro("g", s, "obsidiana", "ouro_velho")
    face = lambda p: skull(spin(np.stack([-(p[..., 2]), p[..., 1] - .235, p[..., 0] - .215], -1), -14, 0), 1.18)
    s.add("osso_velho", face, (.06, .02, -.17), (.44, .40, .17), 1.7, 180)
    s.add("lava", lambda p: np.minimum(ball(p, (.312, .222, .052), .022), ball(p, (.312, .222, -.052), .022)), (.26, .18, -.09), (.35, .26, .09), .3, 80)
    m = lambda p: np.stack([p[..., 0], p[..., 1], np.abs(p[..., 2])], -1)
    s.add("chifre", lambda p: curve(m(p), smooth([(.190, .285, .075), (.155, .345, .165), (.185, .455, .235), (.285, .545, .225), (.365, .560, .165)], 6), [.050, .048, .040, .026, .002], None, 14, .2), (.05, .22, -.31), (.40, .60, .31), 1.3, 220)
    s.add("chifre", lambda p: np.min([curve(m(p), smooth(q, 4), [.034, .028, .018, .001], None, 8, .16) for q in ([(.05, .30, .06), (.045, .40, .09), (.09, .48, .10), (.15, .52, .09)], [(.02, .28, .19), (.02, .36, .255), (.06, .43, .30), (.12, .46, .32)])], axis=0), (-.06, .22, -.36), (.20, .56, .36), .8, 190)
    s.add("lava", lambda p: np.maximum(np.abs(length(p / U) - 1.075) - .022, np.min([length(np.cross(p / U - A(a), A(b) - A(a))) / np.linalg.norm(A(b) - A(a)) - .034 + 9 * np.maximum(0, np.abs(((p / U - A(a)) @ (A(b) - A(a))) / ((A(b) - A(a)) @ (A(b) - A(a))) - .5) - .5) for a, b in (((.75, .32, .68), (.45, .75, .60)), ((.45, .75, .60), (.55, .55, .78)), ((.75, .32, -.68), (.45, .75, -.60)), ((.45, .75, -.60), (.55, .55, -.78)))], axis=0)) * U, (.05, .05, -.32), (.33, .30, .32), .3, 190)
    return s



def feather(p, a, b, w, side=(0, 0, 1), t=.010):
    """Pena: folha alongada com nervura e barbas."""
    a, b = A(a, float), A(b, float); y = (b - a); L = np.linalg.norm(y); y = y / L; x = np.cross(y, A(side, float)); x = x / np.linalg.norm(x); z = np.cross(x, y)
    q = p - a; u, v, n = q @ x, q @ y, q @ z; k = np.clip(v / L, 0, 1); half = w * np.sin(np.pi * np.clip(k * .86 + .10, 0, 1)) ** .7
    d = np.maximum(np.abs(u) - half, np.abs(v - L * .5) - L * .5); th = t * (1 - .75 * np.abs(u) / (half + 1e-6)) + .003 * np.exp(-(u / .004) ** 2) + .0016 * np.sin((v - np.abs(u) * 1.4) * 330)
    return np.maximum(d, np.abs(n - .10 * L * k * k) - np.maximum(th, .0012)) * .7


def crystal(p, c, r, h, up=(0, 1, 0), n=6):
    up = A(up, float) / np.linalg.norm(up); q = p - A(c); v = q @ up; e = q - v[..., None] * up; t = np.cross(up, [.31, .12, .94]); t /= np.linalg.norm(t); b = np.cross(up, t)
    m = np.max([(e @ t) * math.cos(2 * math.pi * i / n) + (e @ b) * math.sin(2 * math.pi * i / n) for i in range(n)], axis=0)
    return np.maximum(m + np.abs(v) * r / h * .92 - r, m - r * .82) * .8


def ring(p, c, R, r, axis=2, squash=1.0):
    q = p - A(c); i, j = [(1, 2), (0, 2), (0, 1)][axis]; return np.hypot(np.hypot(q[..., i], q[..., j] * squash) - R, q[..., axis]) - r


def rays(p, c, r0, R, n, w, t, axis=2):
    q = p - A(c); i, j = [(1, 2), (0, 2), (0, 1)][axis]; a = np.arctan2(q[..., i], q[..., j]); k = np.round(a / (2 * np.pi / n)); a = a - k * 2 * np.pi / n; rad = np.hypot(q[..., i], q[..., j]); L = np.where(k % 2 == 0, R, R * .72)
    f = np.clip((rad - r0) / (L - r0), 0, 1); u = np.abs(rad * np.sin(a)); half = w * (1 - f) ** .8
    return np.maximum(np.maximum(u - half, np.maximum(r0 - rad, rad - L)), np.abs(q[..., axis]) - t * (1 - .8 * u / (half + 1e-5)) * (1 - f * .5)) * .7


def demon(p, s=1.0):
    """Cabeca de demonio viva: testa franzida, macas salientes, boca aberta com presas."""
    q = mirror(p / s); d = ball(q, (0, .015, -.02), (.092, .100, .100))
    d = smin(d, cone(q, (0, -.030, .055), (0, -.062, .100), .046, .036), .03); d = smin(d, cone(q, (.018, .030, .088), (.080, .058, .045), .021, .015), .014)
    d = smin(d, ball(q, (.060, -.020, .055), (.030, .020, .028)), .018); d = smin(d, cone(q, (0, .020, .085), (0, -.028, .128), .014, .020), .014); d = smin(d, ball(q, (.015, -.030, .122), .011), .008)
    jaw = curve(q, smooth([(.072, -.050, .010), (.062, -.110, .045), (.030, -.140, .088), (0, -.146, .100)], 4), [.028, .027, .027, .030]); jaw = smin(jaw, cone(q, (0, -.146, .102), (0, -.190, .122), .018, .004), .016)
    d = smin(d, jaw, .020); d = smax(d, -ball(q, (0, -.098, .105), (.040, .030, .062)), .008)
    d = smax(d, -ball(q, (.038, .012, .094), (.022, .012, .026)), .006)
    d = smin(d, curve(q, [(.084, .010, -.01), (.135, .030, -.045), (.170, .060, -.06)], [.020, .014, .002]), .012)
    for k in range(4): d = d - .0045 * np.exp(-((q[..., 1] - .050 - k * .017 + .30 * q[..., 0] ** 2 * 10) / .0042) ** 2) * (q[..., 2] > .03)
    for i, (x, y) in enumerate(((.014, -.078), (.030, -.076))): d = np.minimum(d, cone(q, (x, y, .128 - i * .016), (x * 1.05, y - .034 + i * .008, .130 - i * .016), .0085, .0012))
    for i, x in enumerate((.018, .036)): d = np.minimum(d, cone(q, (x, -.122, .112 - i * .016), (x, -.086, .118 - i * .016), .0085, .0012))
    return (d + .0025 * noise(q, 75, 9)) * s


def paladino():
    s = Sculpt("lend_paladino", 3000); h = .74
    s.add("marfim", lambda p: cone(p, (0, -.17, 0), (0, .66, 0), .024, .026) + .003 * np.sin(np.arctan2(p[..., 0], p[..., 2]) * 6 + p[..., 1] * 26), (-.05, -.2, -.05), (.05, .68, .05), .5, 200); handle(s, .033, -.16, .16)
    s.add("ouro_velho", lambda p: np.min([cone(p, (0, y - .016, 0), (0, y + .016, 0), .038, .038) for y in (-.18, .20, .40, .56)] + [ball(p, (0, -.235, 0), (.040, .055, .040))], axis=0), (-.07, -.31, -.07), (.07, .60, .07), .7, 210)
    m = lambda p: mirror(p)
    s.add("marfim", lambda p: box(m(p), (.085, h, 0), (.105, .092, .092), .024) + .0022 * noise(p, 40, 2), (-.22, .62, -.12), (.22, .86, .12), .9, 190)
    s.add("ouro_velho", lambda p: np.minimum(np.maximum(box(m(p), (.205, h, 0), (.030, .122, .122), .022), -box(m(p), (.240, h, 0), (.018, .078, .078), .012)), np.minimum(box(m(p), (.120, h, 0), (.012, .102, .102), .01), box(m(p), (.055, h, 0), (.010, .100, .100), .01))), (-.26, .60, -.14), (.26, .88, .14), .9, 210)
    s.add("sol", lambda p: ball(m(p), (.222, h, 0), (.022, .074, .074)), (-.26, .65, -.09), (.26, .83, .09), .3, 120)
    zz = lambda p: np.stack([p[..., 0], p[..., 1], np.abs(p[..., 2])], -1)
    s.add("ouro_velho", lambda p: np.minimum(rays(zz(p), (0, h, .100), .060, .205, 16, .024, .016), ring(zz(p), (0, h, .108), .066, .013)), (-.22, .52, -.14), (.22, .96, .14), 1.0, 240)
    s.add("sol", lambda p: ball(zz(p), (0, h, .100), (.054, .054, .026)), (-.07, .67, -.14), (.07, .81, .14), .3, 110)
    s.add("ouro_velho", lambda p: np.min([feather(m(p), (.030 + i * .014, h + .085, 0), (.115 + i * .052, h + .30 - i * .055, 0), .030 - i * .002) for i in range(4)], axis=0), (-.34, .78, -.06), (.34, 1.08, .06), 1.0, 250)
    s.add("ouro_velho", lambda p: cone(p, (0, h + .08, 0), (0, h + .33, 0), .030, .002), (-.05, .8, -.05), (.05, 1.09, .05), .3, 120)
    return s


def ladino():
    s = Sculpt("lend_ladino", 3000); handle(s, .027, -.105, .105, "couro_noite")
    top = smooth([(.0, .13), (.10, .15), (.205, .22), (.275, .34), (.290, .47), (.255, .61), (.175, .73), (.05, .84)], 5) + smooth([(.05, .84), (.12, .70), (.165, .58), (.180, .46), (.155, .35), (.09, .26), (.0, .20)], 5)[1:]
    low = smooth([(.0, -.13), (.09, -.15), (.170, -.21), (.215, -.31), (.195, -.42), (.10, -.55)], 5) + smooth([(.10, -.55), (.125, -.42), (.125, -.33), (.080, -.25), (.0, -.20)], 5)[1:]
    def edge(pts, teeth):
        out = list(pts)
        for i, dx, dy in teeth: out[i] = out[i] + A((dx, dy))
        return out
    top = edge(top, [(11, .055, -.020), (17, .065, .010), (23, .055, .040), (28, .030, .050)]); low = edge(low, [(10, .045, .012), (15, .045, -.030)])
    ins = lambda o: (lambda p: slab(p, o, .017, .55, .026)[1])
    for o, a, b in ((top, (-.03, .10, -.03), (.38, .87, .03)), (low, (-.03, -.58, -.03), (.29, -.10, .03))):
        s.add("aco_roxo", lambda p, o=o: slab(p, o, .017, .55, .026)[0] + .0018 * np.clip(noise(p, 60, 4), 0, 1), a, b, 1.0, 270)
    s.add("nevoa", cracks([smooth([(.06, .185), (.15, .235), (.222, .345), (.234, .47), (.205, .595), (.140, .70)], 5)], .0075, ins(top), .003), (.02, .15, -.04), (.27, .73, .04), .4, 230)
    s.add("nevoa", cracks([smooth([(.05, -.180), (.125, -.235), (.168, -.32), (.158, -.41)], 5)], .0070, ins(low), .003), (.02, -.44, -.04), (.20, -.14, .04), .3, 190)
    s.add("couro_noite", lambda p: curve(p, smooth([(0, .125, 0), (.075, .095, 0), (.098, 0, 0), (.075, -.095, 0), (0, -.125, 0)], 6), [.026, .020, .017, .020, .026], None, 9, .10), (-.04, -.17, -.04), (.13, .17, .04), .6, 170)
    f = lambda p, y, sg: skull(spin(np.stack([-p[..., 2], (p[..., 1] - y) * sg, p[..., 0] - .02], -1), -20, 0), .46, False)
    s.add("osso_velho", lambda p: np.minimum(f(p, .140, 1), f(p, -.140, -1)), (-.05, -.22, -.07), (.12, .22, .07), 1.0, 210)
    s.add("nevoa", lambda p: np.min([ball(p, (.062, y, z), .009) for y in (.128, -.128) for z in (.021, -.021)], axis=0), (.04, -.15, -.04), (.08, .15, .04), .2, 150)
    return s


def cajado(name, wood, trim, glow, kind):
    s = Sculpt(name, 3000)
    if kind == "druida":
        s.add(wood, lambda p: np.min([curve(p, [(math.cos(a0 + k * .55) * .022, -.54 + k * .115, math.sin(a0 + k * .55) * .022) for k in range(11)], [.010, .022, .021, .022, .024, .030]) for a0 in (0, 2.09, 4.19)], axis=0) + .0035 * noise(p, 55, 1), (-.09, -.58, -.09), (.09, .66, .09), 1.0, 300)
    else:
        s.add(wood, lambda p: cone(p, (0, -.52, 0), (0, .58, 0), .022, .031) + .0030 * np.sin(np.arctan2(p[..., 0], p[..., 2]) * 5 + p[..., 1] * 22), (-.05, -.56, -.05), (.05, .62, .05), .7, 280)
        s.add(trim, lambda p: np.min([cone(p, (0, y - .014, 0), (0, y + .014, 0), .042, .042) for y in (-.40, -.12, .14, .36)] + [cone(p, (0, -.60, 0), (0, -.50, 0), .002, .034)], axis=0), (-.06, -.62, -.06), (.06, .40, .06), .5, 260)
    handle(s, .036, -.10, .12)
    m = mirror
    if kind == "mago":
        s.add(trim, lambda p: np.min([curve(m(p), smooth([(.015, .56, 0), (.10, .60, 0), (.215, .72, 0), (.245, .90, 0), (.165, 1.07, 0), (.075, 1.12, 0)], 6), [.036, .038, .038, .032, .020, .002], None, 13, .14), curve(m(p), smooth([(.20, .70, 0), (.285, .72, 0), (.345, .80, 0)], 4), [.024, .016, .001]), curve(m(p), smooth([(.225, .96, 0), (.295, 1.02, 0), (.31, 1.11, 0)], 4), [.020, .013, .001])], axis=0), (-.38, .52, -.06), (.38, 1.15, .06), 1.4, 280)
        s.add(trim, lambda p: np.min([curve(spin(p, 90 * k + 45, 1), smooth([(.02, .58, 0), (.080, .64, 0), (.088, .74, 0), (.045, .80, 0)], 4), [.022, .020, .014, .001]) for k in range(4)], axis=0), (-.12, .54, -.12), (.12, .83, .12), .8, 190)
        s.add(glow, lambda p: np.min([crystal(p, (0, .87, 0), .072, .165), crystal(p, (.045, .80, .02), .034, .095, (.5, 1, .2)), crystal(p, (-.042, .82, -.02), .030, .085, (-.5, 1, -.2)), crystal(m(p), (.315, .915, 0), .018, .05)], axis=0) + .0015 * noise(p, 70, 3), (-.35, .68, -.09), (.35, 1.05, .09), .7, 260)
        s.add(glow, lambda p: np.maximum(np.abs(curve(m(p), smooth([(.10, .60, 0), (.215, .72, 0), (.245, .90, 0), (.165, 1.07, 0)], 6), [.034, .034, .030, .018])) - .004, np.sin(p[..., 1] * 88) * .012 + np.abs(p[..., 2]) * 0 - .007), (-.30, .58, -.05), (.30, 1.09, .05), .3, 260)
    elif kind == "sacerdote":
        c = (0, .88, 0)
        s.add(trim, lambda p: np.min([ring(p, c, .175, .020), ring(p, c, .138, .008), curve(m(p), smooth([(.02, .58, 0), (.075, .63, 0), (.085, .70, 0)], 4), [.030, .026, .018])], axis=0), (-.21, .55, -.04), (.21, 1.09, .04), 1.0, 250)
        s.add(trim, lambda p: np.maximum(rays(p, c, .185, .325, 20, .022, .014), .66 - p[..., 1]), (-.34, .64, -.03), (.34, 1.22, .03), .8, 260)
        s.add("marfim", lambda p: np.min([feather(m(p), (.045 + i * .012, .70 - i * .035, 0), (.30 - i * .025, .80 - i * .105, .0), .040 - i * .004) for i in range(5)], axis=0), (-.34, .30, -.06), (.34, .88, .06), 1.3, 280)
        s.add(glow, lambda p: np.minimum(crystal(p, c, .062, .115), ball(p, c, .058)), (-.08, .75, -.08), (.08, 1.01, .08), .4, 130)
    else:
        br = [([(.02, .60, 0), (.11, .64, 0), (.225, .74, 0), (.250, .90, 0), (.170, 1.05, 0), (.080, 1.10, 0)], [.042, .040, .036, .028, .017, .002]), ([(.20, .71, 0), (.30, .72, .02), (.37, .80, .02)], [.026, .017, .001]), ([(.245, .84, 0), (.335, .90, -.02), (.355, 1.01, -.02)], [.024, .016, .001]), ([(.20, 1.0, 0), (.27, 1.08, .02), (.26, 1.18, .02)], [.018, .012, .001]), ([(.10, .64, 0), (.13, .72, .05), (.10, .80, .06)], [.020, .013, .001])]
        s.add(wood, lambda p: np.min([curve(m(p), smooth(q, 5), r) for q, r in br], axis=0) + .0045 * noise(p, 48, 2), (-.40, .55, -.10), (.40, 1.21, .12), 1.6, 270)
        lf = [((.30, .74, .02), (.40, .68, .05)), ((.33, .92, -.02), (.44, .93, 0)), ((.27, 1.10, .02), (.36, 1.18, .03)), ((.12, 1.09, 0), (.05, 1.19, .02)), ((.15, .66, .03), (.21, .57, .06)), ((.25, .88, .02), (.20, .80, .08))]
        s.add("folhagem", lambda p: np.min([feather(m(p), a, b, .034, (0, .3, 1)) for a, b in lf], axis=0), (-.47, .54, -.06), (.47, 1.22, .12), 1.0, 280)
        s.add(glow, lambda p: np.maximum(length(p - A((0, .87, 0))) - .118 if False else np.maximum(np.hypot(p[..., 0], p[..., 1] - .87) - .125, np.abs(p[..., 2]) - .020), -(np.hypot(p[..., 0] - .050, p[..., 1] - .89) - .100)) + .003 * noise(p, 50, 6), (-.14, .73, -.03), (.10, 1.01, .03), .5, 180)
        s.add(glow, lambda p: crystal(p, (.035, .885, 0), .026, .055), (0, .82, -.04), (.07, .95, .04), .2, 90)
    return s


def bruxo():
    s = Sculpt("lend_bruxo", 2800); handle(s, .031, -.12, .10, "couro_noite")
    s.add("osso_velho", lambda p: curve(p, smooth([(0, -.17, 0), (.012, .02, 0), (-.012, .20, 0), (0, .36, 0)], 5), [.024, .026, .023, .030], None, 13, .22), (-.06, -.2, -.05), (.06, .40, .05), .7, 200)
    s.add("osso_velho", lambda p: skull(np.stack([p[..., 0], p[..., 1] - .46, p[..., 2]], -1), .82), (-.11, .30, -.11), (.11, .56, .15), 1.6, 190)
    s.add("chifre", lambda p: np.minimum(curve(mirror(p), smooth([(.055, .50, 0), (.150, .525, -.02), (.195, .64, -.01), (.140, .76, .01), (.085, .80, .01)], 6), [.036, .034, .026, .014, .001], None, 13, .2), curve(mirror(p), smooth([(.055, .43, 0), (.130, .40, .01), (.185, .43, .03)], 4), [.024, .016, .001], None, 6, .15)), (-.24, .37, -.07), (.24, .82, .05), 1.1, 230)
    s.add("abismo", lambda p: np.min([ball(mirror(p), (.036, .467, .066), .016)] + [curve(p, smooth([(math.cos(a) * .025, .545, math.sin(a) * .025), (math.cos(a + .8) * .050, .61, math.sin(a + .8) * .050), (math.cos(a + 1.7) * .030, .69, math.sin(a + 1.7) * .030), (0, .80 - i * .03, 0)], 5), [.030, .027, .016, .001]) for i, a in enumerate((.4, 2.5, 4.6))], axis=0), (-.09, .44, -.09), (.09, .82, .10), .7, 190)
    s.add("ouro_velho", lambda p: np.min([curve(spin(p, 120 * k, 1), smooth([(.020, -.17, 0), (.046, -.20, 0), (.036, -.25, 0), (.004, -.29, 0)], 4), [.014, .013, .010, .001]) for k in range(3)] + [cone(p, (0, .335, 0), (0, .36, 0), .040, .044)], axis=0), (-.07, -.31, -.07), (.07, .38, .07), .7, 220)
    s.add("abismo", lambda p: ball(p, (0, -.215, 0), .024), (-.04, -.25, -.04), (.04, -.18, .04), .2, 60)
    return s


def arco():
    s = Sculpt("lend_cacador", 3000); k = lambda p: np.stack([p[..., 0], np.abs(p[..., 1]), p[..., 2]], -1)
    limb = smooth([(0, .06, .18), (0, .22, .195), (0, .42, .130), (0, .60, -.01), (0, .73, -.105), (0, .83, -.085), (0, .88, .01)], 6)
    s.add("casca", lambda p: curve(k(p), limb, [.038, .042, .035, .028, .020, .014, .001], (.85, 1, 1)) + .0032 * noise(p, 55, 1), (-.06, -.92, -.15), (.06, .92, .26), 1.2, 330)
    s.add("ouro_velho", lambda p: np.minimum(curve(k(p), smooth([(0, .12, .222), (0, .30, .232), (0, .50, .135), (0, .67, .005), (0, .74, -.02)], 5), [.010, .022, .020, .015, .001], (.7, 1, 1)), np.min([cone(k(p), (0, y, z), (0, y + .03, z - .01), .046, .046) for y, z in ((.115, .186), (.36, .150))], axis=0)), (-.06, -.78, -.06), (.06, .78, .27), .8, 300)
    s.add("pluma", lambda p: np.min([feather(k(p), (0, .24 + i * .095, .195 - i * .052 - max(0, i - 2) * .022), (.0, .43 + i * .085, .40 - i * .040), .036 - i * .003, (1, 0, 0)) for i in range(5)], axis=0), (-.04, -.86, -.02), (.04, .86, .43), 1.6, 330)
    s.add("ventania", lambda p: np.minimum(np.min([crystal(k(p), (0, .235, .236), .022, .034, (0, 0, 1))], axis=0), np.hypot(p[..., 0], p[..., 2] + .098) + np.maximum(0, np.abs(p[..., 1]) - .72) - .0055), (-.03, -.74, -.12), (.03, .74, .29), .4, 320)
    s.add("couro_rubro", lambda p: cone(p, (0, -.10, .18), (0, .10, .18), .037, .037) + .004 * np.abs(np.sin(p[..., 1] * 95 + np.arctan2(p[..., 0], p[..., 2] - .18))), (-.05, -.15, .12), (.05, .15, .24), .4, 120)
    s.add("osso_velho", lambda p: skull(np.stack([p[..., 0], p[..., 1] - .0, p[..., 2] - .225], -1), .50, False), (-.07, -.08, .15), (.07, .07, .34), 1.0, 140)
    s.add("ventania", lambda p: ball(mirror(p), (.022, .004, .264), .010), (-.04, -.02, .24), (.04, .02, .29), .2, 60)
    return s


def escudo(kind):
    tank = kind == "tanque"; s = Sculpt("lend_escudo_" + kind, 3000)
    if tank:
        half = [(0, .56), (.10, .47), (.25, .52), (.41, .60), (.45, .36), (.385, .12), (.43, -.08), (.33, -.33), (.17, -.50), (0, -.66)]
    else:
        half = smooth([(0, .54), (.16, .50), (.33, .42), (.43, .20), (.42, -.06), (.31, -.32), (.14, -.48), (0, -.58)], 4)
    out = [tuple(q) for q in half] + [(-q[0], q[1]) for q in half[-2:0:-1]]
    curve_z = lambda p: np.stack([p[..., 0], p[..., 1], p[..., 2] + .32 * p[..., 0] ** 2 + .06 * p[..., 1] ** 2 - .055], -1)
    face, rim, glow = ("obsidiana", "ouro_velho", "lava") if tank else ("marfim", "ouro_velho", "luar")
    lo, hi = (-.50, -.70, -.16), (.50, .66, .14)
    s.add(face, lambda p: np.maximum(poly(curve_z(p), out) + .02, np.abs(curve_z(p)[..., 2]) - .018 - .008 * np.clip(noise(p, 26, 3), 0, 1) - .004 * noise(p, 70, 4)) * .8, lo, hi, 1.0, 260)
    s.add(rim, lambda p: smax(np.abs(poly(curve_z(p), out) + .022) - .024, np.abs(curve_z(p)[..., 2]) - .032 + .010 * np.abs(poly(curve_z(p), out) + .022) / .024, .008) * .8, lo, hi, 1.0, 280)
    c = curve_z
    if tank:
        s.add("osso_velho", lambda p: skull(np.stack([p[..., 0], p[..., 1] - .13, p[..., 2] - .070], -1), 1.55), (-.18, -.17, .0), (.18, .32, .34), 1.8, 200)
        s.add("lava", lambda p: ball(mirror(p), (.068, .143, .195), .030), (-.11, .09, .15), (.11, .19, .24), .3, 90)
        s.add("chifre", lambda p: curve(mirror(p), smooth([(.120, .20, .06), (.26, .20, .12), (.40, .30, .15), (.46, .48, .12), (.40, .64, .09)], 6), [.066, .062, .050, .032, .002], None, 15, .2), (-.54, .12, -.01), (.54, .66, .22), 1.2, 260)
        s.add("ouro_velho", lambda p: np.min([smax(np.abs(poly(c(p), [(0, y - .13), (.26 - i * .05, y), (.25 - i * .05, y + .085), (0, y - .04), (-.25 + i * .05, y + .085), (-.26 + i * .05, y)])) - .012, np.abs(c(p)[..., 2]) - .040, .006) for i, y in enumerate((-.12, -.27, -.41))], axis=0) * .8, (-.32, -.60, -.12), (.32, .02, .12), .7, 230)
        s.add("lava", cracks([[(.10, -.02), (.19, -.10), (.28, -.10)], [(-.10, -.02), (-.20, -.07), (-.30, -.04)], [(0, -.16), (.02, -.30), (-.02, -.46)], [(.22, .30), (.31, .38), (.35, .47)], [(-.22, .30), (-.30, .37), (-.36, .46)]], .010, lambda p: .022 + p[..., 2] * 0) if False else (lambda p: cracks([[(.10, -.02), (.19, -.10), (.28, -.10)], [(-.10, -.02), (-.20, -.07), (-.30, -.04)], [(0, -.16), (.02, -.30), (-.02, -.46)], [(.22, .30), (.31, .38), (.35, .47)], [(-.22, .30), (-.30, .37), (-.36, .46)]], .010, lambda q: .024 + q[..., 2] * 0)(c(p)) * .8), (-.42, -.50, -.10), (.42, .50, .12), .3, 280)
    else:
        s.add("ouro_velho", lambda p: np.minimum(rays(c(p), (0, .02, .030), .110, .335, 24, .022, .022), ring(c(p), (0, .02, .038), .115, .016)) * .8, (-.36, -.34, -.10), (.36, .38, .12), 1.0, 280)
        s.add("luar", lambda p: ball(p, (0, .02, .075), (.092, .092, .050)), (-.11, -.09, .01), (.11, .13, .14), .4, 110)
        s.add("marfim", lambda p: np.min([feather(mirror(p), (.17 + i * .03, .10 + i * .055, .045 - i * .012), (.40 + i * .040, .18 + i * .125, -.01 - i * .012), .046 - i * .003, (0, 0, 1), .014) for i in range(4)], axis=0), (-.60, .02, -.10), (.60, .68, .10), 1.5, 300)
        s.add("luar", lambda p: np.minimum(crystal(p, (0, .56, .03), .030, .080), crystal(p, (0, -.58, .02), .024, .065)), (-.05, -.66, -.03), (.05, .66, .08), .3, 280)
    s.add("couro_rubro", lambda p: np.min([curve(p, [(-.14, y, .0), (-.10, y, -.055), (.10, y, -.055), (.14, y, .0)], [.018] * 4) for y in (-.10, .11)], axis=0), (-.18, -.14, -.09), (.18, .15, .04), .3, 130)
    return s


def ombros():
    out = []; zz = lambda p: np.stack([p[..., 0], p[..., 1], np.abs(p[..., 2])], -1)
    def base(cls, plate, rim): s = Sculpt("lend_ombro_" + cls, 3000); ombro(cls, s, plate, rim); return s
    face = lambda sc, tilt=-14, x=.215, y=.235: (lambda p: skull(spin(np.stack([-(p[..., 2]), p[..., 1] - y, p[..., 0] - x], -1), tilt, 0), sc))
    s = base("paladino", "marfim", "ouro_velho")
    s.add("ouro_velho", lambda p: np.minimum(rays(spin(np.stack([p[..., 0] - .20, p[..., 1] - .27, p[..., 2]], -1), -32), (0, 0, 0), .070, .225, 18, .026, .016, 0), ring(spin(np.stack([p[..., 0] - .20, p[..., 1] - .27, p[..., 2]], -1), -32), (.012, 0, 0), .072, .015, 0)), (-.02, .03, -.25), (.40, .51, .25), 1.2, 240)
    s.add("sol", lambda p: ball(p, (.212, .280, 0), (.044, .044, .060)), (.14, .21, -.08), (.28, .35, .08), .4, 100)
    s.add("marfim", lambda p: np.min([feather(zz(p), (.05, .27 - i * .03, .10 + i * .02), (-.02 + i * .05, .56 - i * .05, .20 + i * .055), .040, (1, 0, 0), .012) for i in range(4)], axis=0), (-.10, .15, -.42), (.22, .60, .42), 1.4, 270); out.append(s)
    s = base("mago", "azul_real", "ouro_velho")
    s.add("ouro_velho", lambda p: np.min([curve(zz(p), smooth(q, 5), [.034, .032, .022, .001], None, 8, .14) for q in ([(.16, .30, .09), (.20, .38, .19), (.23, .50, .20), (.20, .60, .13)], [(.22, .22, .16), (.31, .27, .25), (.38, .37, .26), (.38, .46, .20)])], axis=0), (.08, .16, -.31), (.44, .63, .31), 1.1, 230)
    s.add("gelo", lambda p: np.min([crystal(p, (.19, .45, 0), .060, .155), crystal(p, (.25, .38, .055), .034, .100, (.4, 1, .4)), crystal(p, (.24, .38, -.06), .032, .090, (.4, 1, -.5)), crystal(p, (.11, .38, .04), .030, .085, (-.5, 1, .2)), crystal(zz(p), (.31, .13, .17), .026, .05, (1, .3, .6))], axis=0), (.03, .05, -.24), (.37, .62, .24), 1.0, 230); out.append(s)
    s = base("cacador", "couro_noite", "ouro_velho"); s.add("osso_velho", face(1.25), (.06, .0, -.18), (.46, .42, .18), 1.7, 180)
    s.add("ventania", lambda p: ball(zz(p), (.318, .224, .055), .022), (.27, .19, -.09), (.36, .26, .09), .3, 80)
    s.add("pluma", lambda p: np.min([feather(zz(p), (.10 - i * .03, .30 - i * .01, .06 + i * .035), (-.02 - i * .045, .58 - i * .045, .12 + i * .085), .042, (1, 0, .3), .011) for i in range(4)], axis=0), (-.24, .20, -.46), (.18, .62, .46), 1.4, 280)
    s.add("chifre", lambda p: curve(zz(p), smooth([(.18, .30, .08), (.12, .38, .17), (.16, .49, .22), (.26, .56, .19)], 5), [.036, .033, .022, .001], None, 10, .2), (.05, .26, -.27), (.31, .60, .27), .8, 180); out.append(s)
    s = base("ladino", "couro_noite", "aco_roxo")
    bl = [((.13, .28, -.17), (.36, .60, -.31)), ((.17, .30, -.06), (.44, .66, -.11)), ((.17, .30, .06), (.44, .66, .11)), ((.13, .28, .17), (.36, .60, .31))]
    def knife(p, a, b):
        a, b = A(a, float), A(b, float); y = b - a; L = np.linalg.norm(y); y /= L; x = np.cross(y, [0, 0, 1.0]); x /= np.linalg.norm(x); z = np.cross(x, y); q = p - a; u, v, n = q @ x, q @ y, q @ z; t = np.clip(v / L, 0, 1); u = u + .09 * np.sin(t * 2.4) * L * .6; w = .050 * (1 - t) ** .6 * (1 + .25 * (np.abs((t * 4) % 1 - .5) > .38)); d = np.maximum(np.abs(u) - w, np.abs(v - L / 2) - L / 2); return np.maximum(d, np.abs(n) - .014 * np.clip((w - np.abs(u)) / .02, 0, 1)) * .6
    s.add("aco_forjado", lambda p: np.min([knife(p, a, b) for a, b in bl], axis=0), (.05, .24, -.36), (.50, .70, .36), 1.4, 280)
    s.add("osso_velho", face(.80, -8, .27, .16), (.16, .0, -.12), (.44, .30, .12), 1.2, 160); s.add("nevoa", lambda p: ball(zz(p), (.338, .155, .035), .015), (.30, .13, -.06), (.37, .18, .06), .3, 70); out.append(s)
    s = base("sacerdote", "marfim", "ouro_velho")
    s.add("marfim", lambda p: np.min([feather(zz(p), (.12, .30 - i * .035, .07 + i * .025), (.10 + i * .055, .70 - i * .085, .13 + i * .075), .050 - i * .003, (1, 0, 0), .013) for i in range(5)], axis=0), (.0, .10, -.50), (.40, .73, .50), 1.9, 300)
    s.add("ouro_velho", lambda p: np.minimum(ring(spin(np.stack([p[..., 0] - .235, p[..., 1] - .22, p[..., 2]], -1), -28), (0, 0, 0), .062, .015, 0), rays(spin(np.stack([p[..., 0] - .235, p[..., 1] - .22, p[..., 2]], -1), -28), (0, 0, 0), .070, .135, 12, .018, .012, 0)), (.10, .06, -.16), (.36, .38, .16), .9, 190)
    s.add("sol", lambda p: ball(p, (.245, .226, 0), (.034, .040, .050)), (.18, .16, -.07), (.30, .29, .07), .4, 90); out.append(s)
    s = base("bruxo", "obsidiana", "aco_roxo")
    s.add("demonio", lambda p: demon(spin(np.stack([-(p[..., 2]), p[..., 1] - .285, p[..., 0] - .190], -1), -10, 0), 1.55), (.0, -.05, -.30), (.46, .52, .30), 2.4, 230)
    s.add("chifre", lambda p: np.minimum(curve(zz(p), smooth([(.17, .38, .09), (.10, .46, .22), (.17, .62, .31), (.33, .74, .28), (.42, .76, .19)], 6), [.058, .055, .044, .026, .001], None, 16, .22), curve(zz(p), smooth([(.24, .42, .05), (.27, .52, .08), (.36, .58, .08)], 5), [.026, .018, .001], None, 7, .2)), (-.02, .30, -.38), (.48, .80, .38), 1.3, 250)
    s.add("abismo", lambda p: np.minimum(ball(zz(p), (.340, .318, .060), .020), ball(p, (.315, .135, 0), (.052, .040, .052))), (.24, .08, -.10), (.38, .36, .10), .5, 130); out.append(s)
    s = base("druida", "casca", "folhagem")
    s.add("casca", lambda p: np.min([curve(zz(p), smooth(q, 5), r) for q, r in (([(.10, .27, .08), (.17, .40, .15), (.13, .53, .24), (.23, .64, .27)], [.042, .034, .024, .001]), ([(.16, .39, .14), (.28, .45, .17), (.33, .55, .18)], [.026, .017, .001]), ([(.13, .51, .23), (.03, .59, .27), (.03, .68, .26)], [.020, .013, .001]))], axis=0) + .004 * noise(p, 50, 2), (-.03, .20, -.33), (.38, .71, .33), 1.4, 250)
    s.add("folhagem", lambda p: np.min([feather(p, (.20 + .10 * math.cos(a), .20 + .06 * (i % 2), .27 * math.sin(a)), (.34 + .12 * math.cos(a), .14 + .07 * (i % 3), .40 * math.sin(a)), .050, (.3, 1, 0), .010) for i, a in enumerate([-1.25 + .28 * k for k in range(10)])], axis=0), (.08, .02, -.46), (.52, .42, .46), 1.4, 280)
    s.add("luar", lambda p: crystal(p, (.24, .30, 0), .056, .080, (.7, 1, 0)), (.14, .18, -.08), (.36, .42, .08), .4, 110); out.append(s)
    return out


ALL = [guerreiro(), ombro_guerreiro(), paladino(), ladino(), cajado("lend_mago", "azul_real", "ouro_velho", "gelo", "mago"), cajado("lend_sacerdote", "marfim", "ouro_velho", "sol", "sacerdote"),
       cajado("lend_druida", "casca", "ouro_velho", "luar", "druida"), bruxo(), arco(), escudo("tanque"), escudo("curandeiro")] + ombros()
