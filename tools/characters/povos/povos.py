"""Medidas de cada povo. Alturas em metros (sem contar chifres)."""
POVOS={
 'humano':{'geral':{'altura':1.80},'F':{'altura':1.74}},
 'elfo_claro':{'geral':{'altura':1.84},'F':{'altura':1.78}},
 'elfa_noturna':{'geral':{'altura':1.88},'F':{'altura':1.80}},
 'velyriano':{'geral':{'giro':.1,'altura':1.96,'chifre':12,'pe':.045}},
 'vampiro':{'geral':{'altura':1.86},'F':{'altura':1.76}},
 'atlante':{'geral':{'altura':1.88},'F':{'altura':1.80}},
 'anao':{'geral':{'altura':1.40},'F':{'altura':1.34}},
 'orc':{'geral':{'dorso':.1,'altura':2.10},'F':{'altura':1.96}},
 'golem':{'geral':{'dorso':.15,'altura':2.35,'aspereza':.8},'F':{'altura':2.20}},
 'driade':{'geral':{'altura':1.90,'aspereza':.75},'F':{'altura':1.84}},
 'corvo':{'geral':{'altura':1.90,'focinho':.095,'foc0':.70},'F':{'altura':1.82,'chifre':2}},
 'felino':{'geral':{'altura':1.85,'focinho':.032},'F':{'altura':1.78}},
 'lupareo':{'geral':{'altura':1.95,'focinho':.050},'F':{'altura':1.84}},
 'kitsune':{'geral':{'altura':1.78,'focinho':.045},'F':{'altura':1.72}},
 'dragonide':{'geral':{'altura':1.98,'chifre':27,'focinho':.075,'foc0':.66},'F':{'altura':1.88,'chifre':26}},
 'minotauro':{'geral':{'altura':2.20,'focinho':.055,'pe':.045},'F':{'altura':2.05}}}
for p in POVOS.values(): p['geral'].setdefault('giro',1.4)

# caudas: comprimento, grossura ao longo (fracao da altura), curva em graus (0 = para tras, -90 = para baixo), pedaco da arte de costas
for s in 'MF':
    POVOS['kitsune'].setdefault(s,{})['cauda']={'comp':.56,'raio':[.018,.050,.072,.070,.045,.008],'curva':[-25,-60,-55,-20,15,35],'pelo':(578,190,686,285),'ponta':(600,230,660,330),'onde':.68,'tufo':.10}
    POVOS['lupareo'].setdefault(s,{})['cauda']={'comp':.46,'raio':[.016,.032,.044,.042,.030,.006],'curva':[-35,-70,-75,-60,-35,-20],'pelo':(578,190,686,285),'escura':.5,'tufo':.12}
    POVOS['felino'].setdefault(s,{})['cauda']={'comp':.60,'raio':[.016,.015,.014,.014,.016,.010],'curva':[-35,-70,-75,-50,10,55],'pelo':(578,190,686,285),'escura':.35}
    POVOS['dragonide'].setdefault(s,{})['cauda']={'comp':.66,'raio':[.055,.050,.038,.027,.017,.004],'curva':[-38,-52,-50,-30,-8,8],'pelo':(578,190,686,285),'sobe':.03}

# quem tem cabelo de verdade (muda de cor na criacao do personagem)
for k,c in {'humano_M':'curto','vampiro_M':'curto','vampiro_F':'longo','elfo_claro_M':'longo','elfo_claro_F':'longo','elfa_noturna_M':'longo','velyriano_M':'longo','anao_M':'longo','anao_F':'longo','orc_F':'longo','atlante_M':'curto'}.items():
    n,s=k.rsplit('_',1); POVOS[n].setdefault(s,{})['cabelo']=c
POVOS['anao']['M']['barba']=1
for n in('golem','felino','atlante','dragonide','corvo'): POVOS[n]['geral']['lado']=.30
POVOS['felino']['geral']['borda']=.86
for p in POVOS.values(): p.setdefault('F',{}).setdefault('pernas',1.0)

# orelhas compridas apontam para tras (quanto a ponta recua) e maos emprestadas de quem foi desenhado com a palma aberta
for k,v in {'elfa_noturna':.082,'elfo_claro':.045,'atlante':.045}.items(): POVOS[k]['geral']['orelha']=v
POVOS['orc']['F']['orelha']=.045; POVOS['vampiro']['geral']['orelha']=.025
for k in('elfa_noturna','velyriano'): POVOS[k].setdefault('M',{}).update(mao_de='elfo_claro_M',giro=1.4)
POVOS['elfo_claro'].setdefault('M',{})['mao_de']='humano_M'
POVOS['anao']['M']['punho']=.385
for k in('anao','golem'): POVOS[k]['geral']['vira']=(.34,.66)
POVOS['velyriano']['M'].update(pulso=212.,punho=.403)
