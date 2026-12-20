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

Os modelos existentes utilizam o padrão Corvino, com exceção do Kitsune
masculino personalizado, cuja movimentação e física da cauda já trabalhadas
foram preservadas. Um novo GLB rigged para essa raça seguirá o padrão comum.
Uma raça totalmente nova ainda precisa ser registrada em `data/races/races.json`
e sua apresentação no menu deve ser validada.
