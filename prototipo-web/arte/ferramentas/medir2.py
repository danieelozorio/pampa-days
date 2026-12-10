import numpy as np, json, sys, colorsys
from PIL import Image
img=Image.open(sys.argv[1]).convert('RGB'); im=np.asarray(img).astype(np.float64)
H,W,_=im.shape
def hsv(px):
    p=px/255; mx=p.max(1); mn=p.min(1); d=mx-mn+1e-9
    h=np.where(mx==p[:,0],((p[:,1]-p[:,2])/d)%6,np.where(mx==p[:,1],(p[:,2]-p[:,0])/d+2,(p[:,0]-p[:,1])/d+4))*60
    s=np.where(mx>0,(mx-mn)/(mx+1e-9),0); return h,s,mx
def lab(rgb):
    c=rgb/255; c=np.where(c>0.04045,((c+0.055)/1.055)**2.4,c/12.92)
    M=np.array([[0.4124,0.3576,0.1805],[0.2126,0.7152,0.0722],[0.0193,0.1192,0.9505]])
    xyz=c@M.T/np.array([0.95047,1,1.08883])
    f=np.where(xyz>0.008856,np.cbrt(xyz),7.787*xyz+16/116)
    return np.stack([116*f[:,1]-16,500*(f[:,0]-f[:,1]),200*(f[:,1]-f[:,2])],1)
