# Padrão de encaixe das armaduras — Mythoria

A malha do personagem, o esqueleto deformador e o equipamento são três
camadas diferentes. Uma armadura importada não deve alterar o esqueleto
do personagem para se adaptar ao esqueleto (ou tamanho) do modelo de origem.

## Referências anatômicas

Usar os centros articulares em repouso (global rest do Skeleton3D) do
personagem **já calibrado**. O mapeamento de nomes é feito por
`Shared.target_bone` e `Shared.source_bone`.

| Região do equipamento | Centro geométrico | Osso que acompanha |
| --- | --- | --- |
| Ombreira | articulação do braço, acima do deltoide | clavícula (Shoulder); tronco superior se não existir clavícula |
| Placa da coxa | parte superior da coxa | UpperLeg |
| Joelheira | articulação do joelho | LowerLeg |
| Munhequeira | entre cotovelo e pulso | LowerArm |
| Placa da luva | entre o pulso e os nós dos dedos | Hand |
| Dedos da luva | dedos originais da personagem | ossos individuais dos dedos |
| Peitoral metálico | contorno do tórax, sem braços e cabelo | UpperChest |
| Cinto | contorno da cintura | Hips |

Em `armor_anchors.gd` as dimensões são proporcionais ao comprimento do
segmento correspondente, não à dimensão do modelo de armadura.
As ombreiras procedurais e as importadas da elfa compartilham a referência.
O perfil completo foi calibrado na elfa noturna; outras raças precisam
de validar seus volumes antes de ativar o mesmo perfil (chifres, patas,
cascos, proporções diferentes). A seleção das ombreiras importadas e o
osso de fixação foram corrigidos para os demais rigs também.

## Importação Stuffin3D

Alguns GLBs com nomes de peças contêm o traje completo. O importador
seleciona somente a região da peça solicitada, separa lados e articulações,
calcula um único limite geométrico por região para todos os materiais,
preserva UVs e texturas, e converte o resultado para o espaço dos binds
originais do personagem. A folga do metal é ajustada com o contorno local
do corpo. Não usar a pose fechada dos dedos de uma luva rígida para
substituir a mão articulada: conservar a placa da mão e a luva da personagem.

Ao calibrar uma nova raça, verificar primeiro os centros/pais dos ossos.
Se for necessário alterar o rest do esqueleto deformador, compensar os
inverse binds e validar novamente a transferência de animações. Não mudar
o osso do braço apenas para corrigir uma ombreira de um asset específico.

## Verificação

- `godot --headless --path . --script tests/armor_anchor_contract.gd`:
  contrato dos pontos, seleção anatômica e, com a biblioteca instalada,
  os nove encaixes das variantes originais.
- `godot --headless --path . --script tests/elf_imported_armor.gd`:
  hierarquia do rig real da elfa, aplicação de um conjunto completo e binds.
- No jogo: conferir por ângulos diferentes em repouso, corrida, bloqueio,
  ataque, salto e lançamento de magia. Os testes de malha e esqueleto não
  substituem a avaliação visual das animações e dos outros modelos.
