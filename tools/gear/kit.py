"""Pecas de equipamento originais do Mythoria: modelagem, pintura e exportacao.

Eixos do jogo: Y para cima, Z para a frente, empunhadura na origem.
Cada peca vira um GLB com uma malha leve e texturas pintadas (cor, relevo,
metal/aspereza e brilho). Nada aqui vem de outro jogo ou pacote.
"""
import math, os, tempfile
import bpy, bmesh
from mathutils import Matrix, Quaternion, Vector as V

# nome: cor, metal, aspereza, brilho
PALETTE = {
    "ferro": ("#7d858c", .85, .52, 0), "ferro_velho": ("#5f5e5a", .7, .72, 0),
    "aco": ("#a9b9c8", .9, .36, 0), "aco_escuro": ("#3d4654", .85, .45, 0),
    "ouro": ("#d9a441", .92, .33, 0), "bronze": ("#a06b38", .85, .46, 0),
    "ouro_claro": ("#f0cf82", .92, .28, 0), "prata": ("#d5dee6", .92, .28, 0),
    "couro": ("#6b4229", 0, .82, 0), "couro_escuro": ("#38241d", 0, .85, 0),
    "madeira": ("#7a5233", 0, .8, 0), "madeira_escura": ("#4a3226", 0, .8, 0),
    "madeira_viva": ("#6d5a34", 0, .85, 0), "osso": ("#d8c7a0", 0, .7, 0),
    "azul": ("#2c4f94", .1, .6, 0), "vermelho": ("#93291f", .1, .6, 0),
    "verde": ("#3b6b35", .05, .7, 0), "roxo": ("#53317f", .1, .6, 0),
    "branco": ("#e9e2d0", .05, .6, 0), "folha": ("#6fa03c", 0, .7, 0),
    "pele": ("#8d7a63", 0, .95, 0), "pena": ("#3f8d86", 0, .8, 0),
    "brasa": ("#ff7a24", 0, .5, 1.0), "luz": ("#ffd878", 0, .4, .9),
    "arcano": ("#59b6ff", 0, .25, .95), "vazio": ("#b45cff", 0, .35, .95),
    "lua": ("#7dffae", 0, .3, .9), "vento": ("#58f0d8", 0, .35, .9),
    "bruma": ("#a7ff5a", 0, .35, .85), "gema": ("#c8344a", 0, .2, .25),
}


def rgb(h):
    c = [int(h[i:i + 2], 16) / 255 for i in (1, 3, 5)]
    return [x / 12.92 if x <= .04045 else ((x + .055) / 1.055) ** 2.4 for x in c]


