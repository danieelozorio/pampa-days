extends SceneTree
## Teste sem tela da colisão do Juca com bichos, cães, pessoas e moitas:
## godot --headless --path projeto --script res://ferramentas/teste_colisao.gd
## Anda o Juca de verdade (seta apertada) contra cada um e confere que para encostado
## sem atravessar, que sempre consegue sair de perto e que o bicho não entra nele.
var m: Node
var q := 0
var t := 0.0
var falhas := 0
var alvo: Dictionary = {}
const X := 26.5   # onde a vaca fica parada no teste
const Z := 16.5

func _initialize() -> void:
	Salvar.apagar()
	m = (load("res://cenas/Main.tscn") as PackedScene).instantiate()
	root.add_child(m)

func _ok(c: bool, txt: String) -> void:
	print(("ok   " if c else "FALHOU ") + txt)
	if not c:
		falhas += 1

func _soltar_teclas() -> void:
	for a in ["direita", "esquerda", "cima", "baixo", "correr"]:
		Input.action_release(a)

## Para o bicho e o deixa olhando para o lado (corpo deitado em x).
func _parar(a: Dictionary, x: float, z: float) -> void:
	a.x = x; a.z = z; a.tx = x; a.tz = z; a.w = 999.0
	a.face = 0.0
	a.o.rotation.y = 0.0

## Juca à esquerda do corpo, a 3 m, andando para a direita.
func _comecar(x: float, z: float) -> void:
	m.pl.x = x - 3.0; m.pl.z = z
	m.mov.parar()
	Input.action_press("direita")
	Input.action_press("correr")

func _process(dt: float) -> bool:
	t += minf(.05, dt)
	if q > 0 and t < 1.6:
		return false
	t = 0.0
	q += 1
	match q:
		1:
			m.clock_m = 10 * 60.0
			m.liberar_tudo()
		2:
			# uma vaca parada no gramado em frente de casa (lugar aberto)
			for a in m.animais:
				if a.type == "vaca":
					alvo = a; break
			_ok(not alvo.is_empty(), "tem vaca depois de liberar tudo")
			_parar(alvo, X, Z)
			_ok(m._livre(X - 3, Z) and m._livre(X, Z) and m._livre(X + 2, Z), "caminho do teste livre de cercas")
			_comecar(X, Z)
		3:
			var d: float = m.dist_corpo("vaca", alvo.o.scale.x, alvo.o.rotation.y, alvo.x, alvo.z, m.pl.x, m.pl.z)
			_ok(m.pl.x < alvo.x - .5, "Juca não atravessa a vaca (x %.2f, vaca em %.2f)" % [m.pl.x, alvo.x])
			_ok(d > m.R_JUCA - .05 and d < m.R_JUCA + .15, "para encostado na vaca (folga %.2f m)" % d)
			_ok(absf(alvo.x - X) < .01, "a vaca não foi empurrada")
			var bp: Dictionary = m.bichos.bicho_perto(m.pl.x + .45, m.pl.z)
			_ok(not bp.is_empty() and bp.a == alvo, "dá para tratar a vaca encostado nela")
			_soltar_teclas()
			Input.action_press("esquerda")
		4:
			_ok(m.pl.x < X - 2.0, "sai de perto da vaca andando para trás (x %.2f)" % m.pl.x)
			_soltar_teclas()
			# o Juca dentro da vaca (ela andou para cima dele): consegue sair
			m.pl.x = alvo.x + .1; m.pl.z = alvo.z
			m.mov.parar()
			Input.action_press("baixo")
		5:
			_ok(m.pl.z > alvo.z + .8, "preso dentro de um bicho, sai andando (z %.2f)" % (m.pl.z - alvo.z))
			_soltar_teclas()
			# a vaca andando reto para cima do Juca parado
			m.pl.x = X + 1.5; m.pl.z = Z
			m.mov.parar()
			alvo.x = X; alvo.tx = X + 3.0; alvo.tz = Z; alvo.w = 0.0
		6:
			var d: float = m.dist_corpo("vaca", alvo.o.scale.x, alvo.o.rotation.y, alvo.x, alvo.z, m.pl.x, m.pl.z)
			_ok(d > m.R_JUCA - .05 and alvo.x > X + .2, "vaca andando para encostada no Juca (folga %.2f m, andou %.2f m)" % [d, alvo.x - X])
			_parar(alvo, X, Z)
			# Pingo parado: corre contra ele
			var p: Dictionary = m.caes.caes[0]
			alvo = p
			m.pl.x = 0; m.pl.z = 0   # longe, para ele não vir atrás antes de começar
			p.x = 28.0; p.z = 14.5; p.f = 0.0; p.o.rotation.y = 0.0
			p.casa = Vector2(28.0, 14.5)
			_comecar(28.0, 14.5)
		7:
			var p: Dictionary = alvo
			_ok(m.pl.x < p.x - .25, "Juca não atravessa o Pingo (x %.2f, Pingo em %.2f)" % [m.pl.x, p.x])
			_soltar_teclas()
			# a mãe na horta
			var n: Dictionary = m.npcs[0]
			alvo = n
			m.clock_m = 10 * 60.0
			n.t = 999.0   # parada na horta durante a checagem: ela passeia e, se andasse para cima do Juca, o teste se perderia
			_comecar(n.x, n.z)
		8:
			_ok(m.pl.x < alvo.x - .4, "Juca não atravessa a mãe (x %.2f, mãe em %.2f)" % [m.pl.x, alvo.x])
			_soltar_teclas()
			# Pingo atrás da casa e o Juca na frente: contorna (ou reaparece) em vez de travar na parede
			var p: Dictionary = m.caes.caes[0]
			p.casa = m.caes.CASA_PINGO
			p.x = 27.0; p.z = 4.7; p.preso = 0.0
			m.pl.x = 27.0; m.pl.z = 11.6
			m.mov.parar()
		9, 10, 11, 12:
			pass   # dá tempo de contornar ou de reaparecer
		13:
			var p: Dictionary = m.caes.caes[0]
			var dd := Vector2(p.x - m.pl.x, p.z - m.pl.z).length()
			_ok(dd < 2.5, "Pingo preso atrás da casa chega perto do Juca (%.1f m)" % dd)
			# moitas do capão e postes do varal agora são sólidos
			var mapa: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://dados/mapa.json"))
			_ok(m.hit(18.6, 10.3) and m.hit(20.9, 10.3), "postes do varal são sólidos")
			var nat: Node = m.mundo.find_child("Natureza", true, false)
			var n_moitas := 0
			var solidas := 0
			for no in nat.get_children():
				if not String(no.name).begins_with("Arbusto") and not String(no.name).begins_with("Touceira"):
					continue
				var d: PackedFloat32Array = no.dados
				var passo := 16 if no.usa_cor else 12
				for i in range(0, d.size() - 11, passo):
					if d[i + 11] < 14.0:
						continue
					n_moitas += 1
					if m.hit(d[i + 3], d[i + 11]):
						solidas += 1
			_ok(n_moitas > 10 and solidas == n_moitas, "moitas do capão sólidas: %d de %d" % [solidas, n_moitas])
			print("FALHAS: %d" % falhas if falhas else "TUDO OK")
			quit(1 if falhas else 0)
			return true
	return false
