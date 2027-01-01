"""Barra de habilidades: laje de pedra, 10 nichos e dragoes-gargula nas pontas.

Esculpe por campos de distancia e renderiza a moldura em PNG transparente.
Uma unidade = 100 px da interface. python3 skillbar.py [escala] [amostras]
"""
import bpy, math, os, sys
import numpy as np
from skimage.measure import marching_cubes
from sculpt import *
A3 = lambda *v: np.array(v, float)
SLOTS, PITCH, SIZE, ROW_Y = 10, .55, .52, -.385
scene = bpy.context.scene


def mesh(name, fn, lo, hi, step, mat):
    lo, hi = np.array(lo, float), np.array(hi, float); n = np.ceil((hi - lo) / step).astype(int) + 1; vol = np.empty(n, "f4")
    ys, zs = lo[1] + np.arange(n[1]) * step, lo[2] + np.arange(n[2]) * step
    for a in range(0, n[0], 24):
        xs = lo[0] + np.arange(a, min(n[0], a + 24)) * step; vol[a:a + len(xs)] = fn(np.stack(np.meshgrid(xs, ys, zs, indexing="ij"), -1))
    v, f, _, _ = marching_cubes(vol, 0); v = v * step + lo; me = bpy.data.meshes.new(name); me.from_pydata(v.tolist(), [], f[:, ::-1].tolist()); me.update()
    me.shade_smooth(); me.materials.append(mat); ob = bpy.data.objects.new(name, me); scene.collection.objects.link(ob)
    if sum((me.polygons[i].normal @ me.polygons[i].normal) for i in range(1)) and np.dot(np.cross(v[f[0][2]] - v[f[0][0]], v[f[0][1]] - v[f[0][0]]), [0, 0, 1]) is None: me.flip_normals()
    return ob


def material(name, color, rough, metal, edge, dirt, bump=.25, scale=14, glow=0):
    m = bpy.data.materials.new(name); m.use_nodes = True; N, K = m.node_tree.nodes, m.node_tree.links; b = N["Principled BSDF"]; b.inputs["Roughness"].default_value = rough; b.inputs["Metallic"].default_value = metal
    if glow: b.inputs["Base Color"].default_value = (*color, 1); b.inputs["Emission Color"].default_value = (*color, 1); b.inputs["Emission Strength"].default_value = glow; return m
    geo = N.new("ShaderNodeNewGeometry"); ramp = N.new("ShaderNodeValToRGB"); e = ramp.color_ramp.elements; e[0].position, e[1].position = .43, .58; e[0].color, e[1].color = (*dirt, 1), (*edge, 1); mid = e.new(.50); mid.color = (*color, 1)
    nz = N.new("ShaderNodeTexNoise"); nz.inputs["Scale"].default_value = scale; nz.inputs["Detail"].default_value = 8; mix = N.new("ShaderNodeMix"); mix.data_type = "RGBA"; mix.blend_type = "MULTIPLY"; mix.inputs[0].default_value = .55
    nr = N.new("ShaderNodeValToRGB"); nr.color_ramp.elements[0].position, nr.color_ramp.elements[1].position = .32, .66; nr.color_ramp.elements[0].color = (.35, .35, .38, 1); tc = N.new("ShaderNodeTexCoord"); bp = N.new("ShaderNodeBump"); bp.inputs["Strength"].default_value = bump; bp.inputs["Distance"].default_value = .02
    ao = N.new("ShaderNodeAmbientOcclusion"); ao.inputs["Distance"].default_value = .12; mul = N.new("ShaderNodeMix"); mul.data_type = "RGBA"; mul.blend_type = "MULTIPLY"; mul.inputs[0].default_value = .85
    K.new(tc.outputs["Object"], nz.inputs["Vector"]); K.new(geo.outputs["Pointiness"], ramp.inputs[0]); K.new(nz.outputs[0], nr.inputs[0]); K.new(ramp.outputs[0], mix.inputs[6]); K.new(nr.outputs[0], mix.inputs[7]); K.new(mix.outputs[2], mul.inputs[6]); K.new(ao.outputs["Color"], mul.inputs[7]); K.new(mul.outputs[2], b.inputs["Base Color"]); K.new(nz.outputs[0], bp.inputs["Height"]); K.new(bp.outputs[0], b.inputs["Normal"]); return m


