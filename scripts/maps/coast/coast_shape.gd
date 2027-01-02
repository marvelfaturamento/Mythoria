extends RefCounted
## Relevo do litoral leste (x de 768 a 1023): descida ate a planicie do porto,
## praia, cais reto, costao ao norte e ilhas. O mar usa a mesma cota do rio.
const SEA:=8.85
const LEVEL:=11.2
const QUAY:=846.0
## Ate onde se nada: depois disso a corrente devolve para a costa.
const LIMIT:=1004.0
const HARBOR:=Vector2(74,186)
const CLIFF:=Vector2(812,32)
## centro, raio e topo
const LIGHTHOUSE:=Vector2(914,94)
const ISLES:=[[LIGHTHOUSE,14.0,12.4],[Vector2(964,152),22.0,24.0],[Vector2(986,204),17.0,16.0],[Vector2(936,222),12.0,13.0],[Vector2(988,58),19.0,20.0],[Vector2(946,26),9.0,12.5]]
const ROAD:=[Vector2(720,144),Vector2(752,144),Vector2(772,141),Vector2(792,136),Vector2(812,132),Vector2(838,132)]

static func shore(z:float)->float:return 843.0+8.0*sin(z*0.05+1.0)+3.5*sin(z*0.13)

static func height(x:float,z:float,inland:float)->float:
	var ripple:=sin(x*0.19+z*0.11)*0.5+sin(x*0.07-z*0.23)*0.5
	# Praia: a planicie desce ate a agua e o fundo afunda devagar.
	var d:=x-shore(z)
	var sand:=LEVEL+0.25*ripple
	if d>-20.0:sand=lerpf(sand,SEA+0.05,smoothstep(-20.0,0.0,d))
	if d>0.0:sand=SEA+0.05-0.17*minf(d,20.0)-0.105*maxf(0.0,d-20.0)+0.25*ripple*smoothstep(4.0,18.0,d)
	var h:=lerpf(inland,maxf(sand,-9.0),smoothstep(766.0,806.0,x))
	# Porto: chao plano e queda reta junto ao cais.
	var town:=smoothstep(HARBOR.x-9.0,HARBOR.x,z)*(1.0-smoothstep(HARBOR.y,HARBOR.y+9.0,z))
	if town>0.0:
		var flat_h:=lerpf(inland,LEVEL,smoothstep(766.0,798.0,x))
		if x>QUAY:flat_h=lerpf(LEVEL-0.3,4.3-0.075*maxf(0.0,x-QUAY-4.0),smoothstep(0.0,1.6,x-QUAY))
		h=lerpf(h,maxf(flat_h,-9.0),town)
	# Costao ao norte: plato verde com parede de pedra para o mar.
	var c:=Vector2((x-CLIFF.x)/1.15,z-CLIFF.y).length()+1.8*ripple
	h=lerpf(h,21.5+0.6*ripple,1.0-smoothstep(25.0,31.5,c))
	for isle in ISLES:
		var q:float=Vector2(x,z).distance_to(isle[0])+1.5*sin(atan2(z-isle[0].y,x-isle[0].x)*3.0+x*0.01)
		if q<isle[1]*1.7:
			h=lerpf(h,SEA-1.2,(1.0-smoothstep(isle[1],isle[1]*1.7,q))*(1.0 if h<SEA else 0.0))
			h=lerpf(h,isle[2]+0.9*ripple*smoothstep(0.0,isle[1],q),1.0-smoothstep(isle[1]*0.66,isle[1]*1.02,q))
	return h

## 0 pedra, 1 grama, 2 areia batida
static func ground(x:float,z:float,h:float,slope:float)->int:
	if slope>0.75:return 0
	if h<SEA+1.5:return 2
	if x>QUAY-37.0+2.5*sin(z*0.31)+1.5*sin(z*0.83+x*0.4) and x<QUAY+2.0 and z>HARBOR.x+1.5*sin(x*0.5) and z<HARBOR.y:return 2
	return 1