class Piece:
    def __init__(self, name, size=512):
        self.name, self.size, self.v, self.f, self.m = name, size, [], [], []

    # -- geometria ---------------------------------------------------------
    def add(self, verts, faces, mat):
        o = len(self.v)
        self.v += [V(p) for p in verts]
        self.f += [[o + i for i in f] for f in faces]
        self.m += [mat] * len(faces)
        return self

    def merge(self, other, xf=Matrix.Identity(4)):
        o = len(self.v)
        flip = xf.determinant() < 0
        self.v += [xf @ p for p in other.v]
        self.f += [[o + i for i in (reversed(f) if flip else f)] for f in other.f]
        self.m += other.m
        return self

    def lathe(self, rows, mat, a=(0, 0, 0), up=(0, 1, 0), n=10, squash=(1, 1), cap=True, spin=0.0):
        """rows: (distancia no eixo, raio[, material]) da base ao topo."""
        q = V((0, 1, 0)).rotation_difference(V(up).normalized())
        verts, faces, mats = [], [], []
        for r in rows:
            for i in range(n):
                t = math.tau * i / n + spin
                verts.append(V(a) + q @ V((math.cos(t) * r[1] * squash[0], r[0], math.sin(t) * r[1] * squash[1])))
        for k in range(len(rows) - 1):
            for i in range(n):
                j = (i + 1) % n
                faces.append([k * n + i, (k + 1) * n + i, (k + 1) * n + j, k * n + j])
                mats.append(rows[k][2] if len(rows[k]) > 2 else mat)
        if cap:
            faces += [list(range(n)), list(reversed(range((len(rows) - 1) * n, len(rows) * n)))]
            mats += [mat, rows[-1][2] if len(rows[-1]) > 2 else mat]
        o = len(self.v)
        self.v += verts; self.f += [[o + i for i in f] for f in faces]; self.m += mats
        return self

    def sweep(self, pts, radii, mat, n=6, squash=(1, 1), side=(0, 0, 1)):
        """Tubo que segue uma curva; serve para chifres, raizes e arcos."""
        pts = [V(p) for p in pts]
        verts, faces = [], []
        for k, p in enumerate(pts):
            d = (pts[min(k + 1, len(pts) - 1)] - pts[max(k - 1, 0)]).normalized()
            x = d.cross(V(side)); x = x.normalized() if x.length > .01 else d.orthogonal().normalized()
            z = x.cross(d).normalized()
            for i in range(n):
                t = math.tau * i / n
                verts.append(p + x * math.cos(t) * radii[k] * squash[0] + z * math.sin(t) * radii[k] * squash[1])
        for k in range(len(pts) - 1):
            for i in range(n):
                j = (i + 1) % n
                faces.append([k * n + i, k * n + j, (k + 1) * n + j, (k + 1) * n + i])
        faces += [list(reversed(range(n))), list(range((len(pts) - 1) * n, len(pts) * n))]
        return self.add(verts, faces, mat)

    def slab(self, outline, depth, mat, rim=None, inset=.16, rise=.35, xf=Matrix.Identity(4), back=True):
        """Placa a partir de um contorno XY: borda saltada e miolo chanfrado."""
        c = sum((V((x, y)) for x, y in outline), V((0, 0))) / len(outline)
        n = len(outline)
        ring = lambda s, z: [xf @ V((*(c + (V(p) - c) * s), z)) for p in outline]
        rows = [ring(1, 0), ring(.985, depth), ring(1 - inset * .55, depth * 1.12), ring(1 - inset, depth * (1 - rise))]
        verts = [p for r in rows for p in r] + [xf @ V((c.x, c.y, depth * (1.25 - rise * .4)))]
        faces, mats = [], []
        for k in range(3):
            for i in range(n):
                j = (i + 1) % n
                faces.append([k * n + i, k * n + j, (k + 1) * n + j, (k + 1) * n + i]); mats.append(rim or mat)
        for i in range(n):
            faces.append([3 * n + i, 3 * n + (i + 1) % n, 4 * n]); mats.append(mat)
        if back:
            faces.append(list(reversed(range(n)))); mats.append(rim or mat)
        o = len(self.v)
        self.v += verts; self.f += [[o + i for i in f] for f in faces]; self.m += mats
        return self

    def twin(self, outline, depth, mat, rim=None, **k):
        """Placa igual nos dois lados (cabecas de machado, guardas)."""
        base = k.pop("xf", Matrix.Identity(4))
        self.slab(outline, depth, mat, rim, xf=base, back=False, **k)
        other = Piece("x").slab(outline, depth, mat, rim, back=False, **k)
        return self.merge(other, base @ Matrix.Scale(-1, 4, (0, 0, 1)))

    def blade(self, rows, thick, mat, edge, core=None):
        """rows: (y, meia largura, desvio x). Fio claro, plano e vinco central."""
        prof = [(-1, 0), (-.72, .55), (-.2, 1), (.2, 1), (.72, .55), (1, 0), (.72, -.55), (.2, -1), (-.2, -1), (-.72, -.55)]
        n = len(prof)
        verts = [V((r[2] + a * r[1], r[0], b * thick * min(1, r[1] / rows[0][1] + .15) * (.62 if core and abs(a) < .3 else 1)))
                 for r in rows for a, b in prof]
        faces, mats = [], []
        for k in range(len(rows) - 1):
            for i in range(n):
                faces.append([k * n + i, (k + 1) * n + i, (k + 1) * n + (i + 1) % n, k * n + (i + 1) % n])
                mats.append(edge if i in (0, 4, 5, 9) else (core if core and i in (2, 7) and k < len(rows) - 2 else mat))
        faces += [list(range(n)), list(reversed(range((len(rows) - 1) * n, len(rows) * n)))]
        mats += [mat, edge]
        o = len(self.v)
        self.v += verts; self.f += [[o + i for i in f] for f in faces]; self.m += mats
        return self

    def gem(self, at, r, mat, up=(0, 1, 0), tall=1.5, n=6):
        return self.lathe([(-r * tall, r * .05), (-r * .25, r), (r * .25, r), (r * tall, r * .05)], mat, at, up, n)

    def ball(self, at, r, mat, up=(0, 1, 0), flat=1.0, n=8):
        return self.lathe([(-r * flat, r * .1), (-r * .72 * flat, r * .7), (0, r), (r * .72 * flat, r * .7), (r * flat, r * .1)], mat, at, up, n)

    def horn(self, base, tip, r, mat, bend=(0, 0, 0), n=6, seg=5, tipmat=None):
        a, b, c = V(base), V(tip), V(bend)
        pts = [a.lerp(b, t) + c * math.sin(math.pi * t) for t in [k / seg for k in range(seg + 1)]]
        rad = [r * (1 - t) ** .8 + r * .03 for t in [k / seg for k in range(seg + 1)]]
        cut = seg - 1 if tipmat else seg
        self.sweep(pts[:cut + 1], rad[:cut + 1], mat, n)
        return self.sweep(pts[cut:], rad[cut:], tipmat, n) if tipmat else self

    # -- pintura -----------------------------------------------------------
    def build(self, out):
        bpy.ops.wm.read_factory_settings(use_empty=True)
        me = bpy.data.meshes.new(self.name)
        me.from_pydata(self.v, [], self.f)
        names = sorted(set(self.m))
        for n in names: me.materials.append(paint(n))
        for p, m in zip(me.polygons, self.m): p.material_index = names.index(m)
        ob = bpy.data.objects.new(self.name, me)
        bpy.context.scene.collection.objects.link(ob)
        bpy.context.view_layer.objects.active = ob; ob.select_set(True)
        bm = bmesh.new(); bm.from_mesh(me)
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        bmesh.ops.triangulate(bm, faces=bm.faces)
        for e in bm.edges: e.smooth = len(e.link_faces) == 2 and e.calc_face_angle(0) < math.radians(42)
        for f in bm.faces: f.smooth = True
        bm.to_mesh(me); bm.free()
        bpy.ops.object.mode_set(mode="EDIT"); bpy.ops.mesh.select_all(action="SELECT")
        bpy.ops.uv.smart_project(angle_limit=math.radians(60), island_margin=.006, area_weight=.3)
        bpy.ops.uv.pack_islands(margin=.006)
        bpy.ops.object.mode_set(mode="OBJECT")
        sc = bpy.context.scene
        sc.render.engine = "CYCLES"; sc.cycles.device = "CPU"; sc.cycles.samples = 12 if self.size <= 512 else 8
        sc.view_settings.view_transform = "Standard"
        if sc.world is None: sc.world = bpy.data.worlds.new("w")
        maps = {}
        for kind in ("cor", "relevo", "orm", "brilho"):
            if kind == "brilho" and not any(PALETTE[n][3] for n in names): continue
            img = bpy.data.images.new(kind, self.size, self.size)
            if kind in ("relevo", "orm"): img.colorspace_settings.name = "Non-Color"
            for mat in me.materials:
                t = mat.node_tree; node = t.nodes.get("alvo") or t.nodes.new("ShaderNodeTexImage")
                node.name = "alvo"; node.image = img; t.nodes.active = node
                src = t.nodes["pbr" if kind == "relevo" else kind].outputs[0]
                t.links.new(src, t.nodes["saida"].inputs[0])
            sc.cycles.samples = 10 if kind == "cor" else 4
            bpy.ops.object.bake(type="NORMAL" if kind == "relevo" else "EMIT", margin=6)
            img.filepath_raw = os.path.join(tempfile.gettempdir(), f"{self.name}_{kind}.png")
            img.file_format = "PNG"; img.save(); maps[kind] = img
        final = bpy.data.materials.new(self.name); final.use_nodes = True
        t = final.node_tree; b = t.nodes["Principled BSDF"]
        def tex(k):
            n = t.nodes.new("ShaderNodeTexImage"); n.image = maps[k]; return n
        t.links.new(tex("cor").outputs[0], b.inputs["Base Color"])
        sep = t.nodes.new("ShaderNodeSeparateColor"); t.links.new(tex("orm").outputs[0], sep.inputs[0])
        t.links.new(sep.outputs[1], b.inputs["Roughness"]); t.links.new(sep.outputs[2], b.inputs["Metallic"])
        nm = t.nodes.new("ShaderNodeNormalMap"); t.links.new(tex("relevo").outputs[0], nm.inputs["Color"])
        t.links.new(nm.outputs[0], b.inputs["Normal"])
        if "brilho" in maps:
            t.links.new(tex("brilho").outputs[0], b.inputs["Emission Color"]); b.inputs["Emission Strength"].default_value = 1
        me.materials.clear(); me.materials.append(final)
        for p in me.polygons: p.material_index = 0
        bpy.ops.export_scene.gltf(filepath=os.path.join(out, self.name + ".glb"), export_format="GLB", export_yup=False,
                                  export_image_format="JPEG", export_jpeg_quality=86, export_animations=False)
        print("PECA %s tri=%d" % (self.name, len(me.polygons)), flush=True)


