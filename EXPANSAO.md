# Expansão do Vale de Âmbar

A floresta original continua instalada localmente. Não substitua seus arquivos nem os personagens jogáveis.
1. Atualize o código no GitHub Desktop (main > Fetch origin > Pull origin).
2. Extraia Mythoria_Recursos_Expansao.zip na pasta que contém project.godot.
3. Confira assets/expansion/ e assets/npcs/; execute Jogar.

Estradas acompanhando o relevo, com textura local e bordas graduais; sem novas colisões no chão.
Cidade, comércio, forja, mineração, missões, inimigos de região e NPCs com biblioteca de animações compartilhada.
Casas acessíveis antigas mantidas; novos edifícios externos com colisão, ainda sem interior. Armas em exposição na forja.
Os pacotes completos de natureza, objetos e armas ficam disponíveis para construir outras regiões. Modelos de monstros/races e NPCs recebem animações em execução.
Modelos externos permanecem locais; não envie os arquivos brutos ao GitHub. Os termos originais acompanham os recursos.
Modular Village Collection não integrado: o ZIP não informa licença, necessário confirmar a origem.
Os testes headless verificam a geometria, o carregamento dos modelos, as animações e o mundo; a aparência final deve ser verificada no jogo.

## Mundo contínuo — Estrada do Leste

A floresta original (256 × 256 m) passa a ser o primeiro de três setores
contíguos, com área de 768 × 256 m. As duas regiões adicionais são geradas
em memória, sem alterar os arquivos locais do mapa. Siga a placa Estrada
do Leste perto do ponto inicial, atravesse a ponte já existente e continue
pela estrada até Vila de Cedro. A estrada prossegue pelo Passo das Montanhas
até Fortaleza de Ferro. Não há teleporte ou tela de carregamento entre eles.

As duas cidades possuem quarteirões, ruas, praça, NPCs, mercador e ferraria.
A fortaleza tem torres, muralhas e portões abertos. As novas construções
usam os três modelos de edifícios já instalados. As montanhas têm 12
inimigos adicionais afastados da estrada. Os arquivos de recuperação já
extraídos são suficientes; apenas Pull Origin da branch main.

Testes headless: mapa com 3 regiões, travessia de 76 pontos desde o santuário
até o final da estrada sem bloqueios, comerciantes/ferreiros nas cidades,
NPCs e movimentação preservados. Aparência e desempenho precisam de teste
visual no Windows.
