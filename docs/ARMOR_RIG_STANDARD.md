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
| Ombreira | articulação do braço, deslocada para fora e acima do deltoide | clavícula (Shoulder); tronco superior se não existir clavícula |
| Placa da coxa | parte superior da coxa | UpperLeg |
| Joelheira | articulação do joelho | LowerLeg |
| Munhequeira | entre cotovelo e pulso | LowerArm |
| Placa da luva | entre o pulso e os nós dos dedos | Hand |
| Dedos da luva | dedos originais da personagem | ossos individuais dos dedos |
| Peitoral metálico | contorno do tórax, sem braços e cabelo | UpperChest |
| Cinto | contorno da cintura | Hips |

Em `armor_anchors.gd` as dimensões são proporcionais ao comprimento do
segmento correspondente, não à dimensão do modelo de armadura.
As ombreiras procedurais e as importadas Stuffin3D compartilham a referência
para todos os rigs com os pontos anatômicos necessários. O centro desloca-se
para fora do braço e o volume é calibrado pelo comprimento do braço e pelo
contorno local do deltoide, sem usar a máscara de roupa ou o pescoço.
O perfil completo de outros slots foi calibrado na elfa noturna; outras
raças precisam validar seus volumes antes de ativá-lo.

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

## Preservação da malha

Em rigs nativos não humanos, não aplicar automaticamente modificadores
corporais humanos. Vértices coincidentes de costuras UV devem compartilhar
os mesmos pesos; o rosto segue o osso da cabeça, não a deformação do tronco.

## Verificação

- `godot --headless --path . --script tests/armor_anchor_contract.gd`:
  contrato dos pontos, seleção anatômica e, com a biblioteca instalada,
  os nove encaixes das variantes originais.
- `godot --headless --path . --script tests/elf_imported_armor.gd`:
  hierarquia do rig real da elfa, aplicação de um conjunto completo e binds.
- `godot --headless --path . --script tests/velyriano_face_and_armor.gd`:
  pele não metálica, costuras, pesos do rosto e encaixe bilateral das
  ombreiras no rig real da Velyriana, com poses de animação finitas.
- No jogo: conferir por ângulos diferentes em repouso, corrida, bloqueio,
  ataque, salto e lançamento de magia. Os testes de malha e esqueleto não
  substituem a avaliação visual das animações e dos outros modelos.

## Independência dos membros (Minotauro feminino)

Os pesos da mão nunca devem influenciar a perna ou o quadril. A malha
nativa foi segmentada pela conectividade abaixo das axilas (dois braços
e o corpo), e os pesos das cópias de costuras UV foram unificados.
`limb_clearance.gd` calcula volumes elipsoidais usando seções da malha
real, acompanha as coxas e o quadril animados e corrige somente a
rotação proximal do braço quando as sondas de punho/palma/dedos entram
nesses volumes. É uma aproximação de colisão interna, não colisão por
triângulo nem física universal de equipamento.
`tests/minotauro_hand_clearance.gd` verifica separação de pesos, costuras
e 144 poses amostradas de nove animações, sem alterar a rotação das pernas.

## Transições da pelve, costas e movimento feminino (V28)

A pele do quadril usa uma transição contínua entre pelve e coxas, com
mistura medial gradual e suavização pela superfície. Nas costas, a
região central é independente dos braços; a influência da clavícula
e do deltoide aumenta apenas perto da articulação. A geometria e o
esqueleto nativos não são substituídos.

Nos modelos femininos com movimentos compartilhados (exceto a elfa,
que já tem calibração própria), o balanço lateral dos braços ao andar,
correr, recuar e virar é reduzido no referencial do tórax animado,
preservando os comprimentos dos segmentos, balanço longitudinal e
animações de combate. A anticolisão da Minotauro continua aplicada.

`tests/minotauro_pelvis_back.gd` verifica pesos das costas, normalização
dos pesos e poses de caminhada/corrida. Os testes avaliam explicitamente
as chaves de animação, sem depender de avanço de quadros do editor.

## Casco e braço da Velyriana (V29)

