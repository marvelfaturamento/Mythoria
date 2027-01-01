extends RefCounted
## Movimento proprio de cada habilidade: o gesto da soltura e, nas magias que
## carregam, o jeito de juntar forca. Chave = desenho da habilidade na barra.
const RELEASE:={
	# Guerreiro
	"axe":"Sword slash","spin":"One-handed chop","whirl":"Two-handed spin","bash":"Shield bash","blood":"Sword combo A","guillotine":"Two-handed chop","horn":"Magic summon","rage":"Magic summon","bandage":"Spell raise","escudo/rage":"Cartoon spell cast","anel/axe":"Magic raise",
	# Paladino
	"sun":"One-handed shoot","hammer":"Two-handed chop","rune":"Magic summon","cross":"Magic raise","holyblade":"Sword combo B","spark":"Spell raise","dawn":"Magic raise","aegis":"Magic summon","wrath":"Cartoon spell cast","spear":"One-handed chop","chuva/sun":"Cartoon spell cast","anel/hammer":"Magic raise","anel/heart":"Magic summon",
	# Mago
	"ice":"One-handed shoot","bolt":"Magic summon","portal":"Spell raise","frozen":"Magic raise","blizzard":"Magic summon","meteor":"Magic summon","icewall":"Magic raise","vortex":"Magic raise","escudo/flame":"Cartoon spell cast","escudo/shard":"Magic summon","chuva/flame":"Magic summon","chuva/star":"Magic summon","nova":"Cartoon spell cast","anel/vortex":"Magic summon",
	# Cacador e ladino
	"herb":"Spell raise","leapback":"Spell raise","escudo/leaf":"Magic summon","anel/arrow":"Magic raise",
	"dagger":"Dualwield stab","sap":"One-handed slice horizontal","poison":"One-handed stab","eye":"Spell raise","fan":"Dualwield slice","fatal":"Dualwield chop","knife":"One-handed slice diagonal","shadowstep":"Dualwield stab","boots":"Spell raise","flask":"Spell raise","escudo/eye":"Magic raise","anel/dagger":"Magic summon",
	# Sacerdote
	"heart":"Magic raise","shield":"Magic raise","touch":"Spell raise","renew":"Magic raise","wings":"Magic summon","gavel":"One-handed chop","holyfire":"One-handed shoot","veil":"Magic summon","anel/cross":"Magic summon","anel/star":"Magic raise","anel/wings":"Cartoon spell cast",
	# Bruxo
	"drain":"One-handed shoot","fear":"Cartoon spell cast","curse":"Magic raise","void":"One-handed shoot","embers":"Magic summon","chaos":"Cartoon spell cast","pact":"Spell raise","demonskin":"Magic summon","chuva/skull":"Magic summon","anel/skull":"Magic raise",
	# Druida
	"roots":"Magic summon","leaf":"Magic summon","sprout":"Magic raise","spirit":"Magic summon","moon":"One-handed shoot","tree":"Magic raise","drop":"Spell raise","oak":"Two-handed chop","swarm":"Magic raise","bark":"Cartoon spell cast","chuva/leaf":"Magic summon","anel/sprout":"Magic raise"
}
## Como o corpo carrega: orbe entre as maos, puxar do ceu, prece, mira ou forca bruta.
const CHARGE:={
	"bolt":"ceu","blizzard":"ceu","meteor":"ceu","embers":"ceu","leaf":"ceu","chuva/flame":"ceu","chuva/star":"ceu","chuva/skull":"ceu","chuva/leaf":"ceu",
	"cross":"prece","heart":"prece","wings":"prece","tree":"prece","vortex":"prece",
	"nova":"forca","fear":"forca","chaos":"forca","spirit":"forca","crosshair":"mira"
}
## Trecho do movimento usado enquanto carrega: [clip, inicio, fim] em segundos.
const HOLD:={"orbe":["Magic spellcasting long",0.10,2.35],"ceu":["Magic summon",1.15,2.60],"prece":["Magic raise",0.40,1.95],"forca":["Magic summon",1.70,2.60]}
const SWORD_CHAIN:=[&"shared/Sword slash",&"shared/Sword combo A",&"shared/Sword combo B",&"shared/One-handed slice diagonal"]

static func release(icon:String,fallback:StringName)->StringName:return StringName("shared/"+RELEASE[icon]) if RELEASE.has(icon) else fallback
static func charge(icon:String)->String:return CHARGE.get(icon,"orbe")
