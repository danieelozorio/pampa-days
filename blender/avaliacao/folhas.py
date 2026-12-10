from PIL import Image,ImageDraw,ImageFont
f=ImageFont.truetype('/home/claude/work/projeto/assets/fontes/Baloo2.ttf',19)
fb=ImageFont.truetype('/home/claude/work/projeto/assets/fontes/Baloo2.ttf',28)
T=[('shovel','pá'),('pickaxe','picareta'),('axe','machado'),('hammer','martelo'),('saw','serrote'),('bucket_metal','balde'),('lantern','lampião'),('torch','tocha'),('rope_bundle_A','rolo de corda'),('nail','prego'),('mallet','marreta'),('trowel','colher de pedreiro'),('knife','faca'),('anvil','bigorna'),('grindstone','rebolo'),('wrench_A','chave inglesa'),('handplane','plaina'),('journal_open','caderno'),('map_rolled','mapa enrolado'),('compass_base','bússola')]
R=[('Wood_Log_A','tora'),('Wood_Log_Stack','pilha de lenha'),('Wood_Plank_A','tábua'),('Wood_Planks_Stack_Medium','pilha de tábuas'),('Stone_Brick','tijolo de pedra'),('Stone_Bricks_Stack_Medium','pilha de pedras'),('Stone_Chunks_Small','cascalho'),('Textiles_A','tecido'),('Textiles_Stack_Small','fardos de pano'),('Pallet_Wood','palete'),('Pallet_Wood_Covered_A','palete coberto'),('Fuel_A_Barrel','tonel'),('Fuel_A_Jerrycan','galão'),('Iron_Bar','barra de ferro'),('Iron_Nugget_Medium','pepita de ferro'),('Copper_Nugget_Medium','pepita de cobre'),('Gold_Nugget_Medium','pepita de ouro'),('Parts_Pile_Small','sucata'),('Parts_Cog','engrenagem')]
def folha(L,titulo,nome):
    C=5; rows=(len(L)+C-1)//C
    W=Image.new('RGB',(C*240,50+rows*270),(60,40,30)); d=ImageDraw.Draw(W)
    d.text((14,8),titulo,fill='white',font=fb)
    for i,(n,t) in enumerate(L):
        x,y=(i%C)*240,50+(i//C)*270
        W.paste(Image.open(f'th/{n}.png'),(x,y)); d.text((x+8,y+242),t,fill='white',font=f)
    W.save(nome)
folha(T,'KayKit RPG Tools Bits (CC0): 20 de 57 peças','ferramentas.png')
folha(R,'KayKit Resource Bits (CC0): 19 de 81 peças','recursos.png')