STONE = material("pedra", (.060, .068, .095), .82, 0, (.26, .29, .36), (.020, .022, .035), .5)
DARK = material("nicho", (.035, .037, .055), .9, 0, (.10, .11, .15), (.008, .008, .014), .4)
GOLD = material("ouro", (.62, .36, .10), .30, 1, (1, .76, .34), (.14, .055, .015), .12, 30)
HIDE = material("gargula", (.070, .082, .115), .55, 0, (.34, .40, .52), (.022, .022, .038), .35, 26)
SKIN = material("membrana", (.20, .026, .022), .50, 0, (.52, .12, .06), (.05, .012, .018), .4, 18)
BONE = material("garra", (.50, .44, .34), .42, 0, (.90, .82, .66), (.10, .07, .05), .1)
EMBER = material("brasa", (1, .28, .05), .4, 0, 0, 0, glow=9); RUNE = material("runa", (1, .20, .02), .4, 0, 0, 0, glow=1.1)


def rbox(x, y, w, h, r): return np.hypot(np.maximum(np.abs(x) - w + r, 0), np.maximum(np.abs(y) - h + r, 0)) + np.minimum(np.maximum(np.abs(x) - w + r, np.abs(y) - h + r), 0) - r
def near(x): k = np.clip(np.round(x / PITCH - .5), -SLOTS // 2, SLOTS // 2 - 1); return x - (k + .5) * PITCH


def bar():
    W = SLOTS * PITCH / 2 + .09; H = .345
    def outline(p): return np.minimum(rbox(p[..., 0], p[..., 1] - ROW_Y, W, H, .05), np.maximum(np.abs(p[..., 0]) + np.abs(p[..., 1] - ROW_Y - .30) * 1.3 - .62, -9))
    def slab(p):
        d = outline(p); q = near(p[..., 0]); hole = rbox(q, p[..., 1] - ROW_Y, SIZE / 2 + .005, SIZE / 2 + .005, .045); z = p[..., 2]
        body = np.maximum(d, np.abs(z + .02) - .11 - .018 * np.clip(-d / .05, 0, 1)); return np.maximum(body, -np.maximum(hole, .02 - z)) + .006 * noise(p * A3(1, 1, .4), 9, 3)
    lo, hi = (-W - .08, ROW_Y - H - .06, -.16), (W + .08, ROW_Y + H + .20, .16)
    mesh("laje", slab, lo, hi, .0105, STONE)
    def trims(p):
        q = near(p[..., 0]); hole = rbox(q, p[..., 1] - ROW_Y, SIZE / 2, SIZE / 2, .045); rim = np.hypot(hole - .0015, p[..., 2] - .118) - .0125; edge = np.hypot(outline(p) + .012, p[..., 2] - .115) - .019
        stud = np.stack([np.abs(np.abs(p[..., 0]) - W + .035), np.abs(p[..., 1] - ROW_Y) - H + .035, p[..., 2] - .125], -1); return np.minimum(np.minimum(rim, edge), length(stud) - .030)
    mesh("filetes", trims, lo, hi, .0085, GOLD)
    def runes(p):
        k = np.round(p[..., 0] / .11); q = p[..., 0] - k * .11; y = np.abs(p[..., 1] - ROW_Y) - .304; t = (k * 7 % 5); d = np.minimum(np.maximum(np.abs(q) - .006, np.abs(y) - .019), np.maximum(np.abs(q - .012 * np.sign(t - 2)) - .016, np.abs(y - .006 * (t - 2)) - .005)); return np.maximum(np.maximum(d, np.abs(p[..., 2] - .108) - .006), np.abs(p[..., 0]) - W + .09)
    mesh("runas", runes, (-W, ROW_Y - H, .09), (W, ROW_Y + H, .13), .0046, RUNE)
    # joia central com garras
    c = A3(0, ROW_Y + .385, .13); mesh("garras", lambda p: np.min([curve(mirror(p), smooth(q, 5), r) for q, r in (([(.02, .09, .10), (.16, .075, .12), (.36, .0, .12), (.46, -.045, .12)], [.030, .026, .018, .004]), ([(.05, -.04, .12), (.11, .0, .14), (.075, .10, .14), (.0, .155, .12)], [.016, .018, .014, .004]))], axis=0), (-.52, -.10, .05), (.52, .20, .20), .006, GOLD)
    mesh("joia", lambda p: np.hypot(np.hypot(p[..., 0], (p[..., 1] - c[1]) * .9), (p[..., 2] - .13) * 1.3) - .052, (-.07, c[1] - .08, .06), (.07, c[1] + .08, .20), .005, EMBER)
    return W


def dragon():
    """Perfil voltado para +x (para dentro da barra), empoleirado na borda."""
    o = []
    spine = smooth([(-.16, -.20, 0), (-.13, -.02, 0), (.0, .16, .02), (.06, .34, .04), (.05, .50, .05), (.13, .63, .06), (.25, .66, .07)], 7); rad = [.125, .150, .165, .120, .085, .075, .070]
    scales = lambda p: .0055 * np.abs(np.sin(p[..., 0] * 62 + p[..., 1] * 30) * np.sin(p[..., 1] * 62 - p[..., 0] * 30))
    def body(p):
        d = curve(p, spine, rad); d = smin(d, ball(p, (-.13, -.16, .09), (.15, .165, .11)), .05); d = smin(d, ball(p, (.045, .12, .12), (.075, .10, .07)), .05); return d + scales(p) + .004 * noise(p, 40, 2)
    o.append(mesh("corpo", body, (-.36, -.40, -.22), (.38, .80, .26), .0068, HIDE))
    # placas do ventre
    def belly(p): return np.min([curve(p, [(.10 + .105 * math.sin(.55 + k * .36) - .02, -.10 + .072 * k, .115), (.135 + .085 * math.sin(.55 + k * .36) - .02, -.11 + .072 * k, .03), (.115 + .085 * math.sin(.55 + k * .36) - .02, -.10 + .072 * k, -.06)], [.020, .034, .020]) for k in range(8)], axis=0)
    o.append(mesh("ventre", belly, (.0, -.20, -.12), (.34, .50, .16), .0065, GOLD))
    # cabeca
    H = A3(.27, .665, .07); h = lambda p: (p - H)
    def head(p):
        q = h(p); q = np.stack([q[..., 0], q[..., 1], np.abs(q[..., 2])], -1); d = ball(q, (0, .0, 0), (.088, .078, .068)); d = smin(d, cone(q, (.04, -.004, 0), (.215, -.040, 0), .058, .034), .03); d = smin(d, cone(q, (-.02, .052, .045), (.10, .038, .046), .026, .016), .016)
        d = smin(d, ball(q, (.212, -.016, .022), (.024, .020, .016)), .012); d = smin(d, curve(q, smooth([(-.01, -.050, .038), (.06, -.098, .034), (.17, -.122, .012), (.205, -.110, 0)], 5), [.034, .027, .021, .014]), .018); d = smin(d, cone(q, (-.03, -.03, .055), (-.11, -.055, .10), .024, .003), .014)
        d = smax(d, -np.maximum(ball(q, (.15, -.078, 0), (.115, .026, .06)), -9), .008); return smax(d, -ball(q, (.060, .016, .062), (.024, .015, .018)), .006) + .0035 * np.abs(np.sin(q[..., 0] * 90) * np.sin(q[..., 1] * 90))
    o.append(mesh("cabeca", head, H + A3(-.16, -.17, -.13), H + A3(.27, .12, .13), .0046, HIDE))
    zz = lambda q: np.stack([q[..., 0], q[..., 1], np.abs(q[..., 2])], -1)
    o.append(mesh("chifres", lambda p: np.min([curve(zz(h(p)), smooth(a, 6), r, None, n, .18) for a, r, n in (([(-.03, .055, .040), (-.12, .105, .060), (-.20, .20, .070), (-.19, .32, .060), (-.13, .385, .05)], [.034, .031, .024, .014, .001], 14), ([(-.055, .015, .055), (-.14, .03, .085), (-.20, .085, .10)], [.020, .014, .001], 7), ([(.19, .0, .0), (.215, .035, .0), (.205, .07, 0)], [.015, .010, .001], 0))] + [cone(zz(h(p)), (x, -.055 + .004 * i, .026 - .003 * i), (x + .006, -.088, .026 - .003 * i), .0095, .001) for i, x in enumerate((.085, .115, .145, .175, .20))] + [cone(zz(h(p)), (x, -.112, .018), (x + .004, -.074, .020), .0085, .001) for x in (.10, .135, .17)], axis=0), H + A3(-.30, -.16, -.14), H + A3(.27, .42, .14), .0048, BONE))
    o.append(mesh("olho", lambda p: ball(zz(h(p)), (.062, .014, .050), (.018, .012, .013)), H + A3(.02, -.02, -.08), H + A3(.10, .05, .08), .003, EMBER))
    # espinhos do dorso
    sp = np.array(smooth(spine, 3)); back = []
    for k in range(6, len(sp) - 12, 9):
        t = sp[min(k + 2, len(sp) - 1)] - sp[max(k - 2, 0)]; n = A3(-t[1], t[0], 0) / (np.linalg.norm(t) + 1e-9); r = np.interp(k / (len(sp) - 1), np.linspace(0, 1, 7), rad); back.append((sp[k] + n * r * .82, sp[k] + n * (r + .085) + A3(0, -.03, 0), .030))
    o.append(mesh("espinhos", lambda p: np.min([cone(p, a, b, r, .001) for a, b, r in back], axis=0), (-.45, -.35, -.08), (.35, .85, .14), .0062, BONE))
    # patas com garras agarrando a borda
    def legs(p): return np.min([smin(curve(p, smooth(a, 5), r), ball(p, c, (.072, .042, .060)), .03) for a, r, c in (([(.06, .12, .15), (.14, -.02, .20), (.10, -.15, .19), (.19, -.27, .19)], [.060, .050, .038, .034], (.205, -.285, .19)), ([(-.10, -.16, .17), (.02, -.17, .24), (-.06, -.30, .20), (.02, -.345, .20)], [.085, .066, .042, .036], (.03, -.35, .20)), ([(.04, .10, -.08), (.20, .02, -.08), (.22, -.14, -.06), (.31, -.25, -.04)], [.055, .045, .034, .030], (.325, -.262, -.04)))], axis=0) + scales(p) * .7
    o.append(mesh("patas", legs, (-.26, -.42, -.18), (.44, .24, .34), .0066, HIDE))
    o.append(mesh("garras", lambda p: np.min([curve(p, [(x + .045, y, z + dz), (x + .088, y + .012, z + dz * 1.3), (x + .098, y - .055, z + dz * 1.4)], [.017, .014, .001]) for x, y, z in ((.205, -.28, .19), (.03, -.345, .20), (.325, -.257, -.04)) for dz in (-.040, 0, .040)], axis=0), (-.02, -.44, -.14), (.48, -.20, .30), .0045, BONE))
    o.append(mesh("cauda", lambda p: curve(p, smooth([(-.20, -.22, 0), (-.36, -.34, .03), (-.56, -.33, .06), (-.68, -.18, .07), (-.62, -.03, .07), (-.52, -.05, .07)], 8), [.098, .074, .052, .038, .026, .012]) + scales(p) * .8, (-.78, -.46, -.12), (-.08, .05, .18), .0066, HIDE)); o.append(mesh("ferrao", lambda p: np.min([cone(p, (-.535, -.05, .07), (-.43, -.10, .07), .034, .001), cone(p, (-.535, -.05, .07), (-.50, .035, .07), .020, .001), cone(p, (-.545, -.05, .07), (-.55, -.14, .07), .020, .001)], axis=0), (-.62, -.18, .0), (-.40, .06, .14), .0045, BONE))
    # asas: ossos e membrana recortada
    def wing(dx, dz, k, tag):
        root, elbow, wrist = A3(-.06, .18, 0), A3(-.24, .46, 0), A3(-.20, .86, 0); tips = [A3(-.47, 1.02, 0), A3(-.72, .78, 0), A3(-.80, .46, 0), A3(-.66, .16, 0)]
        S = lambda v, z=0: v * A3(k, k, 1) + A3(dx, dz * .15, dz + z); zc = lambda p: .10 * np.sin((p[..., 0] - dx) * 3.2) * np.sign(dz)
        bones = [([S(root), S(elbow), S(wrist)], [.052, .042, .030])] + [([S(wrist), S((wrist + t) / 2 + A3(-.02, .07, 0)), S(t)], [.026, .020, .004]) for t in tips[:3]] + [([S(elbow), S((elbow + tips[3]) / 2 + A3(0, .05, 0)), S(tips[3])], [.026, .020, .004])]
        w = lambda p: np.stack([p[..., 0], p[..., 1], p[..., 2] - zc(p)], -1)
        o.append(mesh("osso" + tag, lambda p: np.min([curve(w(p), smooth(a, 5), r) for a, r in bones], axis=0), (-.95 + dx, .05, dz - .20), (.10 + dx, 1.12, dz + .20), .0072, HIDE))
        edge = [root, elbow, wrist]
        scal = lambda a, b, pull: [a * (1 - t) ** 2 + ((a + b) / 2 * (1 - pull) + A3(-.24, .44, 0) * pull) * 2 * t * (1 - t) + b * t * t for t in np.linspace(0, 1, 9)]
        pts = [wrist] + scal(tips[0], tips[1], .55) + scal(tips[1], tips[2], .55)[1:] + scal(tips[2], tips[3], .55)[1:] + scal(tips[3], A3(-.16, -.02, 0), .45)[1:] + [root, elbow]; P = [tuple(S(v)[:2]) for v in pts]
        rib = lambda p: .010 * np.abs(np.sin(np.arctan2(p[..., 1] - S(wrist)[1], p[..., 0] - S(wrist)[0]) * 15))
        o.append(mesh("pele" + tag, lambda p: np.maximum(poly(w(p), P), np.abs(w(p)[..., 2] - dz) - .012 - rib(p) * .6) * .8, (-.95 + dx, -.06, dz - .20), (.10 + dx, 1.12, dz + .20), .0072, SKIN)); o.append(mesh("unha" + tag, lambda p: curve(w(p), [S(wrist), S(wrist + A3(.03, .07, 0)), S(wrist + A3(.10, .09, 0))], [.022, .015, .001]), S(wrist) + A3(-.05, -.05, -.2), S(wrist) + A3(.15, .15, .2), .005, BONE))
    wing(-.02, .13, .90, "1"); wing(.16, -.16, .84, "2")
    return o


def main():
    scale = float(sys.argv[1]) if len(sys.argv) > 1 else 2.5; samples = int(sys.argv[2]) if len(sys.argv) > 2 else 96
    for ob in list(bpy.data.objects): bpy.data.objects.remove(ob)
    W = bar(); left = dragon(); import mathutils
    for side in (-1, 1):
        for ob in left:
            c = ob if side < 0 else bpy.data.objects.new(ob.name + "_d", ob.data)
            if side > 0: scene.collection.objects.link(c)
            c.matrix_world = mathutils.Matrix.Translation((side * (W + .13), ROW_Y + .30, .03)) @ mathutils.Matrix.Diagonal((-side, 1, 1, 1))
    cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam")); scene.collection.objects.link(cam); scene.camera = cam; cam.data.type = "ORTHO"; cam.data.ortho_scale = 7.9; cam.location = (0, .155, 8)
    for loc, e, size, col in (((-3, 5, 5), 520, 3, (1, .90, .76)), ((4, 3, 5), 300, 4, (.62, .74, 1)), ((0, -3, 4), 110, 5, (1, .55, .28)), ((0, 4, -3), 700, 5, (.70, .82, 1))):
        l = bpy.data.objects.new("l", bpy.data.lights.new("l", "AREA")); l.data.energy = e; l.data.size = size; l.data.color = col; l.location = loc; l.rotation_euler = (mathutils.Vector((0, 0, 0)) - mathutils.Vector(loc)).to_track_quat("-Z", "Y").to_euler(); l.visible_camera = False; l.visible_glossy = True; scene.collection.objects.link(l)
    world = bpy.data.worlds.new("w"); scene.world = world; world.use_nodes = True; world.node_tree.nodes["Background"].inputs[0].default_value = (.10, .12, .18, 1); world.node_tree.nodes["Background"].inputs[1].default_value = .35
    scene.render.engine = "CYCLES"; scene.cycles.samples = samples; scene.cycles.use_denoising = False; scene.render.film_transparent = True; scene.view_settings.view_transform = "Standard"; scene.render.resolution_x = int(790 * scale); scene.render.resolution_y = int(184 * scale); scene.render.image_settings.color_mode = "RGBA"
    out = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "assets", "ui")); os.makedirs(out, exist_ok=True)
    beasts = [o for o in scene.collection.objects if o.type == "MESH" and o.name.split("_d")[0] in {b.name for b in left}]; frame = [o for o in scene.collection.objects if o.type == "MESH" and o not in beasts]
    for o in beasts: o.visible_camera = False  # so a sombra deles cai na moldura
    scene.render.filepath = os.path.join(out, "barra_habilidades.png"); bpy.ops.render.render(write_still=True)
    for o in beasts: o.visible_camera = True
    for o in frame: o.visible_camera = False
    scene.render.filepath = os.path.join(out, "barra_dragoes.png"); bpy.ops.render.render(write_still=True); print("BARRA", out)


main()
