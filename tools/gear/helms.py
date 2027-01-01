"""Capacetes. Cranio de meia largura 0,10 centrado na origem: y cima, z frente.

A parte do rosto (viseira, queixo) fica deslocada em x = 1 e so e usada por
racas sem focinho, bico ou chifres na frente.
"""
import numpy as np
from sculpt import *
from legends import feather, crystal, ring, rays, demon
from sets import STYLE, HEAVY, sm, line2

FACE = A((1.0, 0, 0))
zz = lambda p: np.stack([p[..., 0], p[..., 1], np.abs(p[..., 2])], -1)


def shell(p, r, t, low):
    """Casco: elipsoide oco aberto abaixo de low(z)."""
    d = np.abs(ball(p, (0, .006, -.006), r)) - t; return smax(d, low(p[..., 2]) - p[..., 1], .006)
def rimline(p, r, low, w):
    q = p - A((0, .006, -.006)); f = length(q / A(r)) - 1; return np.hypot(f * min(r) , p[..., 1] - low(p[..., 2])) - w


def elmo(name, cls, rich):
    P, S, L, R, G = STYLE[cls]; s = Sculpt(name, 3000 if rich else 1700, 1024 if rich else 512, 190); lo, hi = (-.34, -.20, -.30), (.34, .46, .30); m = mirror
    heavy = cls in ("guerreiro", "paladino", "placas", "malha"); cloth = cls in ("mago", "sacerdote", "bruxo", "tecido", "ladino"); worn = lambda p: .0012 * noise(p, 90, 5)
    low = (lambda z: np.where(z > .03, .030, .030 - .135 * sm((.03 - z) / .05))) if not cloth else (lambda z: np.where(z > .02, .040 , .040 - .175 * sm((.02 - z) / .045)))
    r = (.116, .134, .138) if heavy else (.113, .129, .134)
    gom = lambda p: .0035 * np.abs(np.sin(np.arctan2(p[..., 0], p[..., 2] + .02) * 4)) ** .6
    s.add(P if not cloth else S if cls != "ladino" else L, lambda p: shell(p, r, .0065, low) - gom(p) * (p[..., 1] > .03) + worn(p), lo, hi, 1.1); s.add(R, lambda p: rimline(p, r, low, .0085), lo, hi, .8)
    # testeira com bico e quilha central
    brow = smooth([(0, .010), (.050, .028), (.105, .020), (.112, .052), (.062, .078), (0, .100)], 4); bz = lambda p: np.stack([np.abs(p[..., 0]), p[..., 1], p[..., 2] - np.sqrt(np.clip(.0205 - p[..., 0] ** 2 * 1.35 - np.clip(p[..., 1] - .03, 0, 1) ** 2 * .9, 0, 1))], -1)
    s.add(R if cloth else S, lambda p: np.maximum(poly(bz(p), brow), np.abs(bz(p)[..., 2]) - .010) * .8, (-.15, -.02, .0), (.15, .13, .2), .8); s.add(R, lambda p: np.hypot(line2(bz(p), brow, 0), bz(p)[..., 2] - .008) - .0060, (-.15, -.02, .0), (.15, .13, .2), .6)
    s.add(G, lambda p: ball(p, (0, .060, .146), (.014, .020, .012)), (-.03, .03, .11), (.03, .09, .18), .25, 70)
    if not cloth: s.add(R, lambda p: np.maximum(np.abs(p[..., 0]) - .011 * (1 if rich else .8), np.abs(ball(p, (0, .006, -.006), r) - .010) - .010) + 9 * np.maximum(0, .05 - p[..., 1]), lo, hi, .5)
    f = lambda q: q - FACE; fl, fh = A((.84, -.20, -.10)), A((1.16, .08, .20))
    if heavy:
        cheek = smooth([(.030, -.120), (.090, -.100), (.118, -.03), (.118, .030), (.070, .024), (.050, -.02), (.034, -.045)], 4); cz = lambda p: np.stack([np.abs(p[..., 0]), p[..., 1], p[..., 2] - np.sqrt(np.clip(.0182 - p[..., 0] ** 2 * 1.25, 0, 1)) + .10 * np.clip(-p[..., 1] - .05, 0, 1)], -1)
        s.add(P, lambda p: np.maximum(poly(cz(f(p)), cheek), np.abs(cz(f(p))[..., 2]) - .009) * .75, fl, fh, .8); s.add(R, lambda p: np.hypot(line2(cz(f(p)), cheek + [cheek[0]], 0), cz(f(p))[..., 2] - .006) - .0062, fl, fh, .7)
        if rich: s.add(S, lambda p: np.min([np.maximum(box(np.stack([np.abs(f(p)[..., 0]), f(p)[..., 1] + .052 + .019 * k + .25 * np.abs(f(p)[..., 0]), f(p)[..., 2] - .128 + .9 * f(p)[..., 0] ** 2 * 3], -1), (0, 0, 0), (.040, .0065, .008), .003), -1) for k in range(4)], axis=0), fl, fh, .5)
    if cloth:  # capuz caido nos ombros e mascara
        s.add(P if cls != "ladino" else S, lambda p: smax(np.abs(ball(p, (0, -.01, -.035), (.136, .160, .150))) - .008 - .005 * np.sin(np.arctan2(p[..., 1], p[..., 2]) * 9), np.maximum(p[..., 2] - .045 - .25 * np.clip(p[..., 1], 0, 1), -.150 - p[..., 1]), .01), lo, hi, 1.2)
        s.add(R, lambda p: np.hypot(ball(p, (0, -.01, -.035), (.136, .160, .150)), p[..., 2] - .045 - .25 * np.clip(p[..., 1], 0, 1)) - .0085, lo, hi, .7)
        if cls in ("ladino", "bruxo"): s.add(L, lambda p: np.maximum(np.maximum(np.abs(ball(f(p), (0, -.02, .0), (.105, .125, .132))) - .006, f(p)[..., 1] + .022 + .18 * np.abs(f(p)[..., 0])), np.maximum(-.105 - f(p)[..., 1], .02 - f(p)[..., 2])), fl, fh, .7)
    if not rich:
        if cls == "malha": s.add("osso", lambda p: curve(m(p), smooth([(.11, .05, 0), (.17, .08, .0), (.19, .15, .02), (.17, .20, .03)], 4), [.026, .022, .014, .001], None, 7, .15), lo, hi, .9)
        if cls == "placas": s.add(R, lambda p: np.maximum(np.abs(p[..., 0]) - .010, poly(p[..., [2, 1, 0]], [(.10, .12), (.06, .20), (-.05, .215), (-.14, .15), (-.12, .09), (0, .13)])), lo, hi, .6)
        return s
    if cls == "guerreiro":
        s.add("chifre", lambda p: curve(m(p), smooth([(.105, .055, .0), (.190, .060, .01), (.245, .140, .04), (.235, .260, .06), (.190, .340, .05)], 6), [.040, .038, .032, .020, .001], None, 14, .2), lo, hi, 1.6, 230); s.add(R, lambda p: np.minimum(ring(m(p)[..., [1, 2, 0]], (.056, .0, .125), .040, .009), ring(m(p)[..., [1, 2, 0]], (.058, .003, .165), .037, .007)), lo, hi, .6)
        s.add("aco_forjado", lambda p: np.min([cone(p, (0, .125 - .012 * i * i * .5, .07 - .065 * i), (0, .245 - .025 * i, .055 - .10 * i), .022, .001) for i in range(4)], axis=0), lo, hi, .9); s.add("osso_velho", lambda p: skull(p - A((0, .075, .125)), .52, False), (-.08, .01, .06), (.08, .16, .24), 1.0, 130)
    elif cls == "paladino":
        s.add("marfim", lambda p: np.min([feather(m(p), (.112, .030 + .016 * i, .03 - .016 * i), (.190 + .022 * i, .300 - .052 * i, -.05 - .030 * i), .028, (1, 0, 0), .010) for i in range(4)], axis=0), lo, hi, 1.6, 250)
        s.add(R, lambda p: np.minimum(np.maximum(rays(p - A((0, .13, -.06)), (0, 0, 0), .130, .285, 20, .018, .010), .02 - p[..., 1]), np.maximum(ring(p, (0, .13, -.06), .135, .010), -p[..., 1])), lo, (.34, .46, .30), 1.4, 260); s.add(G, lambda p: ball(m(p), (.122, .045, .02), (.014, .026, .026)), lo, hi, .4)
    elif cls == "mago":
        s.add(R, lambda p: np.min([curve(m(p), smooth(q, 5), t) for q, t in (([(.05, .09, .09), (.085, .19, .09), (.07, .30, .05)], [.018, .014, .001]), ([(.105, .06, .04), (.165, .16, .02), (.175, .28, -.02)], [.019, .015, .001]), ([(.11, .04, -.02), (.20, .09, -.05), (.25, .18, -.08)], [.018, .014, .001]))], axis=0), lo, hi, 1.2, 230); s.add(G, lambda p: np.min([crystal(p, (0, .195, .085), .030, .080), crystal(m(p), (.125, .215, .02), .014, .04)], axis=0), lo, hi, .6)
    elif cls == "cacador":
        s.add("osso_velho", lambda p: skull(np.stack([p[..., 0], p[..., 1] - .100, p[..., 2] - .055], -1), 1.12, False), (-.16, -.02, -.10), (.16, .24, .26), 1.9, 200); s.add(G, lambda p: ball(m(p), (.049, .109, .155), .018), (-.08, .07, .11), (.08, .15, .19), .3, 90)
        s.add("pluma", lambda p: np.min([feather(m(p), (.07, .09 - .01 * i, -.05 - .02 * i), (.13 + .045 * i, .32 - .06 * i, -.15 - .02 * i), .030, (1, 0, .4), .010) for i in range(4)], axis=0), lo, hi, 1.3, 240); s.add("chifre", lambda p: curve(m(p), smooth([(.09, .14, .0), (.16, .20, -.02), (.18, .31, .01)], 5), [.024, .018, .001], None, 8, .2), lo, hi, .7)
    elif cls == "ladino":
        s.add("aco_forjado", lambda p: np.min([np.maximum(poly(w, [(0, .165), (.018, .03), (0, -.01), (-.018, .03)]), np.abs(w[..., 2]) - .006) * .7 for w in (spin(m(p) - A((.035 + .035 * i, .105 - .022 * i, .085 - .05 * i)), 14 + 16 * i) for i in range(3))], axis=0), lo, hi, 1.1, 250); s.add(G, lambda p: ball(m(f(p)), (.040, .006, .118), (.022, .008, .012)), fl, fh, .3, 120)
    elif cls == "sacerdote":
        s.add(R, lambda p: np.minimum(ring(p, (0, .17, -.10), .150, .012), rays(p, (0, .17, -.10), .158, .235, 16, .014, .009)), lo, (.34, .46, .30), 1.3, 250); s.add(P, lambda p: np.maximum(poly(bz(p), [(0, .06), (.072, .07), (.060, .17), (0, .255)]), np.abs(p[..., 2] - .118 + .25 * (p[..., 1] - .07)) - .012) * .8, lo, hi, .9); s.add(R, lambda p: np.hypot(line2(m(p), [(.072, .07), (.060, .17), (0, .255)], 0), p[..., 2] - .124 + .25 * (p[..., 1] - .07)) - .0075, lo, hi, .6); s.add(G, lambda p: crystal(p, (0, .155, .118), .020, .045), lo, hi, .4)
        s.add(R, lambda p: np.min([cone(m(p), (.118, .03 - .02 * k, .045), (.118, .018 - .02 * k, .045), .007, .007) for k in range(6)], axis=0), lo, hi, .3)
    elif cls == "bruxo":
        s.add("chifre", lambda p: np.minimum(curve(m(p), smooth([(.085, .10, .04), (.17, .155, .0), (.215, .265, -.05), (.165, .370, -.07), (.10, .385, -.05)], 6), [.042, .040, .032, .020, .001], None, 16, .22), curve(m(p), smooth([(.11, .04, .02), (.185, .03, .04), (.225, .075, .08)], 5), [.026, .020, .001], None, 8, .2)), lo, hi, 1.6, 240); s.add("demonio", lambda p: demon(p - A((0, .085, .115)), .55), (-.10, -.02, .04), (.10, .17, .22), 1.0, 130); s.add(G, lambda p: ball(m(f(p)), (.040, .008, .120), (.020, .008, .012)), fl, fh, .3, 120)
    elif cls == "druida":
        s.add("casca", lambda p: np.min([curve(m(p), smooth(q, 5), t) for q, t in (([(.08, .09, .02), (.15, .18, .0), (.15, .29, -.02), (.21, .40, -.01)], [.030, .024, .018, .001]), ([(.15, .19, 0), (.235, .225, .02), (.27, .31, .02)], [.019, .013, .001]), ([(.15, .28, -.02), (.09, .34, -.01), (.085, .42, -.02)], [.015, .010, .001]))], axis=0) + .003 * noise(p, 60, 2), lo, hi, 1.5, 250)
        s.add("folhagem", lambda p: np.min([feather(m(p), (.03 + .03 * i, .10 - .018 * i, .11 - .045 * i), (.085 + .055 * i, .19 - .03 * i, .125 - .07 * i), .026, (0, 1, .4), .008) for i in range(5)], axis=0), lo, hi, 1.1, 230); s.add(G, lambda p: crystal(p, (0, .125, .125), .020, .042), lo, hi, .3)
    return s


CLASSES = ["guerreiro", "paladino", "mago", "cacador", "ladino", "sacerdote", "bruxo", "druida"]
ALL = [elmo("elmo_" + c, c, True) for c in CLASSES] + [elmo("elmo_" + f, f, False) for f in ("placas", "malha", "couro", "tecido")]
