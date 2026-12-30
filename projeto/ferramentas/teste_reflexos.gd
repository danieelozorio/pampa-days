extends SceneTree
## Teste sem tela do espelho d'água (graficos/reflexos.gd): liga só com água na tela, acerta a conta do reflexo com a
## câmera andando entre uma imagem e outra, não acende o sol dele no jogo e some por inteiro quando desligado.
## godot --headless --path projeto --script res://ferramentas/teste_reflexos.gd
var m: Node
var n := 0
var falhas := 0

func _initialize() -> void:
	Salvar.apagar()
	TelaInicial.vista = true
	m = (load("res://cenas/Main.tscn") as PackedScene).instantiate()
	m.set_meta("sem_abertura", true)
	root.add_child(m)

func _ok(cond: bool, txt: String) -> void:
	print(("ok     " if cond else "FALHOU ") + txt)
	if not cond:
		falhas += 1

func _ir(x: float, z: float) -> void:
	m.pl.x = x
	m.pl.z = z
	m.alvo = Vector3(x, 0, z)
	m.set_zoom(1.2)

func _process(_dt: float) -> bool:
	n += 1
	var r = m.graficos.modulos.reflexos
	match n:
		5:
			m.graficos.escolhido = true
			m.graficos._medindo = false
			m.graficos.aplicar("alto")
			_ir(28, 13)
		15:
			_ok(not r.ligado and r.vp.render_target_update_mode == SubViewport.UPDATE_DISABLED, "sem água na tela o espelho para")
			_ok(m.cam.cull_mask & r.CAMADA == 0 and r._sol.layers == r.CAMADA, "o sol do espelho não ilumina o jogo")
			_ir(24, 29.5)
		30:
			_ok(r.ligado and absf(r._agua.y + .42) < .01, "liga no arroio, no nível da água")
			_ok(m.jogador.find_children("*", "MeshInstance3D", true, false).any(func(g): return g.layers & r.CAMADA != 0), "o Juca na margem reflete")
			_ok(m.mundo.find_child("Vegetacao", true, false).get_children().all(func(g): return not (g is GeometryInstance3D) or g.material_override != load("res://assets/materiais/mat_capim_vento.tres") or g.layers & r.CAMADA == 0), "o capim fica fora")
			_conta(r)
			m.graficos.escolher_opcao("reflexos", 3)
			m.lugares.viajar("lagoa", true)
		31:
			_ir(m.lugares.origem.x + 31, m.lugares.origem.y + 44)
		45:
			_ok(r.ligado and absf(r._agua.y + .3) < .01, "liga na lagoa")
			_conta(r)
			var mat: ShaderMaterial = r._agua.mat
			m.graficos.escolher_opcao("reflexos", 1)
			_ok(r.vp == null and mat.get_shader_parameter("reflexo_liga") == Vector2.ZERO and m.cam.cull_mask & r.CAMADA != 0, "desligado, não sobra nada")
			print("FALHAS: %d" % falhas)
			quit(1 if falhas > 0 else 0)
			return true
	return false

## Anda com a câmera sem refazer a imagem: o ponto da água continua caindo no mesmo lugar do espelho.
func _conta(r: Node) -> void:
	r._fotografar(m.cam)
	var antes: Transform3D = m.cam.global_transform
	m.cam.global_position += Vector3(.21, 0, -.33)
	var mp: Vector4 = r._mapa(m.cam)
	var tela := Vector2(m.cam.get_viewport().get_visible_rect().size)
	var pior := 0.0
	for uv in [Vector2(.5, .5), Vector2(.1, .2), Vector2(.85, .7)]:
		var o: Vector3 = m.cam.project_ray_origin(uv * tela)
		var d: Vector3 = m.cam.project_ray_normal(uv * tela)
		var p: Vector3 = o + d * ((r._agua.y - o.y) / d.y)
		var l: Vector3 = r._cam.global_transform.affine_inverse() * p
		var certo := Vector2(.5 + l.x / r._foto_tam.x, .5 - l.y / r._foto_tam.y)
		pior = maxf(pior, certo.distance_to(uv * Vector2(mp.x, mp.y) + Vector2(mp.z, mp.w)))
	m.cam.global_transform = antes
	_ok(pior < .001, "o reflexo não escorrega com a câmera andando (erro %.5f)" % pior)