# altura neutra da luz de cima e sua forca; os chefes, bem maiores, mudam os dois
LIGHT = [.45, 1.0]
# pele: sem granulado nem relevo miudo
SMOOTH = set()


def paint(name, dense=False):
    """Pintura estilizada: luz de cima, sombra nas dobras, borda clara e pinceladas."""
    h, metal, rough, glow = PALETTE[name]
    m = bpy.data.materials.new(name); m.use_nodes = True
    t = m.node_tree; N = t.nodes; L = t.links; N.clear()
    def node(kind, **p):
        n = N.new(kind)
        for k, v in p.items(): setattr(n, k, v)
        return n
    def math_(op, a, b, clamp=False):
        n = node("ShaderNodeMath", operation=op, use_clamp=clamp)
        for i, x in enumerate((a, b)):
            if isinstance(x, (int, float)): n.inputs[i].default_value = x
            else: L.new(x, n.inputs[i])
        return n.outputs[0]
    node("ShaderNodeOutputMaterial", name="saida")
    geo = node("ShaderNodeNewGeometry"); co = node("ShaderNodeTexCoord")
    ao = node("ShaderNodeAmbientOcclusion", samples=10); ao.inputs["Distance"].default_value = .10
    near = node("ShaderNodeAmbientOcclusion", samples=8); near.inputs["Distance"].default_value = .022
    if dense:
        # Escultura densa: a curvatura marca quinas (claras) e sulcos (escuros).
        curv = geo.outputs["Pointiness"]
        edge = math_("MULTIPLY", math_("SUBTRACT", curv, .515), 9, True); hollow = math_("MULTIPLY", math_("SUBTRACT", .488, curv), 8, True)
    else:
        bev = node("ShaderNodeBevel", samples=8); bev.inputs["Radius"].default_value = .010
        dot = node("ShaderNodeVectorMath", operation="DOT_PRODUCT"); L.new(bev.outputs[0], dot.inputs[0]); L.new(geo.outputs["Normal"], dot.inputs[1])
        crease = math_("MULTIPLY", math_("SUBTRACT", 1, dot.outputs["Value"]), 7, True)
        edge = math_("MULTIPLY", crease, math_("POWER", near.outputs["AO"], 3))
    sepn = node("ShaderNodeSeparateXYZ"); L.new(geo.outputs["Normal"], sepn.inputs[0])
    stretch = node("ShaderNodeMapping"); stretch.inputs["Scale"].default_value = (9, 3.2, 9); L.new(co.outputs["Object"], stretch.inputs[0])
    big = node("ShaderNodeTexNoise"); big.inputs["Scale"].default_value = 1.4; big.inputs["Detail"].default_value = 3; L.new(stretch.outputs[0], big.inputs["Vector"])
    fine = node("ShaderNodeTexNoise"); fine.inputs["Scale"].default_value = 7 if metal > .5 else 5; fine.inputs["Detail"].default_value = 5; L.new(stretch.outputs[0], fine.inputs["Vector"])
    grain = math_("ADD", math_("MULTIPLY", big.outputs[0], .75), math_("MULTIPLY", fine.outputs[0], .45))
    if name in SMOOTH: grain = math_("ADD", .44, math_("MULTIPLY", big.outputs[0], .16))
    posy = node("ShaderNodeSeparateXYZ"); L.new(co.outputs["Object"], posy.inputs[0])
    rise = math_("MULTIPLY", math_("SUBTRACT", posy.outputs["Y"], LIGHT[0]), (.22 if metal > .5 else .08) * LIGHT[1])
    light = math_("ADD", math_("ADD", rise, math_("MULTIPLY", sepn.outputs["Y"], .13)), math_("SUBTRACT", math_("MULTIPLY", grain, 1.0 if metal > .5 else .6), .02 if metal > .5 else -.20))
    shade = math_("MULTIPLY", light, math_("ADD", .30, math_("MULTIPLY", math_("POWER", ao.outputs["AO"], 1.35), .82)))
    if dense: shade = math_("MULTIPLY", shade, math_("SUBTRACT", 1.12, math_("MULTIPLY", hollow, .55)))
    ramp = node("ShaderNodeValToRGB"); base = V(rgb(h))
    cool = V((.018, .016, .045))
    rich = V([x ** 1.12 * 1.12 for x in base])
    stops = [(.0, cool.lerp(base, .12)), (.26, cool.lerp(rich, .62)), (.54, rich), (.95, base.lerp(V((1, .95, .82)), .42 if metal > .5 else .13))]
    for i, (p, c) in enumerate(stops):
        e = ramp.color_ramp.elements[i] if i < 2 else ramp.color_ramp.elements.new(p)
        e.position = p; e.color = (*c, 1)
    L.new(shade, ramp.inputs[0])
    hi = node("ShaderNodeMix", data_type="RGBA"); hi.inputs[7].default_value = (*base.lerp(V((1, .96, .86)), .62 if metal > .5 else .30), 1)
    L.new(math_("MULTIPLY", edge, .85 if metal > .5 else .55), hi.inputs[0]); L.new(ramp.outputs[0], hi.inputs[6])
    cor = node("ShaderNodeEmission", name="cor"); L.new(hi.outputs[2], cor.inputs[0])
    comb = node("ShaderNodeCombineColor")
    L.new(ao.outputs["AO"], comb.inputs[0]); comb.inputs[2].default_value = metal
    L.new(math_("SUBTRACT", math_("ADD", rough - .10, math_("MULTIPLY", fine.outputs[0], .04 if name in SMOOTH else .22)), math_("MULTIPLY", edge, .15), True), comb.inputs[1])
    orm = node("ShaderNodeEmission", name="orm"); L.new(comb.outputs[0], orm.inputs[0])
    bri = node("ShaderNodeEmission", name="brilho"); gr = node("ShaderNodeValToRGB"); gr.color_ramp.elements[0].color = (*[x * .55 for x in base], 1); gr.color_ramp.elements[0].position = .38
    gr.color_ramp.elements[1].color = (*base.lerp(V((1, 1, 1)), .55), 1); gr.color_ramp.elements[1].position = .64; L.new(big.outputs[0], gr.inputs[0]); L.new(gr.outputs[0], bri.inputs[0])
    L.new(math_("MULTIPLY", math_("ADD", .45, math_("MULTIPLY", big.outputs[0], .9)), glow), bri.inputs[1])
    pbr = node("ShaderNodeBsdfPrincipled", name="pbr"); bump = node("ShaderNodeBump")
    bump.inputs["Strength"].default_value = 0.0 if name in SMOOTH else .22; bump.inputs["Distance"].default_value = .012
    L.new(fine.outputs[0], bump.inputs["Height"]); (None if dense else L.new(bev.outputs[0], bump.inputs["Normal"])); L.new(bump.outputs[0], pbr.inputs["Normal"])
    return m
