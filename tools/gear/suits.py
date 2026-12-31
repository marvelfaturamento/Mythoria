"""python3 suits.py [filtro]: relevos de peitoral e calca, vistos de frente.

Cada relevo e modelado e fotografado de cima: cor com transparencia e mapa de
relevo. No jogo ele e projetado sobre a roupa que ja acompanha o corpo, com
u = largura dos ombros e v = quadril ao pescoco (ou quadril ao tornozelo).
"""
import math, os, sys
import bpy
from mathutils import Matrix, Vector as V
from kit import Piece, paint

R = lambda deg, ax: Matrix.Rotation(math.radians(deg), 4, ax)
T = lambda *p: Matrix.Translation(V(p))
ST = {"placas": [("ferro_velho", "ferro", "ferro_velho", "ferro"), ("ferro", "aco", "bronze", "gema"), ("aco_escuro", "aco", "ouro", "arcano")],
      "malha": [("couro", "ferro_velho", "couro_escuro", "ferro"), ("aco_escuro", "ferro", "bronze", "gema"), ("aco_escuro", "verde", "ouro", "vento")],
      "couro": [("couro", "couro_escuro", "ferro_velho", "ferro"), ("couro_escuro", "couro", "bronze", "gema"), ("couro_escuro", "roxo", "aco", "bruma")],
      "tecido": [("pele", "couro", "couro_escuro", "osso"), ("azul", "branco", "bronze", "gema"), ("roxo", "azul", "ouro", "arcano")]}


def mirror(p, outline, depth, mat, rim=None, z=0, **k):
    p.slab(outline, depth, mat, rim, xf=T(0, 0, z), back=False, **k)
    return p.merge(Piece("x").slab(outline, depth, mat, rim, back=False, **k), T(0, 0, z) @ Matrix.Scale(-1, 4, (1, 0, 0)))


def line(p, pts, r, mat, z=.03):
    for s in (-1, 1): p.sweep([(x * s, y, z) for x, y in pts], [r] * len(pts), mat, 5)


def scales(p, x0, x1, y0, y1, step, mats, inside):
    r = 0; y = y0
    while y < y1:
        x = x0 + (step / 2 if r % 2 else 0)
        while x < x1:
            if inside(x, y):
                k = step * .56; p.slab([(0, -k), (k * .86, -k * .2), (k * .86, k), (-k * .86, k), (-k * .86, -k * .2)], .03, mats[(r * 3 + int(x * 40)) % len(mats)], xf=T(x, y, .012 * ((y1 - y) / step) * .2) @ R(-12, "X"), back=False)
            x += step
        y += step * .72; r += 1