A locomoção compartilhada de um rig humano não deve definir a largura
dos passos de uma raça com cascos. O solver de duas articulações calcula
o limite de cada casco com a malha em espaço de bind dos ossos do pé e
dedos, mantém faixas laterais separadas e compensa as rotações da coxa
e do joelho preservando o comprimento dos segmentos. As rotações do
pé e dos dedos são preservadas. A redução de abertura do braço feminino
tem intensidade específica na Velyriana e a proteção mão/quadril
utiliza seus próprios volumes anatômicos.

O peso do deltoide aumenta gradualmente em direção ao braço; o cotovelo
tem transição alongada ao longo do eixo ósseo. A região central do tórax
e costas não segue o braço. O rosto e as costuras UV continuam protegidos.
`tests/velyriano_locomotion.gd` verifica 128 poses de quatro ciclos,
medindo a separação de todos os vértices baixos dos cascos e a
anticolisão de mão/quadril. Armaduras maiores e transições entre clips
ainda dependem de verificação visual no jogo.

## Rig anatômico Minotauro feminino (V30)

Centros originais do rig foram conferidos com as seções da malha nativa
por lado. Foram reposicionados 18 centros articulares (clavícula,
ombro, cotovelo, pulso, quadril, joelho, casco, dedos, pescoço e cabeça).
As matrizes inversas de bind e as traduções dos clipes nativos foram
compensadas, mantendo a forma neutra e a hierarquia de 55 ossos.
Não executar a correção genérica de ombro sobre este rig calibrado.

Os pesos de flexão agora se distribuem gradualmente ao longo dos eixos
de cotovelo e joelho, e a clavícula sustenta apenas a região do ombro.
Chifres e focinho seguem rigidamente a cabeça, com transição no pescoço.
O solver de faixas dos cascos também atende a Minotauro, usando suas
próprias dimensões, além da anticolisão de mão/quadril.

`tests/minotauro_anatomical_rig.gd` verifica centros, bind neutro, peso
da cabeça e clavícula, 128 poses de locomoção e separação dos cascos.
Renderizações isoladas de corrida e abertura dos braços conferem a
deformação; combinações de armaduras e transições no jogo ainda exigem
validação visual.

## Pelve e linha de separação do braço (V31)

A referência do quadril da Minotauro foi elevada de 0,98 m para
1,055 m, e os dois centros coxofemorais para 1,045 m. Os centros dos
joelhos permanecem nas posições calibradas da V30. A região medial
da pelve recebe peso prioritário do quadril, com transição suave para
cada coxa abaixo da junção. A clavícula e ombro foram elevados em
relação à V30; o rig de 55 ossos mantém a forma neutra compensada.

Na Velyriana, a afinidade do braço usa distância ao longo da superfície,
a partir dos componentes separados abaixo da axila. Vértices próximos
no espaço não são necessariamente parte do mesmo membro. Os centros
do ombro, cotovelo e punho seguem a linha anatômica, com bind compensado.
Os cascos preservam a flexão longitudinal moderada e limitam abertura
lateral e torção, antes do cálculo das faixas de apoio; a rotação
relativa dos dedos também foi limitada.

Os testes de anatomia da Minotauro incluem a região medial da pelve;
os testes da Velyriana verificam os limites de rotação dos cascos e
dos dedos, bem como a separação das faixas. Poses de braços elevados
foram renderizadas isoladamente. Armaduras equipadas e transições
completas de gameplay ainda requerem teste visual.

## Correção de axila em pose (Velyriana)

Quando a malha original liga braço e tronco abaixo da cavidade anatômica,
reposicionar a ombreira ou alterar apenas a rotação não resolve o vinco.
Na Velyriana, dois alvos de morph (`Axila_E`, `Axila_D`) restauram a
transição do deltoide para a axila, com correção de posição e normal.
O modificador `axilla_corrective.gd` mede a abertura de cada braço relativa
ao tórax; o corretivo é zero com o braço abaixado e cresce suavemente.
Não recortar a superfície da axila nem modificar a animação ou o bind para
esse fim. Os vértices de costuras coincidentes conservam o mesmo deslocamento.
As armaduras continuam usando os centros articulares existentes.
Para outras anatomias, calibrar os alvos na malha própria antes de ativar.

Teste: `godot --headless --path . --script tests/velyriano_axilla.gd`.
