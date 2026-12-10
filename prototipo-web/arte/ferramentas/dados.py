import json,sys,numpy as np,base64,io
from PIL import Image
d=json.load(open('work/medidas2.json'))
def lab(h):
    rgb=np.array([int(h[i:i+2],16) for i in (1,3,5)],float)/255
    c=np.where(rgb>0.04045,((rgb+0.055)/1.055)**2.4,rgb/12.92)
    M=np.array([[0.4124,0.3576,0.1805],[0.2126,0.7152,0.0722],[0.0193,0.1192,0.9505]])
    xyz=M@c/np.array([0.95047,1,1.08883]); f=np.where(xyz>0.008856,np.cbrt(xyz),7.787*xyz+16/116)
    return np.array([116*f[1]-16,500*(f[0]-f[1]),200*(f[1]-f[2])]),(M@c)[1]
SPEC={'grama':('Grama',['#8BA231','#718229','#4D621C']),'grama_sombra':('Grama sob árvore',['#4D621C','#3F571A','#223309']),
'terra':('Caminho de terra',['#C6965C','#B6864E','#8F6B42']),'patio':('Cascalho (pátio)',['#C7B28B','#B2A16D','#A7985A']),
'barranco':('Barranco da água',['#A4774F','#8D6338','#6B4A2F']),'solo':('Solo arado',['#956C3B','#815129','#704320']),
'arroio':('Água do arroio',['#5795A9','#458095','#407A94']),'acude':('Água do açude',['#397B92','#36758F','#336F89']),
'galpao':('Parede do galpão',['#B5452E','#893625','#591E19']),'arremate':('Arremate branco',['#F2EADB','#E9DDCB','#C9BBA6']),
'telhado':('Telhado cinza (galpão)',['#7D766E','#5C5852','#36373B']),'madeira':('Madeira (cerca, ponte)',['#BD8B5B','#A77649','#6D4A1D']),
'pedra':('Pedra (muro, margem)',['#BDBBAB','#767563','#4D4534']),'estufa':('Vidro da estufa',['#B8D4CC','#8DA598','#6E786B']),
'copa':('Copa de árvore',['#84A84A','#558323','#334810']),'pinheiro':('Pinheiro',['#668542','#2F5A2E','#1B3D1C']),
'tronco':('Tronco',['#8A6440','#684F1E','#4A3412']),'trigo':('Trigo',['#ECC56C','#D4AB52','#BB923A']),
'abobora':('Abóbora',['#F59A45','#F07F21','#A34F0F']),'milho':('Milho (a spec descreve a espiga)',['#E9D46A','#B8AB49','#54641E']),
'repolho':('Repolho',['#9DC46E','#657F41','#515525']),'girassol':('Girassol',['#F4D44A','#E3C030']),'girassol_miolo':('Girassol (sombra)',['#454412']),
'uva':('Uva',['#8E5BA8','#6B2F7A']),'feno':('Feno',['#F4CF72','#9D7F31','#775619']),'vapor':('Reflexo especular da água',['#E2DFD5']),
'hud':('HUD: fundo da placa',['#4A2F1C']),'hud_texto':('HUD: texto',['#FBEFD5'])}
NOTA={
'grama':'Quase igual à spec, um pouco mais clara e amarelada. Pode manter.',
'grama_sombra':'Próxima da spec; a sombra real é um pouco mais clara no meio-tom.',
'terra':'Bem mais clara e mais alaranjada que a spec: a estrada é o maior campo claro do mapa.',
'patio':'Próximo; a areia ao sol é mais amarela e a sombra cai bem mais escura.',
'barranco':'Próximo; o fundo da margem é mais escuro.',
'solo':'Muito mais escuro e avermelhado: chocolate, não caramelo. É a massa escura das lavouras.',
'arroio':'Igual à spec, levemente mais clara.',
'acude':'Base igual; a parte rasa e a sombra puxam para verde-azulado (#529296).',
'galpao':'Maior diferença: o galpão é vinho-marrom escuro, não vermelho vivo.',
'arremate':'O "branco" é um bege acinzentado médio; nada de creme claro.',
'telhado':'Mais escuro e um pouco mais quente que a spec.',
'tijolo':'Novo: chaminé de tijolo com capa de concreto cinza.',
'madeira':'Próxima; meio-tom e sombra mais escuros.',
'pedra':'Luz mais escura e esverdeada; pedra cinza-oliva, não cinza claro.',
'estufa':'Vidro mais claro e mais quente; vira bege-esverdeado, não verde-água.',
'copa':'Próxima da spec.',
'pinheiro':'Próximo, um pouco mais escuro.',
'tronco':'Mais escuro e mais marrom-avermelhado.',
'trigo':'Bem mais apagado: ocre-oliva, não dourado.',
'abobora':'Próxima; meio-tom um pouco mais escuro.',
'milho':'O conceito mostra pés verdes, sem espiga amarela à vista.',
'repolho':'Mais amarelado e mais escuro que o verde-azulado da spec.',
'girassol':'Ouro mais alaranjado e mais escuro; miolo marrom quase preto.',
'girassol_miolo':'Miolo marrom-chocolate em vez de verde-oliva escuro.',
'parreira':'Novo: folha das parreiras.',
'uva':'Malva acinzentado e bem menos saturado que o roxo da spec.',
'feno':'Luz e sombra próximas; meio-tom mais claro e saturado.',
'carroca':'Novo: vermelho vivo dos acentos (carroça).',
'boia':'Novo: vermelho-coral da boia.',
'espantalho':'Novo: azul acinzentado da roupa do espantalho, o único azul fora da água.',
'vapor':'Único quase-branco da imagem; mais frio que o reflexo da spec.',
'hud':'Placa mais clara e mais alaranjada que a spec.',
'hud_texto':'Texto pêssego, mais quente que a spec.'}
els=[]
for i,e in enumerate(d['elementos'],1):
    img=Image.open(f"work/amostras/{e['key']}.png").convert('RGB'); b=io.BytesIO(); img.save(b,'WEBP',quality=82)
    e['img']='data:image/webp;base64,'+base64.b64encode(b.getvalue()).decode(); e['n']=i
    for t in e['tons']: t.pop('h',None); t.pop('s',None); t.pop('v',None)
    if e['key'] in SPEC:
        nm,sp=SPEC[e['key']]; me=[t['hex'] for t in e['tons']]
        if len(sp)==len(me): pairs=list(zip(me,sp))
        elif len(sp)==1: pairs=[(me[len(me)//2] if e['key']!='girassol_miolo' else me[-1],sp[0])]
        else: pairs=[(me[0],sp[0]),(me[-1],sp[-1])] if len(sp)==2 and len(me)==2 else list(zip(me[:len(sp)],sp))
        if e['key']=='girassol': pairs=[(me[0],sp[0]),(me[1],sp[1])]
        dE=[];dL=[];dC=[]
        for a,b2 in pairs:
            la,_=lab(a); lb,_=lab(b2); dE.append(float(np.linalg.norm(la-lb))); dL.append(float(la[0]-lb[0])); dC.append(float(np.hypot(*la[1:])-np.hypot(*lb[1:])))
        e['spec']=dict(nome=nm,tons=sp,dE=round(float(np.mean(dE)),1),dL=round(float(np.mean(dL)),1),dC=round(float(np.mean(dC)),1))
    e['nota']=NOTA.get(e['key'],'')
    els.append(e)
# shadow pairs
def pair(a,b,nome):
    la,Ya=lab(a); lb,Yb=lab(b)
    ha=np.degrees(np.arctan2(la[2],la[1]))%360; hb=np.degrees(np.arctan2(lb[2],lb[1]))%360
    return dict(nome=nome,sol=a,sombra=b,ratio=round(float(Yb/Ya)*100),dL=round(float(lb[0]-la[0])),dh=round(float(hb-ha)),dC=round(float(np.hypot(*lb[1:])-np.hypot(*la[1:]))))
P=[pair('#7F9831','#446129','Grama'),pair('#D9C885','#938752','Areia do pátio'),pair('#418297','#3D6F73','Água do açude'),pair('#D9AA67','#AE8A4A','Estrada de terra')]
print(P)
out=dict(elementos=els,global_=d['global_'],hist=d['hist'],Lq=d['Lq'],Cq=d['Cq'],temp=d['temp'],sombras=P)
json.dump(out,open('work/page_data.json','w'),ensure_ascii=False)
# token file
tok={e['key']:dict(nome=e['nome'],grupo=e['grupo'],tons=[t['hex'] for t in e['tons']],L=[t['L'] for t in e['tons']],C=[t['C'] for t in e['tons']],spec_dE=e.get('spec',{}).get('dE')) for e in els}
json.dump(dict(fonte='conceito-original.webp (1280x797), medido em 2026-12-09',metodo='regiões filtradas por matiz/saturação, k-means em CIELAB, mediana de cada grupo, tons ordenados de claro para escuro',elementos=tok,sombras=P,valores=dict(L_percentis_1_5_25_50_75_95_99=d['Lq'],C_percentis_5_25_50_75_95=d['Cq']),temperatura_pct=d['temp']),open('/mnt/project-files/pampa-days/arte/paleta-conceito.json','w'),ensure_ascii=False,indent=1)
for e in els:
    if 'spec' in e: print(e['key'],e['spec']['dE'],e['spec']['dL'],e['spec']['dC'])