def chest(style, t):
    """x de -0.5 a 0.5 (ombro a ombro), y de 0 (quadril) a 1 (pescoco)."""
    p = Piece(f"peito_{style}_{t}"); m, a, g, gem = ST[style][t]
    if style == "placas":
        mirror(p, [(.02, .56), (.02, .90), (.14, .97), (.30, .88), (.36, .70), (.30, .56), (.16, .50)], .07, a, g if t else m, .03)
        for i in range(3): mirror(p, [(.0, .50 - i * .13), (.24 - i * .02, .50 - i * .11), (.27 - i * .02, .38 - i * .11), (.0, .34 - i * .13)], .045, m if i % 2 else a, g if t == 2 else m, .02 - i * .004, inset=.10)
        line(p, [(0, .02), (.13, .05), (.26, .10), (.30, .14)], .016, g)
        if t:
            p.slab([(0, .46), (.07, .60), (.11, .78), (.05, .74), (0, .86), (-.05, .74), (-.11, .78), (-.07, .60)], .06, g, g, xf=T(0, 0, .09), back=False); p.gem((0, .66, .17), .038, gem, (0, 0, 1), .6)
        if t == 2:
            for s in (-1, 1):
                p.sweep([(s * .08, .60, .12), (s * .20, .64, .13), (s * .29, .76, .12), (s * .24, .88, .11), (s * .16, .84, .11)], [.018, .022, .020, .014, .003], g, 5)
                p.sweep([(s * .05, .42, .07), (s * .15, .44, .07), (s * .21, .38, .07)], [.014, .014, .003], g, 5)
    elif style == "malha":
        scales(p, -.36, .37, .04, .60, .085, [m, a, m], lambda x, y: abs(x) < .30 + .05 * y)
        mirror(p, [(.0, .56), (.0, .84), (.13, .95), (.31, .86), (.35, .68), (.22, .58)], .07, m, g if t else a, .05)
        for s in (-1, 1): p.slab([(-.030, 0), (.030, 0), (.030, .62), (-.030, .62)], .03, "couro", "couro_escuro", xf=T(s * .30, .40, .09) @ R(s * 28, "Z"), back=False)
        p.lathe([(0, .10), (.03, .09), (.05, .055)], g, (0, .66, .09), (0, 0, 1), 12)
        if t: p.gem((0, .66, .14), .040, gem, (0, 0, 1), .6)
        if t == 2:
            for i in range(6): p.slab([(0, 0), (.026, .06), (.010, .20), (-.026, .06)], .02, "pena" if i % 2 else "verde", xf=T(0, .66, .08) @ R(-75 + 30 * i, "Z") @ T(0, .09, 0), back=False)
            for s in (-1, 1): [p.horn((s * (.10 + i * .06), .90, .10), (s * (.11 + i * .065), .78, .13), .018, "osso") for i in range(3)]
    elif style == "couro":
        mirror(p, [(.03, .04), (.03, .92), (.14, .96), (.32, .84), (.36, .62), (.27, .34), (.29, .04)], .05, m, a, .02, inset=.12)
        for i in range(5): line(p, [(.0, .16 + i * .13), (.055, .20 + i * .13)], .010, "osso" if t == 0 else g, .06)
        for i, y in enumerate((.30, .50, .70)[:1 + t]):
            p.slab([(-.36, 0), (.36, .10), (.36, .17), (-.36, .07)], .035, a, "couro_escuro", xf=T(0, y, .06), back=False, inset=.10); p.slab([(-.05, -.04), (.05, -.04), (.05, .05), (-.05, .05)], .03, g, g, xf=T(-.12 + i * .12, y + .075, .09), back=False)
        if t == 2:
            for s in (-1, 1): p.blade([(0, .035, 0), (.16, .03, 0), (.28, .002, .02)], .02, "aco_escuro", "aco") if False else p.merge(Piece("q").blade([(0, .030, 0), (.15, .028, .01), (.27, .002, .03)], .02, "aco_escuro", "aco"), T(s * .20, .60, .10) @ R(s * 150, "Z"))
            p.gem((0, .80, .10), .038, gem, (0, 0, 1), .6)
    else:
        mirror(p, [(.0, .02), (.0, .96), (.09, 1.0), (.17, .80), (.10, .46), (.15, .02)], .04, a, g if t else m, .02, inset=.12)
        line(p, [(.36, .90), (.24, .70), (.17, .46), (.20, .20), (.27, .03)], .014, g); 
        if t:
            for i in range(4): p.gem((0, .18 + i * .16, .06), .024 + .004 * i, gem if i % 2 or t == 2 else g, (0, 0, 1), .5)
            for s in (-1, 1):
                for i in range(3): p.sweep([(s * .20, .30 + i * .17, .03), (s * .27, .35 + i * .17, .03), (s * .29, .43 + i * .17, .03), (s * .24, .45 + i * .17, .03)], [.010, .011, .009, .002], g, 4)
        if t == 2:
            p.sweep([(math.cos(q) * .11, .72 + math.sin(q) * .11, .07) for q in [math.tau * i / 18 for i in range(19)]], [.012] * 19, g, 5); p.gem((0, .72, .10), .046, gem, (0, 0, 1), .6)
            for i in range(8): p.slab([(-.012, .11), (.012, .11), (0, .17)], .015, g, xf=T(0, .72, .06) @ R(45 * i, "Z"), back=False)
    return p


