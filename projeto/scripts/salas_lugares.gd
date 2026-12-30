class_name SalasLugares
## Salas de dentro da Vila, do CTG, do museu e do Galpão da Hospitalidade, no mesmo formato de interiores.SALAS
## ("lugar": de que mapa é a porta; a porta de fora vem de dados/lugar_<id>.json).
## "gente": [pessoa, nome, x, z, ângulo, animação, quando ("" sempre, "baile" sábado de noite, "ano2" a partir do dia 113)].
## "acoes": o que o F faz em cada coisa (atividades.fazer). Móveis: blender/scripts/lugares/moveis.py.

const ORIGEM := Vector2(300.0, 20.0)
const S := -PI / 2   # olhando para a câmera
const SALAS := {
	"farmacia": {"nome": "Farmácia", "lugar": "vila", "w": 7.0, "d": 5.2, "porta": [3.0, 4.0], "zoom": 1.6,
		"solido": [[.6, 0, 6.4, .6], [2.1, 1.75, 4.95, 2.5], [5.9, 3.0, 7.0, 4.4]],
		"gente": [["farmaceutica", "Dona Lúcia", 3.6, 1.25, S, "parado_pe", ""]],
		"coisas": [["Balcão da farmácia", 3.5, 2.1, 1.5, "Dona Lúcia prepara chás e remédios para gente e para bicho.", "Comprar (F)"], ["Porta", 3.5, 5.0, .7, "A rua do comércio.", "Sair"]],
		"acoes": {"Balcão da farmácia": "loja:farmacia"},
		"descricao": "Vidros antigos até o teto e cheiro de eucalipto.", "no_jogo": "Comprar chás, fortificante e remédio de bicho"},
	"armazem": {"nome": "Bolicho do Ataliba", "lugar": "vila", "w": 8.4, "d": 5.6, "porta": [3.7, 4.7], "zoom": 1.45,
		"solido": [[.4, 0, 8.0, .6], [2.8, 1.75, 5.65, 2.5], [.1, 3.0, 1.0, 5.2], [6.8, 3.2, 8.2, 4.6]],
		"gente": [["bolicheiro", "Seu Ataliba", 4.3, 1.25, S, "parado_pe", ""]],
		"coisas": [["Balcão do bolicho", 4.2, 2.1, 1.5, "O Ataliba compra a colheita na hora e paga melhor que a caixa de remessa.", "Comprar e vender (F)"], ["Prateleira dos produtores", 6.75, .9, .9, "Aqui o Ataliba expõe a erva de quem produz na região.", "Olhar (F)"], ["Porta", 4.2, 5.4, .7, "A rua do comércio.", "Sair"]],
		"acoes": {"Balcão do bolicho": "loja:armazem", "Prateleira dos produtores": "erv:vitrine"},
		"descricao": "Tem de tudo: semente, prego, corda, rapadura e uma boa prosa.", "no_jogo": "Vender a colheita na hora e comprar sementes e materiais"},
	"padaria": {"nome": "Padaria Pão Nosso", "lugar": "vila", "w": 7.4, "d": 5.4, "porta": [3.2, 4.2], "zoom": 1.55,
		"solido": [[.1, 0, 2.4, 1.7], [2.7, 0, 7.3, .6], [2.5, 1.8, 5.35, 2.6], [5.6, 3.3, 7.0, 4.7]],
		"gente": [["padeira", "Dona Neusa", 4.0, 1.25, S, "parado_pe", ""]],
		"coisas": [["Balcão da padaria", 3.9, 2.1, 1.5, "Pão quente toda manhã e cuca de uva aos montes.", "Comprar (F)"], ["Forno de barro", 1.25, 1.5, 1.2, "O forno de barro da avó da Neusa, aceso desde as quatro da manhã.", "Trocar trigo por pão (F)"], ["Porta", 3.7, 5.2, .7, "A rua do comércio.", "Sair"]],
		"acoes": {"Balcão da padaria": "loja:padaria", "Forno de barro": "moer"},
		"descricao": "O calor do forno e o cheiro de pão recém-assado.", "no_jogo": "Comprar pão e cuca, trocar trigo por pão"},
	"ferraria": {"nome": "Ferraria do Germano", "lugar": "vila", "w": 7.6, "d": 5.4, "porta": [3.3, 4.3], "zoom": 1.5,
		"solido": [[4.6, 0, 7.4, 1.5], [3.1, 1.5, 3.9, 2.2], [.2, 2.0, 1.3, 4.0]],
		"gente": [["ferreiro", "Germano", 3.5, .95, S, "martelando", ""]],
		"coisas": [["Bigorna", 3.5, 1.9, 1.5, "O Germano faz o machado e a picareta de aço que o Juca precisa para as toras e os pedregulhos.", "Melhorar ferramentas (F)"], ["Fornalha", 6.0, 1.6, 1.3, "Brasa viva o dia inteiro.", "Só não encosta"], ["Porta", 3.8, 5.2, .7, "A rua de baixo.", "Sair"]],
		"acoes": {"Bigorna": "ferreiro"},
		"descricao": "Faísca, carvão e o tim-tim do martelo.", "no_jogo": "Fazer o machado e a picareta de aço"},
	"pecuaria": {"nome": "Pecuária Campo Bom", "lugar": "vila", "w": 8.6, "d": 5.8, "porta": [3.8, 4.8], "zoom": 1.42,
		"solido": [[.3, 0, 3.0, .9], [5.4, 0, 8.4, .7], [2.9, 1.75, 5.75, 2.5], [6.4, 3.0, 8.4, 4.1], [.1, 3.2, 1.3, 4.8]],
		"gente": [["pecuarista", "Dona Zilá", 4.4, 1.25, S, "parado_pe", ""]],
		"coisas": [["Balcão da pecuária", 4.3, 2.1, 1.5, "Bicho vacinado, trato bom e conselho de graça.", "Comprar bichos e trato (F)"], ["Selas", 7.4, 3.5, 1.3, "Selas feitas à mão, com pelego de ovelha.", "Só olhar"], ["Porta", 4.3, 5.6, .7, "A rua de baixo.", "Sair"]],
		"acoes": {"Balcão da pecuária": "loja:pecuaria"},
		"descricao": "Sacos de ração, selas penduradas e os bichos no curral ao lado.", "no_jogo": "Comprar bichos, trato e remédio"},
	"hospital": {"nome": "Hospital da Vila", "lugar": "vila", "w": 9.0, "d": 5.6, "porta": [4.0, 5.0], "zoom": 1.38,
		"solido": [[.3, .0, 1.4, 2.2], [2.0, .0, 3.1, 2.2], [3.7, 0, 5.4, .6], [6.0, 1.5, 7.9, 2.3], [7.4, 0, 8.9, .6], [3.4, 1.5, 3.7, 2.4]],
		"gente": [["medica", "Dra. Helena", 6.9, 1.0, S, "parado_pe", ""], ["enfermeira", "Enfermeira Cléo", 4.6, 1.5, S, "parado", ""]],
		"coisas": [["Mesa da doutora", 6.9, 2.0, 1.6, "A Dra. Helena veio de Porto Alegre para passar um ano e já faz doze.", "Consultar (F)"], ["Leito", 1.8, 1.8, 1.5, "Lençol limpo e silêncio.", "Descansar uma hora (F)"], ["Porta", 4.5, 5.4, .8, "A rua da igreja.", "Sair"]],
		"acoes": {"Mesa da doutora": "hospital", "Leito": "leito"},
		"descricao": "Paredes claras, leitos arrumados e cheiro de álcool.", "no_jogo": "Consultar, tomar vacina e descansar"},
	"delegacia": {"nome": "Delegacia", "lugar": "vila", "w": 8.0, "d": 5.4, "porta": [3.5, 4.5], "zoom": 1.48,
		"solido": [[5.0, 0, 8.0, 2.35], [2.2, 1.4, 4.1, 2.2], [.2, 0, 1.8, .6]],
		"gente": [["delegado", "Delegado Peixoto", 3.1, .95, S, "parado_pe", ""], ["prenda_azul", "Cabo Isadora", 4.9, 3.5, S, "parado_pe", "ano2"]],
		"coisas": [["Mesa do delegado", 3.1, 2.0, 1.5, "O delegado Peixoto resolve mais objeto perdido do que crime.", "Achados e perdidos (F)"], ["Cabo Isadora", 4.9, 3.5, 1.0, "A cabo Isadora cuida da ronda. Séria por fora, mate quente por dentro.", "Conversar (F)"], ["Cela", 6.5, 2.7, 1.3, "Vazia faz onze anos. O último hóspede foi um bode que comeu a horta do padre.", "Só espiar"], ["Quadro de avisos", 1.0, .6, 1.2, "Procura-se: o ladrão de rapadura do Ataliba. Suspeito: o Nico.", "Ler"], ["Porta", 4.0, 5.2, .7, "A rua da igreja.", "Sair"]],
		"acoes": {"Mesa do delegado": "delegado", "Cabo Isadora": "isadora"},
		"descricao": "Uma mesa, uma cela vazia e um ventilador que range.", "no_jogo": "Pegar um caso de achados e perdidos e receber a recompensa"},
	"ctg": {"nome": "Galpão do CTG", "lugar": "ctg", "w": 11.0, "d": 7.2, "porta": [5.0, 6.0], "zoom": 1.14,
		"solido": [[.5, .0, 4.9, 2.1], [7.4, 0, 9.9, .95], [.4, 3.2, 4.0, 5.2], [7.0, 3.2, 10.6, 5.2]],
		"gente": [["gaiteiro", "Tio Nestor", 2.0, 1.2, S, "segurando", "baile"], ["prenda_rosa", "Marisa", 5.5, 3.0, 0.0, "andar", "baile"], ["peao", "Laurindo", 5.5, 3.9, PI, "andar", "baile"],
			["prenda_azul", "Anita", 6.3, 2.0, S, "parado", ""], ["patrao", "Patrão Valdomiro", 9.0, 2.0, S, "parado_pe", "baile"]],
		"coisas": [["Pista de dança", 5.5, 3.2, 1.5, "Tábua encerada com vela. Sábado, das sete da noite em diante, tem baile.", "Dançar no baile (F)"], ["Lareira", 8.6, 1.2, 1.4, "O fogo que nunca apaga: já dura desde a fundação do CTG.", "Esquentar as mãos"], ["Palco", 2.7, 2.3, 1.4, "Gaita, violão e bumbo leguero.", "Ouvir a música no sábado"], ["Mesa dos tropeiros", 8.8, 4.2, 1.9, "Cabe a tropa inteira, com cuia passando de mão em mão.", "Tomar um mate com a turma"], ["Porta", 5.5, 7.0, .8, "O terreiro do CTG.", "Sair"]],
		"acoes": {"Pista de dança": "dancar"},
		"descricao": "Galpão de costaneira com lareira, palco e a pista de dança.", "no_jogo": "Baile no sábado, das 19h às 2h"},
	"museu": {"nome": "Museu das Missões", "lugar": "missoes", "w": 8.0, "d": 5.4, "porta": [3.5, 4.5], "zoom": 1.48,
		"solido": [[1.0, .2, 7.0, 1.2], [.3, 2.6, 1.3, 3.6], [6.6, 2.6, 7.7, 3.6]],
		"gente": [["professora", "Dona Cacilda", 6.2, 2.0, S, "parado_pe", ""]],
		"coisas": [["Relíquias das Missões", 4.0, 1.3, 2.4, "Cinco pedestais esperando as cerâmicas perdidas nas ruínas.", "Entregar relíquias (F)"], ["Porta", 4.0, 5.2, .7, "As ruínas.", "Sair"]],
		"acoes": {"Relíquias das Missões": "museu"},
		"descricao": "Peças dos povos guaranis, guardadas com carinho.", "no_jogo": "Entregar as relíquias achadas nas ruínas"},
	"hospitalidade": {"nome": "Galpão", "lugar": "acampamento", "w": 9.0, "d": 6.0, "porta": [4.0, 5.0], "zoom": 1.32,
		"solido": [[1.3, 1.75, 4.15, 2.5], [6.3, 0, 8.8, .95], [5.3, 3.0, 8.9, 5.0], [.1, 3.4, 1.0, 5.4]],
		"gente": [["guia", "Dona Marlize", 2.8, 1.25, S, "parado_pe", ""], ["vovo", "Seu Pompílio", 6.0, 2.2, S, "segurando", ""]],
		"coisas": [["Balcão do passaporte", 2.7, 2.1, 1.6, "A Dona Marlize carimba, conta causo e entrega o prêmio de quem visita os doze piquetes.", "Ver o passaporte (F)"], ["Fogão de chão", 7.5, 1.3, 1.3, "Chaleira preta de fumaça, sempre no ponto do mate.", "Esquentar as mãos"], ["Porta", 4.5, 5.8, .8, "As ruas do acampamento.", "Sair"]],
		"acoes": {"Balcão do passaporte": "hospitalidade"},
		"descricao": "O ponto de encontro de quem chega: mapa, mate e o passaporte dos piquetes.", "no_jogo": "Ver o passaporte dos piquetes e receber o prêmio"},
}

