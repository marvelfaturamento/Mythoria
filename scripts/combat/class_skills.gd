extends RefCounted
## Four starting abilities per class. Each row: name, range in m, damage,
## status, duration, targeting/delivery, cast seconds, cooldown, mana,
## color, visual key, icon, tooltip. There is no common four-slot spell table.
const CLASSES := ["Guerreiro","Paladino","Mago","Caçador","Ladino","Sacerdote","Bruxo","Druida"]
const TABLE := [
	[
		["Ruptura",3.3,55,"",0,"melee",0,3,15,"d99b6b","slash","axe","Golpe físico pesado contra um inimigo próximo."],
		["Arremesso de Machado",15,32,"",0,"throw",0,7,18,"c6d4ed","axe_throw","spin","Arremessa um machado físico que atinge o alvo à distância."],
		["Investida Sísmica",13,28,"stun",1.5,"dash",0,10,24,"c8aa7b","shock","charge","Avança ao alvo e interrompe o inimigo pelo impacto."],
		["Fúria de Batalha",0,0,"fury",8,"self",0,20,0,"ed4937","rage","rage","Aumenta o dano físico por 8 s."]
	],[
		["Julgamento Solar",14,39,"",0,"projectile",0,3,15,"ffcc40","gold_bolt","sun","Dispara uma centelha de luz contra o alvo."],
		["Martelo da Aurora",3.25,12,"stun",3,"melee",0,12,18,"ffd578","hammer","hammer","Golpe de contato: atordoa por 3 s. Precisa estar perto."],
		["Solo Consagrado",5,33,"",0,"area",1.35,8,24,"ffaf26","holy_circle","rune","Consagra o chão e fere inimigos ao redor."],
		["Graça Restauradora",0,0,"heal",60,"self",1.65,10,25,"ffe9a4","heal_gold","cross","Conjura luz restauradora: recupera 60 de vida."]
	],[
		["Bola de Fogo",18,53,"",0,"projectile",1.55,3,15,"ff6230","fireball","flame","Conjura uma bola de fogo explosiva."],
		["Lança Glacial",16,28,"slow",4,"projectile",0,7,18,"72d9ff","ice","ice","Lança de gelo desacelera o alvo por 4 s."],
		["Tempestade de Raios",9,40,"",0,"area",2.10,10,24,"b47aff","lightning","bolt","Conjura relâmpagos sobre os inimigos próximos."],
		["Passo Arcano",0,0,"teleport",0,"self",0,14,25,"b9a1ff","arcane","portal","Teleporta-se para a frente."]
	],[
		["Flecha Perfurante",20,44,"",0,"ranged",0,3,15,"c8dc75","arrow","arrow","Dispara uma flecha contra um inimigo."],
		["Chuva de Flechas",14,29,"",0,"ranged_area",0,8,18,"dba85c","volley","volley","Dispara uma salva de flechas em vários alvos."],
		["Armadilha de Gelo",8,10,"root",5,"area",0,13,24,"6acfff","trap","trap","Prende os inimigos no gelo; ainda podem atacar perto."],
		["Tiro Explosivo",18,49,"",0,"ranged",0,10,25,"ff923b","explosive","explosive","Flecha explosiva que detona no alvo."]
	],[
		["Punhalada",3.1,58,"",0,"melee",0,3,15,"d5d5ed","dagger","dagger","Ataque rápido de adaga em contato."],
		["Golpe na Nuca",3.0,16,"stun",2.5,"melee",0,11,18,"a3d9b6","sap","sap","Golpe físico curto: atordoa por 2,5 s."],
		["Lâmina Venenosa",3.1,30,"poison",4,"melee",0,8,24,"8ec83e","poison","poison","Fere e aplica veneno de dano periódico."],
		["Véu das Sombras",0,0,"stealth",6,"self",0,16,25,"8578b4","stealth","eye","Oculta o ladino por 6 s; atacar quebra a furtividade."]
	],[
		["Luz Punitiva",15,37,"",0,"projectile",1.15,3,15,"fff0ad","holy_bolt","star","Raio sagrado conjurado contra um alvo."],
		["Cura Superior",0,0,"heal",75,"self",2.0,8,18,"c4ffcf","heal_green","heart","Recupera 75 de vida após conjuração."],
		["Égide Celestial",0,0,"ward",8,"self",0,15,24,"f6d36d","shield","shield","Proteção sagrada reduz dano recebido por 8 s."],
		["Nova Celestial",7,36,"",0,"area",1.65,10,25,"fff5b2","holy_nova","nova","Explosão de luz sagrada ao redor do sacerdote."]
	],[
		["Seta do Abismo",17,45,"",0,"projectile",1.35,3,15,"a34bd4","dark_bolt","skull","Conjura um projétil de energia sombria."],
		["Drenar Essência",12,32,"drain",25,"projectile",1.8,8,18,"b24c85","drain","drain","Drena a essência do inimigo e recupera 25 de vida."],
		["Terror do Abismo",14,0,"fear",4,"control",1.65,13,24,"8f58e0","fear","fear","Conjura medo: o alvo foge e não ataca por 4 s. Dano quebra o medo."],
		["Maldição Corrosiva",13,18,"poison",5,"control",0,10,25,"7951a6","curse","curse","Amaldiçoa o alvo, causando dano periódico."]
	],[
		["Raízes Ancestrais",14,19,"root",4,"control",0,5,15,"71b74b","roots","roots","Raízes prendem o inimigo por 4 s, sem atordoá-lo."],
		["Fúria da Natureza",8,39,"",0,"area",1.7,8,18,"b8d658","nature","leaf","Explosão de energia natural ao redor."],
		["Regeneração",0,0,"regen",8,"self",0,12,24,"59e8a2","regen","sprout","Restaura vida gradualmente durante 8 s."],
		["Espírito da Floresta",0,0,"spirit",10,"self",2.0,20,25,"a8e7a0","spirit","spirit","Invoca poder ancestral que aumenta o dano por 10 s."]
	]
]
enum {NAME,RANGE,DAMAGE,STATUS,DURATION,DELIVERY,CAST,COOLDOWN,MANA,COLOR,VFX,ICON,DESCRIPTION}
