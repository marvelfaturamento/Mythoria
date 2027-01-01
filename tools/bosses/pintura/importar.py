"""Escreve os .import com compressao de placa de video para as pinturas."""
import glob, os
ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "../../.."))
TPL = """[remap]

importer="texture"
type="CompressedTexture2D"

[deps]

source_file="res://%s"

[params]

compress/mode=2
compress/high_quality=%s
compress/lossy_quality=0.7
compress/hdr_compression=1
compress/normal_map=2
compress/channel_pack=0
mipmaps/generate=true
mipmaps/limit=-1
roughness/mode=0
roughness/src_normal=""
process/fix_alpha_border=false
process/premult_alpha=false
process/normal_map_invert_y=false
process/hdr_as_srgb=false
process/hdr_clamp_exposure=false
process/size_limit=0
detect_3d/compress_to=0
"""
for f in glob.glob(ROOT + "/assets/bosses/*/*.webp") + glob.glob(ROOT + "/assets/bosses/*/recorte.png"):
    if not os.path.exists(f + ".import"): open(f + ".import", "w").write(TPL % (os.path.relpath(f, ROOT), "true" if "recorte" not in f else "false"))
