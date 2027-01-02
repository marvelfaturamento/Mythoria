# Importar personagens com a movimentação padrão do Mythoria

A biblioteca Corvino contém 142 animações. O jogo aplica a movimentação de
gameplay automaticamente aos modelos humanoides compatíveis, por meio de
retargeting; os arquivos de movimentação não precisam ser exportados novamente.

## Substituir o modelo de uma raça existente

1. Exporte o personagem do Marrow em **Rigged / GLB**, com a malha já vinculada
   ao esqueleto. Não é necessário usar Add to pack nem exportar animações.
2. Copie o arquivo para `assets/characters/<id>/<id>_<sexo>_rigged.glb`.
   O sexo é `M` ou `F` (maiúsculo).
3. Abra o jogo e escolha a linhagem e o sexo. Confira as movimentações e a
   deformação da malha. A biblioteca também está no seletor de animações.

Exemplos:

- `assets/characters/orc/orc_M_rigged.glb`
- `assets/characters/orc/orc_F_rigged.glb`
- `assets/characters/lupareo/lupareo_F_rigged.glb`

O arquivo novo tem prioridade sobre o protótipo. Não precisa modificar scripts.
Para voltar ao modelo anterior, mova esse GLB para fora da pasta do projeto.
O Corvino original com as 142 animações deve permanecer em
`assets/characters/corvo/corvo_M_marrow.glb` como fonte da biblioteca.

## Compatibilidade

O esqueleto deve possuir os ossos humanoides do Marrow (Hips, Spine, Chest,
Neck, Head, braços, mãos, pernas e pés) ou nomes equivalentes já reconhecidos.
Caudas, asas, dedos e anatomias não humanoides podem exigir rig adicional.
Os tamanhos e texturas são preservados; diferenças anatômicas podem exigir
ajustes visuais de peso ou articulações.

O padrão Corvino permanece para combate, caminhada, danças e modelos masculinos.
Com o GLB da elfa noturna instalado em `assets/characters/elfa_noturna/elfa_noturna_F_rigged.glb`,
o Sprint e o salto da elfa são reutilizados pelas personagens femininas compatíveis,
com a opção de testar os três clipes do pacote no menu. A remoção desse GLB ativa o padrão Corvino novamente.
O padrão Corvino também permanece no Kitsune
masculino personalizado. O sistema independente da cauda do Kitsune não é
substituído pela biblioteca de movimentação.
O Minotauro masculino personalizado em `assets/characters/minotauro/minotauro_M_rigged.glb` usa a biblioteca Corvino, altura de 2,20 m e cadência 10% menor, sem reduzir a velocidade de deslocamento. Preserve os créditos do Marrow.
Uma raça totalmente nova ainda precisa ser registrada em `data/races/races.json`
e sua apresentação no menu deve ser validada.

## Corpos feitos a partir da arte em T

Os 24 corpos de `tools/characters/povos` nascem de quatro vistas (homem e mulher,
frente e costas). `preparar.py` recorta e mede profundidade, `corpo.py` monta o
volume e pinta, `rig.py` cria o esqueleto e a pose de descanso, `cauda.py` faz a
cauda com seis ossos e `aparencia.py` gera olhos, mascaras e pinturas de guerra.
As medidas de cada povo ficam em `povos.py`. O teste `tests/drawn_bodies.gd`
confere todos (com `TUDO=1`, veste armadura em cada um).