static func movel(it: Node, s: Node3D, nome: String, x: float, z: float, giro := 0.0, y := 0.0, esc := 1.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = nome
	mi.mesh = it.jogo.lugares._malha_glb("moveis/" + nome)
	mi.position = Vector3(x, y, z)
	mi.rotation.y = deg_to_rad(giro)
	mi.scale = Vector3.ONE * esc
	s.add_child(mi)
	return mi

## Piso de ladrilho em xadrez, com o rejunte.
static func _ladrilho(s: Node3D, w: float, d: float, a: Color, b: Color, lado: float) -> void:
	var img := Image.create(128, 128, true, Image.FORMAT_RGB8)
	for j in 128:
		for i in 128:
			var c := a if (i / 64 + j / 64) % 2 == 0 else b
			var bx := mini(i % 64, 63 - i % 64)
			var bz := mini(j % 64, 63 - j % 64)
			img.set_pixel(i, j, c.darkened(.28) if mini(bx, bz) < 2 else c.darkened(.05 * float((i * 7 + j * 13) % 11) / 11.0))
	img.generate_mipmaps()
	var m := StandardMaterial3D.new()
	m.albedo_texture = ImageTexture.create_from_image(img)
	m.roughness = .6
	m.uv1_scale = Vector3(w / (lado * 2.0), d / (lado * 2.0), 1.0)
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	var pm := PlaneMesh.new()
	pm.size = Vector2(w, d)
	pm.material = m
	var mi := MeshInstance3D.new()
	mi.mesh = pm
	mi.position = Vector3(w / 2.0, .008, d / 2.0)
	s.add_child(mi)

## Monta a sala: chão, paredes em corte, janelas, móveis e as pessoas.
static func montar(it: Node, id: String, s: Node3D) -> void:
	var q: Dictionary = SALAS[id]
	var w: float = q.w
	var d: float = q.d
	var cor: Array = {"farmacia": ["#c9b48c", "#d9eadf", "#4f8f6d"], "armazem": ["#8a6a48", "#e8c58c", "#6b4529"], "padaria": ["#b8713f", "#f4dcb4", "#8a4a2c"],
		"ferraria": ["#6a5a4c", "#a08468", "#4a3524"], "pecuaria": ["#a87a4c", "#d8c79a", "#5e3d24"], "hospital": ["#d6dcd6", "#e6f0ee", "#6fa8a8"],
		"delegacia": ["#8a6040", "#c9d2d6", "#36506a"], "ctg": ["#8d6340", "#94683f", "#4a2f1b"], "museu": ["#b0694a", "#efe2c8", "#8a4c37"], "hospitalidade": ["#96693f", "#a87a4c", "#4a2f1b"]}[id]
	it._assoalho(s, w, d, [cor[0]])
	var lajota: Array = {"farmacia": ["#e9e2cf", "#a9c9b4", .5], "padaria": ["#c9814f", "#b36c3e", .45], "hospital": ["#e8eeec", "#c3d8d8", .5], "museu": ["#b8714f", "#a56244", .6]}.get(id, [])
	if not lajota.is_empty():
		_ladrilho(s, w, d, Color(lajota[0]), Color(lajota[1]), lajota[2])
	it._paredes(s, w, d, q.porta, cor[1], cor[2])
	match id:
		"farmacia":
			for x in [1.85, 5.15]:
				movel(it, s, "estante_remedios", x, .3)
			it._janela(s, 3.5, 1.35, .55, .8)
			movel(it, s, "balcao_branco", 3.5, 2.1)
			it._kaykit(s, "cabinet_medium_decorated", 6.55, 3.7, -90.0, Vector3(.6, .5, .55))
			it._movel(s, "pottedPlant", .5, 4.6, 0.0, Vector3.ONE * 2.4)
		"armazem":
			for x in [1.65, 6.75]:
				movel(it, s, "estante_secos", x, .3)
			it._janela(s, 4.2, 1.3, 1.2, .9)
			movel(it, s, "balcao_loja", 4.2, 2.1)
			movel(it, s, "racao", .55, 4.1, 90.0, 0.0, .9)
			it._kaykit(s, "table_medium", 7.5, 3.9, 0.0, Vector3(.6, .75, .6))
			it._kaykit(s, "chair_stool_wood", 6.7, 4.3, 0.0, Vector3.ONE * .6)
			it._cilindro(s, 7.4, .745, 3.8, .07, .3, "#2f6b3c", .04)
		"padaria":
			movel(it, s, "forno_pao", 1.3, .85)
			it._luz(s, Vector3(1.3, 1.1, 2.0), "#ff9a45", 3.2, 1.2, 3.5)
			movel(it, s, "estante_paes", 3.95, .3)
			movel(it, s, "estante_paes", 6.15, .3)
			movel(it, s, "vitrine_paes", 3.9, 2.15)
			it._kaykit(s, "table_medium", 6.3, 4.0, 0.0, Vector3(.6, .75, .6))
			movel(it, s, "racao", .6, 4.2, 90.0, 0.0, .75)
		"ferraria":
			movel(it, s, "fornalha", 5.6, .8)
			it._luz(s, Vector3(5.6, 1.5, 1.8), "#ff7a2a", 5.0, 2.4, 5.0)
			movel(it, s, "bigorna", 3.5, 1.85)
			movel(it, s, "painel_ferramentas", 1.7, .1, 0.0, .95)
			it._kaykit(s, "table_medium", .75, 3.0, 90.0, Vector3(.7, .75, .5))
			it._cilindro(s, 6.9, 0, 4.6, .3, .6, "#7a5433")
		"pecuaria":
			movel(it, s, "racao", 1.6, .5)
			movel(it, s, "estante_secos", 7.0, .3)
			it._janela(s, 4.4, 1.3, 1.1, .9)
			movel(it, s, "balcao_loja", 4.3, 2.1)
			movel(it, s, "selas", 7.4, 3.5)
			it._fardo(s, .2, 0, 3.3, 1.2, 3.95)
			it._fardo(s, .2, 0, 4.05, 1.2, 4.7)
			it._fardo(s, .3, .42, 3.6, 1.1, 4.3)
		"hospital":
			for x in [.85, 2.55]:
				movel(it, s, "leito", x, 1.15)
			movel(it, s, "biombo", 3.55, 1.5, 90.0, 0.0, .8)
			movel(it, s, "armario_medico", 4.6, .3)
			movel(it, s, "armario_medico", 8.15, .3)
			it._janela(s, 1.7, 1.45, .9, .8)
			it._janela(s, 6.35, 1.3, 1.0, .9)
			movel(it, s, "mesa_escritorio", 6.95, 1.9)
			it._movel(s, "bench", 1.4, 4.7, 180.0, Vector3.ONE * 2.25)
			it._movel(s, "pottedPlant", 8.5, 5.0, 0.0, Vector3.ONE * 2.4)
		"delegacia":
			movel(it, s, "cela", 6.55, 2.3)
			it._caixa(s, 5.05, 0, 0, 5.15, 2.3, 2.3, "#8f979b")
			movel(it, s, "leito", 7.4, 1.1, 0.0, 0.0, .9)
			movel(it, s, "mesa_escritorio", 3.15, 1.8)
			movel(it, s, "quadro_avisos", 1.05, .06, 0.0, 1.0)
			it._janela(s, 3.4, 1.35, 1.0, .8)
			it._kaykit(s, "cabinet_medium_decorated", 1.0, .3, 0.0, Vector3(.55, .42, .5))
			it._movel(s, "bench", 1.3, 4.5, 180.0, Vector3.ONE * 2.25)
			it._movel(s, "coatRackStanding", 4.6, .45, 0.0, Vector3.ONE * 2.1)
		"ctg":
			movel(it, s, "palco", 2.7, 1.05)
			movel(it, s, "lareira", 8.65, .4)
			it._luz(s, Vector3(8.65, 1.0, 1.6), "#ff8a3d", 5.0, 3.0, 20.0)
			it._janela(s, 5.9, 1.25, 1.1, 1.0)
			movel(it, s, "mesa_longa", 2.2, 4.2)
			movel(it, s, "mesa_longa", 8.8, 4.2)
			for k in 20:   # bandeirinhas na parede do fundo
				var b: MeshInstance3D = it._caixa(s, .3 + k * .53, 2.25 - .12 * absf(sin(k * .52)), .05, .58 + k * .53, 2.5 - .12 * absf(sin(k * .52)), .07, ["#d3322b", "#f0c02f", "#2f7d46"][k % 3])
				b.rotation.z = .06 * sin(k * 1.3)
		"hospitalidade":
			movel(it, s, "balcao_loja", 2.7, 2.1)
			movel(it, s, "quadro_avisos", 2.7, .06, 0.0, 1.0)
			it._janela(s, 5.1, 1.3, 1.0, .9)
			movel(it, s, "lareira", 7.55, .4)
			it._luz(s, Vector3(7.55, 1.0, 1.6), "#ff8a3d", 4.5, 2.6, 20.0)
			movel(it, s, "mesa_longa", 7.1, 4.0)
			movel(it, s, "racao", .55, 4.4, 90.0, 0.0, .9)
			for k in 17:   # bandeirinhas do Rio Grande na parede do fundo
				it._caixa(s, .25 + k * .5, 2.25 - .1 * absf(sin(k * .6)), .05, .52 + k * .5, 2.5 - .1 * absf(sin(k * .6)), .07, ["#2f7d46", "#d3322b", "#f0c02f"][k % 3])
		"museu":
			for k in 5:
				movel(it, s, "pedestal", 1.5 + k * 1.25, .75)
			movel(it, s, "painel_museu", 4.0, .08, 0.0, 1.15)
			for x in [.8, 7.1]:
				movel(it, s, "pedestal", x, 3.1, 0.0, 0.0, 1.15)
				var v: Mesh = it.jogo.lugares._malha_glb("reliquia")
				var mi := MeshInstance3D.new()
				mi.mesh = v
				mi.position = Vector3(x, 1.02, 3.1)
				mi.scale = Vector3.ONE * 1.2
				s.add_child(mi)
			it._movel(s, "rugRectangle", 4.0, 3.3, 0.0, Vector3(1.9, 1.0, 1.7))
	it._luz(s, Vector3(w * .3, 2.2, d * .62), "#ffdca8", 3.5 + w * .5, 1.6, 27.0)
	it._luz(s, Vector3(w * .75, 2.2, d * .55), "#ffdca8", 3.5 + w * .5, 1.6, 27.0)
	it._movel(s, "rugDoormat", (q.porta[0] + q.porta[1]) / 2.0, d - .35, 0.0, Vector3.ONE * 2.1)
	var l: Array = []
	for g in q.gente:
		var o: Node3D = it.jogo.lugares.pessoa(g[0], str(g[1]))
		o.position = Vector3(g[2], .3 if id == "ctg" and g[0] == "gaiteiro" else 0.0, g[3])
		o.rotation.y = g[4]
		s.add_child(o)
		if g[0] == "gaiteiro":
			it.jogo.lugares._gaita(o)
		var an := o.find_child("AnimationPlayer", true, false) as AnimationPlayer
		if an.has_animation(g[5]):
			an.get_animation(g[5]).loop_mode = Animation.LOOP_LINEAR
			an.play(g[5])
		l.append({"g": g, "o": o})
	s.set_meta("gente", l)

## Quem aparece agora: no sábado de noite o baile enche o galpão e os pares rodam.
static func atualizar(it: Node, id: String, s: Node3D) -> void:
	if id == "armazem":
		it.jogo.ervateira.sala.vitrine(it, s)
	var baile: bool = it.jogo.atividades.tem_baile()
	for e in s.get_meta("gente", []):
		var o: Node3D = e.o
		o.visible = e.g[6] == "" or (e.g[6] == "ano2" and it.jogo.dia >= 113) or (e.g[6] == "baile" and baile)
		if id == "ctg" and baile and e.g[0] in ["prenda_rosa", "peao"]:
			var a: float = it.jogo.tm * 1.3 + (PI if e.g[0] == "peao" else 0.0)
			o.position = Vector3(5.5 + cos(it.jogo.tm * .4) * .5 + cos(a) * .45, 0, 3.0 + sin(it.jogo.tm * .4) * .25 + sin(a) * .45)
			o.rotation.y = -a + PI
