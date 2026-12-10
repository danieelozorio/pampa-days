import re, sys
p = sys.argv[1]
s = open(p, encoding='utf-8').read()

def rep(old, new, count=1):
    global s
    n = s.count(old)
    if n != count:
        raise SystemExit(f'esperado {count}x, achei {n}x: {old[:60]!r}')
    s = s.replace(old, new)

rep("const MW=64,MH=36;", "const MW=64,MH=36;let SEC='Terreno';const S=n=>SEC=n;")
rep("(KP[n]||=[])", "(KP[n+'|'+SEC]||=[])")
rep("for(const n in KP){const L=KP[n],", "for(const nk in KP){const L=KP[nk],[n,sec]=nk.split('|'),")
rep("const im=new THREE.InstancedMesh(pt.geo,pt.mat,L.length);", "const im=new THREE.InstancedMesh(pt.geo,pt.mat,L.length);im.userData.sec=sec;im.name=n;")
rep("(batches[gk+'|'+mk+'|'+(shadow?1:0)]||=[])", "(batches[gk+'|'+mk+'|'+(shadow?1:0)+'|'+SEC]||=[])")
rep("const[gk,mk,sh]=key.split('|'),L=batches[key],im=new THREE.InstancedMesh(UG[gk],MATS[mk],L.length);",
    "const[gk,mk,sh,sec]=key.split('|'),L=batches[key],im=new THREE.InstancedMesh(UG[gk],MATS[mk],L.length);im.userData.sec=sec;im.name=gk+'_'+mk;")
rep("scene.fog=new THREE.Fog('#cfe6ff',60,140);",
    "scene.fog=new THREE.Fog('#cfe6ff',60,140);{const _a=scene.add.bind(scene);scene.add=(...o)=>{o.forEach(x=>{if(x&&x.userData&&x.userData.sec===undefined)x.userData.sec=SEC});return _a(...o)}}")

marks = [
 ("/* ===== água ===== */", "Agua"),
 ("// pedras na margem, aguapés, taboas", "Margens"),
 ("// casa\n", "Casa"),
 ("// galpão\n", "Galpao"),
 ("// moinho d'água\n", "Moinho"),
 ("// lenheiro, ferramentas, galinheiro", "Galpoezinhos"),
 ("// estufa\n", "Estufa"),
 ("// composteira e barril de vinho", "Composteira"),
 ("// silos\n", "Silos"),
 ("// cata-vento\n", "CataVento"),
 ("// poço\n", "Poco"),
 ("// caminhonete\n", "Caminhonete"),
 ("// banca de feira\n", "BancaFeira"),
 ("// casinha do cachorro", "CasinhaPingo"),
 ("// trator\n", "Trator"),
 ("// enfardadeira\n", "Enfardadeira"),
 ("// feno, barris, carrinho, caixas", "Feno"),
 ("// espantalhos", "Espantalhos"),
 ("// placas e lampiões", "Placas"),
 ("// aspersores", "Aspersores"),
 ("// colmeias", "Colmeias"),
 ("// produtos do kit de comida", "Produtos"),
 ("// muros de pedra", "Muros"),
 ("// cercas", "Cercas"),
 ("// bebedouros", "Bebedouros"),
 ("// varal", "Varal"),
 ("// pontes e trapiche", "Pontes"),
 ("// bote", "Bote"),
 ("// lavouras 3D", "Lavouras"),
 ("// horta\nfor", "Horta"),
 ("// parreiral", "Parreiral"),
 ("// árvores", "Arvores"),
 ("// grama, flores e pedrinhas (densidade)", "Vegetacao"),
 ("/* ===== animais ===== */", "Animais"),
]
for m, name in marks:
    if m.endswith('\nfor'):
        rep(m, m[:-3] + f"S('{name}');for")
    elif m.endswith('\n'):
        rep(m, m + f"S('{name}');")
    else:
        rep(m, m + f"\nS('{name}');")
rep("const fruits=['#F07F21'", "S('Pomar');const fruits=['#F07F21'")
rep("window.__game={pl,setClock:m=>clockM=m};",
    "window.__game={pl,setClock:m=>clockM=m,setZ,scene,an,dog,gato,ducks,npcs,smoke,leaves,flies,sprinklers,wheel,vane,clothes,buildings,winMats,lamps,sun,hemi,sol,mask,gc,cam,ground,skirt,riverM,riverC,pondM,zones,fields,bridges,river,pond,orchardStops,leafSpots,KEYS,mkAnimal,person,SUNOFF};")
open(p, 'w', encoding='utf-8').write(s)
print('ok')
