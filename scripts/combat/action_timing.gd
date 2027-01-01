extends RefCounted
## Momento em que o corpo toca o alvo ou solta o projetil, em segundos do
## proprio clip (medido na biblioteca Corvino: mao/pe mais a frente, ou corda
## solta). Dano, projetil e VFX devem sair daqui, nunca de um numero solto.
const CONTACT := {
	&"Attack_Punch": 0.26,
	&"Attack_Slap": 0.26,
	&"Attack_Kick": 0.44,
	&"shared/Sword slash": 0.42,
	&"RangedAttack": 0.07,
	&"MagicAttack": 0.20,
	&"Cast_Spell": 0.20,
	&"shared/Sword combo A": 0.24,
	&"shared/Sword combo B": 0.25,
	&"shared/One-handed chop": 0.64,
	&"shared/One-handed slice diagonal": 0.42,
	&"shared/One-handed slice horizontal": 0.28,
	&"shared/One-handed stab": 0.45,
	&"shared/One-handed shoot": 0.27,
	&"shared/Two-handed chop": 0.76,
	&"shared/Two-handed spin": 1.16,
	&"shared/Shield bash": 0.16,
	&"shared/Dualwield chop": 0.56,
	&"shared/Dualwield slice": 0.62,
	&"shared/Dualwield stab": 0.74,
	&"shared/Magic raise": 0.46,
	&"shared/Magic summon": 3.06,
	&"shared/Cartoon spell cast": 3.05,
	&"shared/Spell raise": 0.42,
}
## Ponto de entrada: pula a preparacao longa dos movimentos gravados.
const START := {
	&"shared/One-handed chop": 0.30,
	&"shared/One-handed slice diagonal": 0.08,
	&"shared/One-handed stab": 0.12,
	&"shared/One-handed shoot": 0.05,
	&"shared/Two-handed chop": 0.36,
	&"shared/Two-handed spin": 0.66,
	&"shared/Dualwield chop": 0.22,
	&"shared/Dualwield slice": 0.28,
	&"shared/Dualwield stab": 0.38,
	&"shared/Magic raise": 0.18,
	&"shared/Magic summon": 2.62,
	&"shared/Cartoon spell cast": 2.62,
	&"shared/Spell raise": 0.14,
}
## Intervalo entre comando e contato corpo a corpo. Igual para todos os
## golpes: a velocidade do clip se ajusta, sem mudar o equilibrio entre eles.
const STRIKE := 0.28
## O arqueiro mostra a corda puxada antes de soltar.
const DRAW := 0.15
const MAGIC_SPEED := 1.15
## Avanco da Investida, em m/s, e distancia em que o corpo para.
const DASH_SPEED := 34.0
const DASH_GAP := 1.8

## Velocidade do clip para que o contato aconteca em `seconds`.
static func speed_for(clip: StringName, seconds := STRIKE) -> float:
	return (float(CONTACT.get(clip,seconds))-float(START.get(clip,0.0)))/maxf(0.05,seconds)

## Segundos reais entre o inicio do clip e o contato.
static func delay(clip: StringName, speed := 1.0) -> float:
	return (float(CONTACT.get(clip,0.0))-float(START.get(clip,0.0)))/maxf(0.05,speed)