G=lambda h,s,v,L:(h>60)&(h<110)&(s>.3)
E=[ # key, nome, grupo, rects, filtro, k, crop para amostra
('grama','Grama ao sol','Chão',[(100,550,150,600),(560,30,640,60),(700,560,760,620),(1100,480,1190,520),(860,300,890,360)],lambda h,s,v,L:(h>60)&(h<100)&(s>.35),3,(100,540,170,600)),
('grama_sombra','Grama na sombra','Chão',[(905,535,985,560),(745,315,820,345),(20,700,110,735)],lambda h,s,v,L:(h>60)&(h<110)&(s>.35)&(L<50),3,(890,530,990,565)),
('terra','Estrada de terra','Chão',[(425,30,575,90),(150,430,200,480),(830,460,1000,500),(1050,450,1190,470)],lambda h,s,v,L:(h>20)&(h<48)&(s>.25)&(L>40),3,(430,35,560,85)),
('patio','Pátio de areia batida','Chão',[(820,350,900,400),(1060,420,1120,440),(870,380,960,420)],lambda h,s,v,L:(h>38)&(h<62)&(s<.5)&(L>45),3,(815,350,905,400)),
('barranco','Barranco e margem','Chão',[(740,560,770,740),(640,40,700,120),(795,250,815,330)],lambda h,s,v,L:(h>15)&(h<45)&(s>.3)&(L<62),3,(745,600,780,700)),
('solo','Solo arado','Lavoura',[(150,295,350,400),(180,40,260,60)],lambda h,s,v,L:(h<38)&(s>.4)&(L<40),3,(160,300,340,395)),
('arroio','Água do arroio','Água',[(715,150,790,250),(700,280,760,380),(670,400,730,480)],lambda h,s,v,L:(h>165)&(h<215)&(s>.2),3,(712,160,780,240)),
('acude','Água do açude','Água',[(900,605,1080,690),(800,680,1050,740),(780,600,880,650)],lambda h,s,v,L:(h>165)&(h<215)&(s>.2),3,(880,600,1060,690)),
('galpao','Parede do galpão','Construção',[(1105,310,1128,355),(900,290,980,345),(1135,300,1198,330)],lambda h,s,v,L:((h<22)|(h>340))&(s>.4),3,(1100,300,1135,360)),
('arremate','Arremate branco','Construção',[(985,280,1005,345),(905,255,960,295),(1120,315,1170,345),(1000,265,1080,290)],lambda h,s,v,L:(s<.28)&(L>50),3,(985,270,1010,345)),
('telhado','Telhado cinza','Construção',[(925,150,1175,200),(880,215,1000,240)],lambda h,s,v,L:(s<.35),3,(930,150,1100,200)),
('tijolo','Chaminé de tijolo','Construção',[(1050,112,1090,135)],lambda h,s,v,L:(s>.4)&((h<25)|(h>340)),3,(1045,85,1100,140)),
('madeira','Madeira (ponte, cerca)','Construção',[(690,95,840,145),(640,470,800,530),(680,40,700,60)],lambda h,s,v,L:(h>18)&(h<42)&(s>.3),3,(690,95,840,145)),
('pedra','Pedra (muro, margem)','Construção',[(40,600,140,640),(1050,550,1200,580),(900,525,1000,560),(700,175,725,200),(330,560,360,590)],lambda h,s,v,L:(s<.22),3,(40,595,145,645)),
('estufa','Vidro da estufa','Construção',[(0,380,150,560)],lambda h,s,v,L:(s<.3)&(L>55),3,(0,380,150,560)),
('copa','Copa de árvore','Vegetação',[(760,235,850,310),(895,460,975,530)],lambda h,s,v,L:(h>60)&(h<110)&(s>.4),3,(890,455,980,535)),
('pinheiro','Pinheiro','Vegetação',[(20,640,100,730),(600,660,700,760),(380,640,470,720)],lambda h,s,v,L:(h>88)&(h<150)&(s>.3),3,(20,640,100,730)),
('tronco','Tronco','Vegetação',[(800,300,820,360),(925,525,945,560)],lambda h,s,v,L:(h>10)&(h<45)&(s>.4),3,(795,300,825,365)),
('trigo','Trigo','Lavoura',[(160,20,320,140)],lambda h,s,v,L:(h>30)&(h<60)&(L>32),3,(160,20,320,140)),
('abobora','Abóbora','Lavoura',[(340,75,520,195)],lambda h,s,v,L:(h>15)&(h<42)&(s>.6)&(L>30),3,(340,75,520,195)),
('milho','Milho e mudas','Lavoura',[(545,110,680,225),(470,250,630,370)],lambda h,s,v,L:(h>60)&(h<110)&(s>.3),3,(545,110,680,225)),
('repolho','Repolho','Lavoura',[(255,205,300,300),(390,225,450,300),(15,130,250,250)],lambda h,s,v,L:(h>60)&(h<110)&(s>.3),3,(255,205,300,300)),
('girassol','Girassol (pétala)','Lavoura',[(0,220,125,340)],lambda h,s,v,L:(h>36)&(h<60)&(s>.5)&(L>40),3,(0,220,125,340)),
('girassol_miolo','Girassol (miolo)','Lavoura',[(0,220,125,340)],lambda h,s,v,L:(h<36)&(L<38)&(s>.5),2,(0,220,125,340)),
('parreira','Parreira (folha)','Lavoura',[(330,530,660,640)],lambda h,s,v,L:(h>70)&(h<130)&(s>.4),3,(330,530,660,640)),
('uva','Uva','Lavoura',[(330,520,670,650)],lambda h,s,v,L:(h>240)&(h<330)&(s>.15),2,(330,520,670,650)),
('feno','Feno','Lavoura',[(900,340,980,380),(1000,360,1050,400),(850,265,890,300),(380,460,410,500),(490,470,540,540)],lambda h,s,v,L:(h>30)&(h<58)&(s>.45),3,(995,355,1055,400)),
('carroca','Carroça vermelha','Acento',[(405,455,480,520)],lambda h,s,v,L:((h<20)|(h>345))&(s>.5),3,(400,450,490,530)),
('boia','Boia / bote','Acento',[(1070,690,1130,740)],lambda h,s,v,L:((h<20)|(h>345))&(s>.5),3,(1070,690,1130,740)),
('espantalho','Espantalho (camisa)','Acento',[(295,135,325,165),(405,295,440,320)],lambda h,s,v,L:(h>190)&(h<240)&(s>.3),2,(290,120,330,180)),
('vapor','Vapor e espuma (luz máxima)','Luz',[(300,195,390,275),(490,245,580,320)],lambda h,s,v,L:(s<.15)&(L>60),3,(300,195,390,275)),
('hud','Placa do HUD','Interface',[(15,25,145,75),(978,25,1012,60)],lambda h,s,v,L:(s>.3)&(h>15)&(h<40),3,(10,22,150,80)),
('hud_texto','Texto do HUD','Interface',[(15,25,145,75)],lambda h,s,v,L:(L>80),1,(10,22,150,80)),
]
def km(X,k,it=50):
    q=np.quantile(X[:,0],np.linspace(.1,.9,k)); C=np.array([X[np.argmin(abs(X[:,0]-v))] for v in q])
    for _ in range(it):
        l=((X[:,None]-C[None])**2).sum(2).argmin(1)
        C=np.array([X[l==i].mean(0) if (l==i).any() else C[i] for i in range(k)])
    return l
