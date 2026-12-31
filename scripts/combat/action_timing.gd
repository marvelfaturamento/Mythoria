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
	return float(CONTACT.get(clip,seconds))/maxf(0.05,seconds)

## Segundos reais entre o inicio do clip e o contato.
static func delay(clip: StringName, speed := 1.0) -> float:
	return float(CONTACT.get(clip,0.0))/maxf(0.05,speed)