def leg(style, t):
    """Uma perna: x de -0.5 a 0.5 da largura da coxa, y de 0 (quadril) a -1 (tornozelo)."""
    p = Piece(f"perna_{style}_{t}"); m, a, g, gem = ST[style][t]
    if style == "placas":
        p.slab([(-.22, -.40), (.22, -.40), (.30, -.10), (.18, -.04), (-.18, -.04), (-.30, -.10)], .06, a, g if t else m, back=False, inset=.12)
        p.slab([(0, -.60), (.17, -.52), (.20, -.42), (0, -.36), (-.20, -.42), (-.17, -.52)], .10, m, g, back=False)
        p.slab([(-.12, -.98), (.12, -.98), (.21, -.66), (0, -.58), (-.21, -.66)], .06, a, g if t else m, back=False, inset=.12)
        if t: p.gem((0, -.475, .12), .040, gem, (0, 0, 1), .6)
        if t == 2: p.sweep([(0, -.34, .08), (.10, -.24, .08), (.0, -.12, .08), (-.10, -.24, .08), (0, -.34, .08)], [.014] * 5, g, 5)
    elif style == "malha":
        scales(p, -.34, .35, -.42, -.02, .10, [m, a, m], lambda x, y: abs(x) < .34)
        p.slab([(0, -.62), (.18, -.50), (0, -.40), (-.18, -.50)], .08, m, g, back=False); p.slab([(-.10, -.97), (.10, -.97), (.19, -.66), (-.19, -.66)], .05, "couro", g if t else a, back=False)
        if t == 2: p.gem((0, -.50, .10), .035, gem, (0, 0, 1), .6)
    elif style == "couro":
        for i, y in enumerate((-.14, -.26, -.72, -.86)): p.slab([(-.36, 0), (.36, .03), (.36, .09), (-.36, .06)], .035, a, "couro_escuro", xf=T(0, y, .02), back=False, inset=.12); p.slab([(-.05, -.02), (.05, -.02), (.05, .07), (-.05, .07)], .03, g, xf=T(.08, y + .02, .05), back=False)
        p.slab([(0, -.62), (.17, -.50), (0, -.40), (-.17, -.50)], .07, m, g if t else a, back=False)
        if t == 2: p.gem((0, -.50, .08), .035, gem, (0, 0, 1), .6)
    else:
        for y in (-.90, -.95): p.sweep([(-.45, y, .01), (0, y - .02, .02), (.45, y, .01)], [.014] * 3, g, 4)
        if t:
            for x in (-.22, .22): p.sweep([(x, -.88, .01), (x * 1.25, -.60, .01), (x, -.34, .01), (x * 1.2, -.05, .01)], [.012] * 4, g, 4)
            p.slab([(0, -.84), (.06, -.72), (0, -.60), (-.06, -.72)], .03, a, g, back=False)
    return p


def cape(t, cls=0):
    """Capa: x de -0.5 a 0.5, y de 0 (gola) a -2 (barra)."""
    p = Piece("capa_1" if t == 1 else f"capa_2_{cls}"); g = ["ouro", "ouro", "ouro", "bronze", "aco", "ouro_claro", "prata", "bronze"][cls] if t == 2 else "bronze"
    for y in ((-1.90,) if t == 1 else (-1.92, -1.74)): p.sweep([(x, y - .05 * math.cos(x * math.pi), .03) for x in [-.47 + .094 * i for i in range(11)]], [.020] * 11, g, 5)
    for s in (-1, 1): p.sweep([(s * .465, y, .03) for y in (-.10, -.7, -1.3, -1.92)], [.018] * 4, g, 5)
    n = 5 if t == 1 else 7
    for i in range(n): p.slab([(0, -.05), (.036, 0), (0, .05), (-.036, 0)], .03, g, xf=T(-.36 + .72 * i / (n - 1), -1.83 - .05 * math.cos((-.36 + .72 * i / (n - 1)) * math.pi), .01), back=False)
    if t == 1: return p
    q = Piece("e"); a = ["brasa", "luz", "arcano", "vento", "bruma", "luz", "vazio", "lua"][cls]
    if cls == 0: q.slab([(0, -.30), (.10, -.10), (.24, .02), (.24, .20), (.10, .12), (0, .28), (-.10, .12), (-.24, .20), (-.24, .02), (-.10, -.10)], .06, "aco", g, back=False)
    elif cls == 1: [q.slab([(-.045, .11), (.045, .11), (0, .30 if i % 2 == 0 else .21)], .04, g, xf=R(30 * i, "Z"), back=False) for i in range(12)]
    elif cls == 2: [q.sweep([(math.cos(k) * .24 * w, math.sin(k) * .24 * h, .03) for k in [math.tau * i / 20 for i in range(21)]], [.016] * 21, g, 5) for w, h in ((1, .42), (.42, 1), (1, 1))]
    elif cls == 3: [q.slab([(0, .02), (.05, .12), (0, .34), (-.05, .12)], .03, g if i % 2 else "pena", xf=R(-100 + 40 * i, "Z") if i < 6 else T(0, -.1, 0), back=False) for i in range(6)]
    elif cls == 4: [q.sweep([(s * .05, -.28, .03), (s * .20, -.12, .03), (s * .22, .10, .03), (s * .08, .28, .03)], [.004, .040, .034, .002], g, 5) for s in (-1, 1)]
    elif cls == 5: [q.slab([(0, 0), (.05, .10), (.03, .30 - .035 * i), (-.04, .12)], .03, g, xf=T(s * .04, -.10 + i * .03, .01 * i) @ R(-s * (24 + 26 * i), "Z"), back=False) for s in (-1, 1) for i in range(4)]
    elif cls == 6: [q.sweep([(s * .08, -.05, .03), (s * .20, .02, .03), (s * .24, .16, .03), (s * .14, .28, .03)], [.05, .042, .028, .002], g, 6) for s in (-1, 1)]; q.slab([(-.10, -.22), (.10, -.22), (.14, .02), (0, .10), (-.14, .02)], .06, "osso", back=False)
    else: q.sweep([(math.cos(k) * .22, math.sin(k) * .22, .03) for k in [math.radians(60 + i * 24) for i in range(11)]], [.002, .022, .036, .044, .048, .05, .048, .044, .036, .022, .002], g, 6); [q.slab([(0, 0), (.035, .06), (0, .17), (-.035, .06)], .03, "folha", xf=T(.03, -.02, 0) @ R(-60 + 60 * i, "Z"), back=False) for i in range(3)]
    q.gem((0, 0 if cls not in (6,) else -.02, .08), .055, a, (0, 0, 1), .6)
    return p.merge(q, T(0, -.78, 0))