def info(rgb,pct=None):
    Lm=lab(rgb[None])[0]; h,s,v=colorsys.rgb_to_hsv(*(rgb/255))
    C=float(np.hypot(Lm[1],Lm[2])); hab=float(np.degrees(np.arctan2(Lm[2],Lm[1]))%360)
    return dict(hex='#%02X%02X%02X'%tuple(int(round(x)) for x in rgb),pct=pct,L=round(float(Lm[0]),1),C=round(C,1),hab=round(hab),h=round(h*360),s=round(s*100),v=round(v*100))
out=[]
import base64,io
for key,nome,grupo,rects,filt,k,crop in E:
    px=np.vstack([im[y0:y1,x0:x1].reshape(-1,3) for x0,y0,x1,y1 in rects])
    L=lab(px); h,s,v=hsv(px); m=filt(h,s,v,L[:,0]); px=px[m]; L=L[m]
    l=km(L,k) if k>1 else np.zeros(len(px),int)
    cl=[info(np.median(px[l==i],0),round(100*(l==i).mean())) for i in range(k) if (l==i).sum()>3]
    cl.sort(key=lambda c:-c['L'])
    c=img.crop(crop); sc=min(4,220/max(c.size)); c=c.resize((int(c.width*sc),int(c.height*sc)),Image.LANCZOS)
    c.save(f'work/amostras/{key}.png')
    out.append(dict(key=key,nome=nome,grupo=grupo,n=int(m.sum()),tons=cl,crop=crop))
    print(f'{key:15s} n={m.sum():6d} '+'  '.join(f"{c['hex']} L{c['L']:.0f} C{c['C']:.0f} h{c['h']} {c['pct']}%" for c in cl))
# global
g=im[30:775,0:1198].reshape(-1,3)
mask=np.ones((H,W),bool); mask[:30]=0; mask[775:]=0; mask[:,1198:]=0
for x0,y0,x1,y1 in [(10,20,150,82),(970,20,1190,70),(5,730,425,775)]: mask[y0:y1,x0:x1]=0
gp=im[mask]; Lg=lab(gp); hg,sg,vg=hsv(gp)
sub=np.random.default_rng(1).choice(len(gp),40000,replace=False)
lg=km(Lg[sub],14)
gl=[info(np.median(gp[sub][lg==i],0),round(100*(lg==i).mean(),1)) for i in range(14)]
gl.sort(key=lambda c:-c['pct'])
print('GLOBAL'); [print(' ',c) for c in gl]
hist=np.histogram(Lg[:,0],bins=10,range=(0,100))[0]; hist=(hist/hist.sum()*100).round(1).tolist()
Lq=np.percentile(Lg[:,0],[1,5,25,50,75,95,99]).round(1).tolist()
Cg=np.hypot(Lg[:,1],Lg[:,2]); Cq=np.percentile(Cg,[5,25,50,75,95]).round(1).tolist()
hab=np.degrees(np.arctan2(Lg[:,2],Lg[:,1]))%360
warm=float(((Cg>12)&((hab<100)|(hab>330))).mean()*100); cool=float(((Cg>12)&(hab>=150)&(hab<=300)).mean()*100); neutral=float((Cg<=12).mean()*100)
green=float(((Cg>12)&(hab>=100)&(hab<150)).mean()*100)
print(hist,Lq,Cq,warm,green,cool,neutral)
json.dump(dict(elementos=out,global_=gl,hist=hist,Lq=Lq,Cq=Cq,temp=dict(quente=round(warm,1),verde=round(green,1),fria=round(cool,1),neutra=round(neutral,1))),open(sys.argv[2],'w'),indent=1,ensure_ascii=False)
