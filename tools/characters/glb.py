"""Leitura crua de GLB/glTF: posicoes, UV, pesos e cor, sem passar por cena."""
import json, os, struct, io
import numpy as np
from PIL import Image
T = {5120: "i1", 5121: "u1", 5122: "<i2", 5123: "<u2", 5125: "<u4", 5126: "<f4"}; C = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4, "MAT4": 16}


class Glb:
    def __init__(self, path):
        raw = open(path, "rb").read(); self.dir = os.path.dirname(path)
        if raw[:4] == b"glTF": n = struct.unpack("<I", raw[12:16])[0]; self.j = json.loads(raw[20:20 + n]); self.bin = raw[20 + n + 8:]
        else: self.j = json.loads(raw); self.bin = open(os.path.join(self.dir, self.j["buffers"][0]["uri"]), "rb").read()
        ps = [p for m in self.j["meshes"] for p in m["primitives"]]; off = 0; P = []; U = []; F = []; N = []; J = []; W = []
        for p in ps: a = p["attributes"]; P.append(self.acc(a["POSITION"])); U.append(self.acc(a["TEXCOORD_0"])); N.append(self.acc(a["NORMAL"])); J.append(self.acc(a["JOINTS_0"]).astype(int)); w = self.acc(a["WEIGHTS_0"]); W.append(w.astype(float) / (1 if w.dtype.kind == "f" else np.iinfo(w.dtype).max)); F.append(self.acc(p["indices"]).reshape(-1, 3).astype(int) + off); off += len(P[-1])
        self.P, self.U, self.F = np.concatenate(P).astype(float), np.concatenate(U).astype(float), np.concatenate(F); self.N, self.J, self.W = np.concatenate(N).astype(float), np.concatenate(J), np.concatenate(W); self.joints = [self.j["nodes"][i].get("name", "") for i in self.j["skins"][0]["joints"]]; mat = self.j["materials"][ps[0]["material"]]
        t = mat["pbrMetallicRoughness"].get("baseColorTexture"); self.img = self.image(self.j["textures"][t["index"]]) if t else None
    def acc(self, i):
        a = self.j["accessors"][i]; v = self.j["bufferViews"][a["bufferView"]]; d = np.dtype(T[a["componentType"]]); c = C[a["type"]]; st = v.get("byteStride", d.itemsize * c); o = v.get("byteOffset", 0) + a.get("byteOffset", 0)
        if st == d.itemsize * c: return np.frombuffer(self.bin, d, a["count"] * c, o).reshape(a["count"], c)
        return np.lib.stride_tricks.as_strided(np.frombuffer(self.bin, "u1", st * (a["count"] - 1) + d.itemsize * c, o), (a["count"], d.itemsize * c), (st, 1)).copy().view(d).reshape(a["count"], c)
    def image(self, t):
        t = t.get("source", t.get("extensions", {}).get("EXT_texture_webp", {}).get("source")); im = self.j["images"][t]
        if "uri" in im: return Image.open(os.path.join(self.dir, im["uri"])).convert("RGB")
        v = self.j["bufferViews"][im["bufferView"]]; return Image.open(io.BytesIO(self.bin[v.get("byteOffset", 0):v.get("byteOffset", 0) + v["byteLength"]])).convert("RGB")
    def color(self, uv):
        if not hasattr(self, "pix"): self.pix = np.asarray(self.img)
        a = self.pix; h, w = a.shape[:2]; return a[(uv[:, 1] % 1 * h).astype(int).clip(0, h - 1), (uv[:, 0] % 1 * w).astype(int).clip(0, w - 1)] / 255
    def raster(self, N):
        """Mapa de posicao 3D em UV, com uma borda para evitar costura."""
        out = np.full((N, N, 3), np.nan); uv = (self.U % 1.0) * N
        for f in self.F:
            a, b, c = uv[f]; lo = np.floor(np.minimum(np.minimum(a, b), c)).astype(int); hi = np.ceil(np.maximum(np.maximum(a, b), c)).astype(int)
            if (hi - lo).max() > N // 3: continue
            x, y = np.meshgrid(np.arange(lo[0], hi[0] + 1) + .5, np.arange(lo[1], hi[1] + 1) + .5); den = (b[1] - c[1]) * (a[0] - c[0]) + (c[0] - b[0]) * (a[1] - c[1])
            if abs(den) < 1e-12: continue
            l1 = ((b[1] - c[1]) * (x - c[0]) + (c[0] - b[0]) * (y - c[1])) / den; l2 = ((c[1] - a[1]) * (x - c[0]) + (a[0] - c[0]) * (y - c[1])) / den; l3 = 1 - l1 - l2; k = (l1 > -.35) & (l2 > -.35) & (l3 > -.35)
            xi, yi = (x[k] - .5).astype(int) % N, (y[k] - .5).astype(int) % N; out[yi, xi] = l1[k, None] * self.P[f[0]] + l2[k, None] * self.P[f[1]] + l3[k, None] * self.P[f[2]]
        return out
