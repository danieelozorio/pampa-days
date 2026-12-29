extends SceneTree
## Teste sem tela da luz volumétrica (scripts/graficos/volumetrica.gd): horas, chuva, salas, halos e a opção.
## godot --headless --path projeto --script res://ferramentas/teste_volumetrica.gd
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

func _hora(h: float) -> void:
	m.clock_m = h * 60.0
	m.graficos.modulos.volumetrica._escolha = 0.0
	for i in 40:       # as luzes entram e saem do orçamento aos poucos
		m._luz_do_dia(h)
		m.graficos.modulos.luzes.atualizar(.1)
	m.graficos.modulos.volumetrica._escolha = 0.0
	m.graficos.modulos.volumetrica.atualizar(.1)

func _process(_dt: float) -> bool:
	n += 1
	if n < 5:
		return false
	var v = m.graficos.modulos.volumetrica
	m.graficos.escolhido = true
	m.chuva = false
	for k in [["muito_baixo", 0], ["medio", 1], ["alto", 2], ["ultra", 3]]:
		m.graficos.aplicar(k[0])
		_ok(v.nivel == k[1] and (v.get_child_count() == 0) == (k[1] == 0), "%s: nível %d" % k)
	m.graficos.aplicar("alto")
	_hora(7.5)
	_ok(v._feixes != null and v._feixes.visible and v._feixes.multimesh.instance_count > 50, "feixes de manhã no sítio (%d)" % (v._feixes.multimesh.instance_count if v._feixes else 0))
	_hora(12.5)
	_ok(not v._feixes.visible and not m.amb.environment.volumetric_fog_enabled, "nada ao meio-dia")
	_hora(17.5)
	_ok(v._feixes.visible, "feixes no fim da tarde")
	m.chuva = true
	_hora(17.5)
	_ok(not v._feixes.visible, "na chuva não há feixe")
	m.chuva = false
	m.alvo = Vector3(28, 0, 13)
	_hora(22.0)
	if v.nevoa:
		_ok(v._ar.visible and m.amb.environment.volumetric_fog_enabled and v._mat_ar.get_shader_parameter("densidade") < .02, "Forward+: névoa rala à noite")
		_ok(not v._halos.visible, "Forward+: sem cartão de halo por cima da névoa")
	v.aplicar(m.graficos.cfg, false)     # como no navegador
	_hora(22.0)
	_ok(v._halos.visible, "navegador: de noite só os halos (%d)" % v._halos.multimesh.visible_instance_count)
	for id in ["mata", "vila", "ctg"]:
		m.lugares.viajar(id, true)
		_hora(7.5)
		_ok(v._feixes.visible and v._feixes.custom_aabb.has_point(Vector3(m.lugares.origem.x + 20, 2, m.lugares.origem.y + 20)), "%s: feixes no lugar certo (%d)" % [id, v._feixes.multimesh.instance_count])
	m.lugares.voltar_para_casa()
	m.interiores.entrar("casa", true)
	_hora(10.0)
	_ok(v._janelas.size() == 1 and v._janelas[0].no.visible, "casa: sol pela janela")
	_ok(not v._feixes.visible, "casa: sem os feixes de fora")
	var dia: float = v._janelas[0].mat.get_shader_parameter("forca_piso")
	_hora(23.0)
	var luar: float = v._janelas[0].mat.get_shader_parameter("forca_piso")
	_ok(luar > 0.0 and luar < dia * .4, "casa: luar fraco (%.2f contra %.2f)" % [luar, dia])
	_ok(v._halos.multimesh.visible_instance_count >= 3, "casa: halo no lampião, na vela e no abajur (%d)" % v._halos.multimesh.visible_instance_count)
	m.chuva = true
	_hora(10.0)
	_ok(not v._janelas[0].no.visible, "casa: na chuva o sol não entra")
	m.chuva = false
	m.interiores.sair(true)
	_hora(10.0)
	_ok(not v._janelas[0].no.visible, "fora da casa a janela apaga")
	# a mancha da janela cai sempre dentro da sala, na frente da parede
	var certo := true
	for i in range(61, 189):
		var r: Vector3 = v.rumo_na_sala(m.sol.direcao_em(i / 10.0))
		certo = certo and absf(r.length() - 1.0) < .01 and r.z > .3 and r.y < -.45
	_ok(certo, "a luz da janela entra na sala em qualquer hora")
	m.graficos.cfg.volumetrica = 0
	m.graficos._aplicar_tudo()
	_hora(7.5)
	_ok(v.get_child_count() == 0 and not m.amb.environment.volumetric_fog_enabled, "desligada: nenhum nó")
	print("FALHAS: %d" % falhas)
	quit(1 if falhas > 0 else 0)
	return true
