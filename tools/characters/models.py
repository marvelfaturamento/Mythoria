import os
R = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..")
C = os.path.join(R, "assets", "characters") + "/"
# A elfa e um modelo local (fora do git): ELFA aponta para o arquivo instalado.
M = {"minotauro_M": os.environ.get("MINO", C + "minotauro/minotauro_M_rigged.glb"), "humano_F": C + "humano/humano_F_rigged.glb", "orc_M": C + "orc/orc_M_rigged.glb", "velyriano_F": C + "velyriano/velyriano_F_rigged.glb", "elfa_noturna_F": os.environ.get("ELFA", C + "elfa_noturna/elfa_noturna_F_rigged.glb"), "corvo_M": C + "corvo/corvo_M_marrow.glb", "minotauro_F": C + "minotauro/minotauro_F_rigged.glb", "kitsune_M": C + "kitsune/runtime_model/kitsune_M.gltf"}
