# NPCs e mobs — integração inicial de teste
Instale os 19 GLBs no diretório `assets/npcs/<id>/model.glb`, com seus créditos.
O arquivo de instalação privado contém os modelos fornecidos pelo usuário.
Esta branch não substitui o mapa, modelos jogáveis, controles ou progressão anterior.
Os cinco inimigos recebem modelos articulados quando os recursos estão instalados.
Três habitantes neutros são posicionados provisoriamente perto do início da floresta.
Ainda não há diálogos, comércio, loot manual nem patrulhas dos habitantes. As futuras
construções receberão as posições definitivas. É necessário validar a aparência e as
animações no jogo; as animações do Corvo não contêm movimentos individuais dos dedos.

Testes:
- `godot --headless --path . --script tests/npc_catalog.gd`: 19 modelos, sete clipes.
- `godot --headless --path . --script tests/npc_world.gd`: floresta, cinco mobs e três NPCs; morte animada.
- `godot --headless --path . --script tests/forest_integration.gd`: deslocamento e salto.