def shoot(p, box, size, out):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    me = bpy.data.meshes.new(p.name); me.from_pydata(p.v, [], p.f); names = sorted(set(p.m))
    for n in names: me.materials.append(paint(n))
    for q, n in zip(me.polygons, p.m): q.material_index = names.index(n)
    ob = bpy.data.objects.new(p.name, me); sc = bpy.context.scene; sc.collection.objects.link(ob)
    bpy.context.view_layer.objects.active = ob; ob.select_set(True)
    bpy.ops.object.mode_set(mode="EDIT"); bpy.ops.mesh.select_all(action="SELECT"); bpy.ops.mesh.normals_make_consistent(); bpy.ops.object.mode_set(mode="OBJECT")
    x0, x1, y0, y1 = box; cam = bpy.data.objects.new("c", bpy.data.cameras.new("c")); sc.collection.objects.link(cam); sc.camera = cam
    cam.data.type = "ORTHO"; cam.data.ortho_scale = max(x1 - x0, y1 - y0); cam.location = ((x0 + x1) / 2, (y0 + y1) / 2, 5)
    sc.render.resolution_x, sc.render.resolution_y = size; sc.render.film_transparent = True; sc.render.engine = "CYCLES"; sc.cycles.samples = 16; sc.cycles.use_denoising = False; sc.cycles.max_bounces = 0
    sc.world = bpy.data.worlds.new("w"); sc.view_settings.view_transform = "Standard"; sc.render.image_settings.file_format = "PNG"; sc.render.image_settings.color_mode = "RGBA"
    for kind in ("cor", "relevo"):
        for mat in me.materials:
            t = mat.node_tree
            if kind == "relevo":
                bev = [n for n in t.nodes if n.bl_idname == "ShaderNodeBevel"][0]; em = t.nodes.new("ShaderNodeEmission"); mad = t.nodes.new("ShaderNodeVectorMath"); mad.operation = "MULTIPLY_ADD"
                mad.inputs[1].default_value = (.5,) * 3; mad.inputs[2].default_value = (.5,) * 3; t.links.new(bev.outputs[0], mad.inputs[0]); t.links.new(mad.outputs[0], em.inputs[0]); src = em
            else: src = t.nodes["cor"]
            t.links.new(src.outputs[0], t.nodes["saida"].inputs[0])
        if kind == "relevo": sc.view_settings.view_transform = "Raw"
        if kind == "relevo": break  # o jogo usa so a cor; a luz ja esta pintada
        sc.render.filepath = os.path.join(out, f"{p.name}_{kind}.png"); bpy.ops.render.render(write_still=True)
    print("TRAJE", p.name, flush=True)


if __name__ == "__main__":
    out = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "assets", "gear"); f = sys.argv[1] if len(sys.argv) > 1 else ""
    for s in ST:
        for t in range(3):
            if f in f"peito_{s}_{t}": shoot(chest(s, t), (-.55, .55, -.05, 1.05), (512, 512), out)
            if f in f"perna_{s}_{t}": shoot(leg(s, t), (-.5, .5, -1.0, 0.0), (384, 384), out)
    for c in range(-1, 8):
        name = "capa_1" if c < 0 else f"capa_2_{c}"
        if f in name: shoot(cape(1 if c < 0 else 2, max(c, 0)), (-.5, .5, -2.0, 0.0), (256, 512), out)
