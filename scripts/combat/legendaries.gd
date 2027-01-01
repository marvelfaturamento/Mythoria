extends RefCounted
## Lendarios unicos. Cada chefe principal guarda uma peca para cada classe.
## Indices de classe iguais aos de Skills.CLASSES.
const Catalog=preload("res://scripts/characters/item_catalog.gd")
const Gear=preload("res://scripts/characters/gear_art.gd")
const COLOSSUS:="iron-colossus"
const THORNS:="thorn-knight"
const NAMES:={THORNS:"Cavaleiro dos Espinhos",COLOSSUS:"Colosso de Ferro"}
## Ate terem colecao propria, os chefes da saga guardam as pecas destes.
const SHARED:={"tharok":THORNS,"kaelvar":COLOSSUS,"seraphyne":THORNS,"malreth":THORNS,"aurelius":COLOSSUS,"vharzun":COLOSSUS,"inominavel":COLOSSUS}
## Chance de um novo lendario depois que o personagem ja ganhou o primeiro
## daquele chefe. O primeiro sempre cai.
const REPEAT_CHANCE:=0.25
## nome, encaixe, chave de empunhadura, peca, extras
const DROPS:={
	THORNS:[
		[["Muralha das Brasas","Ombreiras","","lend_ombro_guerreiro",{}]],
		[["Espaldares da Alvorada","Ombreiras","","lend_ombro_paladino",{}]],
		[["Órbitas do Véu Azul","Ombreiras","","lend_ombro_mago",{}]],
		[["Olhar da Fera Antiga","Ombreiras","","lend_ombro_cacador",{}]],
		[["Lâminas do Silêncio","Ombreiras","","lend_ombro_ladino",{}]],
		[["Asas da Primeira Luz","Ombreiras","","lend_ombro_sacerdote",{}]],
		[["Vigília do Crânio Oco","Ombreiras","","lend_ombro_bruxo",{}]],
		[["Galhada da Mata Funda","Ombreiras","","lend_ombro_druida",{}]]
	],
	COLOSSUS:[
		[["Quebra-Bigornas","Arma principal","sword_A","lend_guerreiro",{"two_handed":true}],
		 ["Baluarte da Forja Viva","Arma secundária","shield_tower","lend_escudo_tanque",{"block":9.0}]],
		[["Sol Partido","Arma principal","hammer_A","lend_paladino",{"two_handed":true}],
		 ["Baluarte da Forja Viva","Arma secundária","shield_tower","lend_escudo_tanque",{"block":9.0}],
		 ["Roseta do Amparo","Arma secundária","shield_bastion","lend_escudo_curandeiro",{"block":3.0,"healing":0.25}]],
		[["Coroa da Tormenta","Arma principal","staff_A","lend_mago",{"two_handed":true}],
		 ["Agulha Orbital","Arma principal","wand_A","lend_varinha_mago",{}],
		 ["Meia-Lua Rúnica","Arma secundária","dagger_A","lend_faca_mago",{}]],
		[["Vendaval de Penas","Arma à distância","bow_A_withString","lend_cacador",{}]],
		[["Crescente da Bruma","Arma principal","sword_A","lend_ladino",{}],
		 ["Minguante da Bruma","Arma secundária","sword_A","lend_ladino",{}]],
		[["Halo do Amparo","Arma principal","staff_B","lend_sacerdote",{"two_handed":true,"healing":0.25}],
		 ["Flor da Aurora","Arma principal","wand_A","lend_varinha_sacerdote",{"healing":0.10}],
		 ["Pena de Luz","Arma secundária","dagger_A","lend_faca_sacerdote",{}]],
		[["Riso do Vazio","Arma principal","wand_A","lend_bruxo",{}],
		 ["Garra do Pacto","Arma secundária","dagger_A","lend_faca_bruxo",{}]],
		[["Raiz da Lua Velha","Arma principal","staff_A","lend_druida",{"two_handed":true,"healing":0.15}]]
	]
}

static func make(boss:String,cls:int,index:int,level:int=1)->Dictionary:
	var row:Array=DROPS[boss][cls][index]
	var item:={"name":row[0],"kind":"equip","slot":row[1],"class":cls,"rarity":5,"power":15+int(level/3),"price":60,
		"model_source":Gear.SOURCE,"model_asset":row[3],"legendary":str(row[3])+"|"+str(row[1]),"source_boss":NAMES[boss]}
	if row[2]!="":item["weapon_key"]=row[2]
	if row[1]=="Arma principal":item["parry"]=4.0
	item.merge(row[4],true)
	return Catalog.enrich(item)

## Sorteia entre as pecas da classe que o personagem ainda nao tem.
## Vazio quando ja tem todas ou quando a repeticao nao saiu.
static func roll(boss:String,cls:int,owned:Array,level:int,chance:float)->Dictionary:
	boss=SHARED.get(boss,boss)
	if not DROPS.has(boss):return {}
	var missing:Array=[];var have:=0
	for i in DROPS[boss][cls].size():
		var row:Array=DROPS[boss][cls][i]
		if str(row[3])+"|"+str(row[1]) in owned:have+=1
		else:missing.append(i)
	if missing.is_empty() or (have>0 and chance>=REPEAT_CHANCE):return {}
	return make(boss,cls,missing.pick_random(),level)

static func all_items()->Array:
	var out:Array=[]
	for boss in DROPS:
		for cls in 8:
			for i in DROPS[boss][cls].size():out.append(make(boss,cls,i))
	return out
