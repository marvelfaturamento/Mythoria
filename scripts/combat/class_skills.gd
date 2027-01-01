extends RefCounted
## Ten abilities per class; the first four keep their original keys. Each row: name, range in m, damage,
## status, duration, targeting/delivery, cast seconds, cooldown, mana,
## color, visual key, icon, tooltip. There is no common four-slot spell table.
const CLASSES := ["Guerreiro","Paladino","Mago","Caçador","Ladino","Sacerdote","Bruxo","Druida"]
const TABLE := [
	[
		["Ruptura",3.3,55,"",0,"melee",0,3,15,"d99b6b","slash","axe","Golpe físico pesado contra um inimigo próximo."],
		["Arremesso de Machado",15,32,"",0,"throw",0,7,18,"c6d4ed","axe_throw","spin","Arremessa um machado físico que atinge o alvo à distância."],
		["Investida Sísmica",13,28,"stun",1.5,"dash",0,10,24,"c8aa7b","shock","charge","Avança ao alvo e interrompe o inimigo pelo impacto."],
		["Fúria de Batalha",0,0,"fury",8,"self",0,20,0,"ed4937","rage","rage","Aumenta o dano físico por 8 s."],
		["Redemoinho de Aço",4.5,36,"",0,"melee_area",0,9,20,"b9c7dc","spin","whirl","Gira a arma e acerta todos os inimigos em volta."],
		["Golpe de Escudo",3.2,16,"stun",2.5,"melee",0,14,14,"e0b46a","bash","bash","Bate com força e atordoa por 2,5 s."],
		["Talho Sangrento",3.3,22,"bleed",6,"melee",0,7,12,"c93a3a","slash","blood","Abre um corte que sangra por 6 s."],
		["Execução",3.3,46,"execute",35,"melee",0,12,24,"ff5a3c","slash","guillotine","Golpe final: dano dobrado em alvos com menos de 35% da vida."],
		["Brado de Guerra",8,8,"slow",5,"area",0,15,10,"f0a04a","shock","horn","O grito fere e desacelera todos ao redor por 5 s."],
		["Segundo Fôlego",0,0,"hot",12,"self",0,24,0,"7fd08a","regen","bandage","Instantânea. Recupera vida aos poucos por 8 s."]
	],[
		["Julgamento Solar",14,39,"",0,"projectile",0,3,15,"ffcc40","gold_bolt","sun","Dispara uma centelha de luz contra o alvo."],
		["Martelo da Aurora",3.25,12,"stun",3,"melee",0,12,18,"ffd578","hammer","hammer","Golpe de contato: atordoa por 3 s. Precisa estar perto."],
		["Solo Consagrado",5,33,"",0,"area",0,8,24,"ffaf26","holy_circle","rune","Consagra o chão e fere inimigos ao redor."],
		["Graça Restauradora",0,0,"heal",60,"self",1.65,10,25,"ffe9a4","heal_gold","cross","Conjura luz restauradora: recupera 60 de vida."],
		["Golpe do Cruzado",3.3,46,"",0,"melee",0,4,12,"ffe08a","slash","holyblade","Golpe de arma carregado de luz."],
		["Luz Imediata",0,0,"heal",38,"self",0,14,22,"fff2b8","heal_gold","spark","Cura instantânea: recupera 38 de vida."],
		["Bênção da Aurora",0,0,"hot",14,"self",0,16,20,"ffc86a","heal_gold","dawn","Cura progressiva: recupera vida a cada 2 s durante 12 s."],
		["Escudo de Luz",0,0,"absorb",60,"self",0,20,24,"ffe7a0","shield","aegis","Barreira que absorve 60 de dano por 10 s."],
		["Ira Radiante",6,18,"stun",2,"area",0,18,24,"ffd04a","holy_nova","wrath","Explosão de luz que atordoa todos ao redor por 2 s."],
		["Lança do Alvorecer",16,32,"slow",3,"projectile",0,8,16,"ffb84a","gold_bolt","spear","Lança de luz: fere de longe e desacelera por 3 s."]
	],[
		["Bola de Fogo",18,53,"",0,"projectile",1.55,3,15,"ff6230","fireball","flame","Conjura uma bola de fogo explosiva."],
		["Lança Glacial",16,28,"slow",4,"projectile",0,7,18,"72d9ff","ice","ice","Lança de gelo desacelera o alvo por 4 s."],
		["Tempestade de Raios",9,40,"",0,"area",2.10,10,24,"b47aff","lightning","bolt","Conjura relâmpagos sobre os inimigos próximos."],
		["Passo Arcano",0,0,"teleport",0,"self",0,14,25,"b9a1ff","arcane","portal","Teleporta-se para a frente."],
		["Estilhaço Arcano",16,24,"",0,"projectile",0,1.5,8,"c58bff","arcane_bolt","shard","Instantânea. Estilhaço rápido de energia arcana."],
		["Congelar",14,8,"stun",3,"control",0,18,18,"a6ecff","ice","frozen","Instantânea. Prende o alvo num bloco de gelo por 3 s."],
		["Nevasca",18,15,"slow",6,"zone",1.8,14,28,"8fd6ff","ice","blizzard","Conjura uma nevasca no local do alvo: dano a cada segundo por 6 s."],
		["Meteoro",18,96,"stun",1,"projectile",2.8,16,32,"ff7a2e","fireball","meteor","Conjuração longa e a magia mais forte do mago. Atordoa por 1 s."],
		["Barreira de Gelo",0,0,"absorb",65,"self",0,20,20,"b8f0ff","shield","icewall","Camada de gelo que absorve 65 de dano por 10 s."],
		["Evocação",0,0,"mana",50,"self",2.4,30,0,"8a9bff","arcane","vortex","Concentra-se e recupera 50 de mana."]
	],[
		["Flecha Perfurante",20,44,"",0,"ranged",0,3,15,"c8dc75","arrow","arrow","Dispara uma flecha contra um inimigo."],
		["Chuva de Flechas",14,29,"",0,"ranged_area",0,8,18,"dba85c","volley","volley","Dispara uma salva de flechas em vários alvos."],
		["Armadilha de Gelo",8,10,"root",5,"area",0,13,24,"6acfff","trap","trap","Prende os inimigos no gelo; ainda podem atacar perto."],
		["Tiro Explosivo",18,49,"",0,"ranged",0,10,25,"ff923b","explosive","explosive","Flecha explosiva que detona no alvo."],
		["Tiro Rápido",20,24,"",0,"ranged",0,1.5,8,"e6e08a","arrow","quickshot","Instantânea. Disparo leve e veloz."],
		["Flecha Atordoante",18,14,"stun",2.5,"ranged",0,16,16,"f2c65a","arrow","stunarrow","A ponta pesada atordoa por 2,5 s."],
		["Flecha Serpente",20,18,"poison",6,"ranged",0,9,14,"8fd650","arrow","snake","Veneno que causa dano por 6 s."],
		["Tiro Mirado",24,92,"",0,"ranged",2.0,12,26,"ffdf9a","arrow","crosshair","Mira com calma e dispara o tiro mais forte."],
		["Salto de Recuo",0,0,"leapback",7,"self",0,12,10,"a8d8c0","arcane","leapback","Salta 7 m para trás e sai do alcance."],
		["Primeiros Socorros",0,0,"hot",13,"self",0,22,16,"9be0a0","regen","herb","Instantânea. Recupera vida a cada 2 s durante 8 s."]
	],[
		["Punhalada",3.1,58,"",0,"melee",0,3,15,"d5d5ed","dagger","dagger","Ataque rápido de adaga em contato."],
		["Golpe na Nuca",3.0,16,"stun",2.5,"melee",0,11,18,"a3d9b6","sap","sap","Golpe físico curto: atordoa por 2,5 s."],
		["Lâmina Venenosa",3.1,30,"poison",4,"melee",0,8,24,"8ec83e","poison","poison","Fere e aplica veneno de dano periódico."],
		["Véu das Sombras",0,0,"stealth",6,"self",0,16,25,"8578b4","stealth","eye","Oculta o ladino por 6 s; atacar quebra a furtividade."],
		["Leque de Lâminas",4.5,30,"",0,"melee_area",0,8,18,"c9d6e8","spin","fan","Lâminas em volta do corpo: acerta todos por perto."],
		["Golpe Fatal",3.1,42,"execute",35,"melee",0,11,24,"e05a6a","dagger","fatal","Dano dobrado em alvos com menos de 35% da vida."],
		["Adaga Arremessada",15,24,"slow",3,"throw",0,6,12,"dfe6f2","axe_throw","knife","Fere de longe e desacelera por 3 s."],
		["Passo Sombrio",13,26,"",0,"dash",0,13,16,"8a6fd0","dagger","shadowstep","Surge ao lado do alvo e golpeia."],
		["Arrancada",0,0,"haste",6,"self",0,18,10,"f2e07a","arcane","boots","Corre 50% mais rápido por 6 s."],
		["Frasco Vital",0,0,"heal",35,"self",0,24,14,"ff7a8a","regen","flask","Instantânea. Recupera 35 de vida."]
	],[
		["Luz Punitiva",15,37,"",0,"projectile",1.15,3,15,"fff0ad","holy_bolt","star","Raio sagrado conjurado contra um alvo."],
		["Cura Superior",0,0,"heal",75,"self",2.0,8,18,"c4ffcf","heal_green","heart","Recupera 75 de vida após conjuração."],
		["Égide Celestial",0,0,"ward",8,"self",0,15,24,"f6d36d","shield","shield","Proteção sagrada reduz dano recebido por 8 s."],
		["Nova Celestial",7,36,"",0,"area",1.65,10,25,"fff5b2","holy_nova","nova","Explosão de luz sagrada ao redor do sacerdote."],
		["Toque de Luz",0,0,"heal",40,"self",0,7,18,"eaffc8","heal_green","touch","Cura instantânea: recupera 40 de vida."],
		["Renovação Angelical",0,0,"hot",15,"self",0,10,16,"a8ffd8","heal_green","renew","Cura progressiva instantânea: recupera vida a cada 2 s durante 12 s."],
		["Prece das Asas",0,0,"healhot",95,"self",2.8,18,34,"fff6d0","holy_nova","wings","A cura mais forte: 95 de vida ao terminar e mais um tanto por 8 s."],
		["Castigo Celeste",14,14,"stun",2.5,"control",0,16,18,"ffe27a","holy_circle","gavel","Instantânea. Coluna de luz que atordoa por 2,5 s."],
		["Chama Sagrada",16,22,"burn",5,"projectile",0,5,12,"ffd28a","gold_bolt","holyfire","Instantânea. Fere e queima por 5 s."],
		["Véu das Asas",0,0,"absorb",75,"self",0,22,24,"f6ecff","shield","veil","Asas de luz absorvem 75 de dano por 10 s."]
	],[
		["Seta do Abismo",17,45,"",0,"projectile",1.35,3,15,"a34bd4","dark_bolt","skull","Conjura um projétil de energia sombria."],
		["Drenar Essência",12,32,"drain",25,"projectile",1.8,8,18,"b24c85","drain","drain","Drena a essência do inimigo e recupera 25 de vida."],
		["Terror do Abismo",14,0,"fear",4,"control",1.65,13,24,"8f58e0","fear","fear","Conjura medo: o alvo foge e não ataca por 4 s. Dano quebra o medo."],
		["Maldição Corrosiva",13,18,"poison",5,"control",0,10,25,"7951a6","curse","curse","Amaldiçoa o alvo, causando dano periódico."],
		["Chama Vil",16,26,"burn",4,"projectile",0,4,10,"8cff5a","fel_bolt","felfire","Instantânea. Fogo vil que queima por 4 s."],
		["Choque do Vazio",13,12,"stun",2.5,"control",0,17,18,"b06cff","curse","void","Instantânea. O vazio atordoa por 2,5 s."],
		["Chuva de Brasas",18,17,"burn",6,"zone",2.0,15,30,"ff6a3a","shock","embers","Brasas caem no local do alvo: dano a cada segundo por 6 s."],
		["Explosão do Caos",18,94,"",0,"projectile",2.7,14,32,"c43cff","dark_bolt","chaos","Conjuração longa e a magia mais forte do bruxo."],
		["Pacto Sombrio",0,0,"pact",45,"self",0,12,0,"d0406a","drain","pact","Troca 18 de vida por 45 de mana. Nunca mata."],
		["Pele de Demônio",0,0,"absorb",65,"self",0,22,20,"9a3a5a","shield","demonskin","Couraça demoníaca que absorve 65 de dano por 10 s."]
	],[
		["Raízes Ancestrais",14,19,"root",4,"control",0,5,15,"71b74b","roots","roots","Raízes prendem o inimigo por 4 s, sem atordoá-lo."],
		["Fúria da Natureza",8,39,"",0,"area",1.7,8,18,"b8d658","nature","leaf","Explosão de energia natural ao redor."],
		["Regeneração",0,0,"hot",16,"self",0,12,24,"59e8a2","regen","sprout","Cura progressiva: recupera vida a cada 2 s durante 12 s."],
		["Espírito da Floresta",0,0,"spirit",10,"self",2.0,20,25,"a8e7a0","spirit","spirit","Invoca poder ancestral que aumenta o dano por 10 s."],
		["Ira Lunar",17,27,"",0,"projectile",0,2.5,9,"bfe6ff","moon_bolt","moon","Instantânea. Centelha de luz da lua."],
		["Toque da Floresta",0,0,"heal",82,"self",2.2,8,22,"8ff08a","heal_green","tree","Cura carregada: recupera 82 de vida ao terminar."],
		["Seiva Rápida",0,0,"heal",38,"self",0,13,18,"c8f28a","heal_green","drop","Cura instantânea: recupera 38 de vida."],
		["Pancada do Carvalho",13,16,"stun",2.5,"control",0,16,16,"b88a54","roots","oak","Instantânea. Um tronco brota e atordoa por 2,5 s."],
		["Enxame",15,14,"poison",7,"control",0,9,14,"d6c84a","nature","swarm","Insetos atacam o alvo por 7 s."],
		["Pele de Casca",0,0,"absorb",62,"self",0,20,18,"a07a4a","shield","bark","Casca viva que absorve 62 de dano por 10 s."]
	]
]
enum {NAME,RANGE,DAMAGE,STATUS,DURATION,DELIVERY,CAST,COOLDOWN,MANA,COLOR,VFX,ICON,DESCRIPTION}
## Segundos de cada cura progressiva. A cura por pulso vem de DURATION.
const HOT_SECONDS := {"Segundo Fôlego":8.0,"Primeiros Socorros":8.0,"Prece das Asas":8.0}
const PULSE := 2.0
static func hot_seconds(skill: Array) -> float: return float(HOT_SECONDS.get(skill[NAME],12.0))
