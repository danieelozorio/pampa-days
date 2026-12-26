extends SceneTree
## Teste sem tela do cavalo:
## godot --headless --path projeto --script res://ferramentas/teste_cavalo.gd
## Compra (com o estábulo consertado), monta, anda mais rápido, desce, salva e carrega.
var m: Node
var passo := 0
var falhas := 0

func _initialize() -> void:
	Salvar.apagar()
	m = (load("res://cenas/Main.tscn") as PackedScene).instantiate()
	root.add_child(m)

func ok(cond: bool, txt: String) -> void:
	print(("ok    " if cond else "FALHA ") + txt)
	if not cond:
		falhas += 1

func _process(_dt: float) -> bool:
	passo += 1
	if passo == 3:
		var c: Node = m.cavalgada
		ok(c.cavalo().is_empty() and not c.meu, "no começo não existe cavalo no piquete")
		var h: Node = m.historia
		var cena: Dictionary = h._achar("manha", "")
		ok(cena.get("id", "") != "valdomiro_visita", "sem o estábulo consertado ninguém oferece")
		m.obras.feitos["estabulo"] = true
		m.dia = 10
		h.vistas.clear()
		cena = h._achar("manha", "")
		ok(cena.get("id", "") == "valdomiro_visita", "com o estábulo, o Valdomiro vem oferecer o cavalo de manhã")
		h.fatos["cavalo_oferta"] = "recusou"
		h.vistas["valdomiro_visita"] = 8
		ok(h._achar("falar", "Patrão Valdomiro").get("id", "") == "valdomiro_cavalo", "se recusou, ele repete a oferta no CTG")
		# recusa, salva, abre o jogo de novo e aceita depois, no CTG
		var visita: Array = HistoriaCavalo.ENC.valdomiro_visita.filter(func(p): return p.t == "escolha")[0].opcoes
		h.vistas.erase("valdomiro_visita"); h.fatos.erase("cavalo_oferta")
		h._fazer(visita[4].passos[0].f)   # "Agora não"
		h.vistas["valdomiro_visita"] = 8
		ok(h.fatos.get("cavalo_oferta", "") == "recusou" and not c.meu, "recusou: o cavalo ainda não é dele")
		var salvo: Dictionary = Salvar.coletar(m)
		h.fatos.clear(); h.vistas.clear()
		Salvar.aplicar(m, salvo)
		ok(h.fatos.get("cavalo_oferta", "") == "recusou" and not c.meu and c.cavalo().is_empty(), "depois de salvar e abrir, a recusa continua e não há cavalo")
		m.dia = 12
		var ctg: Dictionary = h._achar("falar", "Patrão Valdomiro")
		ok(ctg.get("id", "") == "valdomiro_cavalo", "no CTG o Valdomiro oferece de novo")
		h._fazer(HistoriaDados.NOS.cavalo_preto.faz)
		ok(c.meu and c.pelagem == "preto" and not c.cavalo().is_empty(), "aceitou no CTG: o preto está no piquete")
		ok(h._achar("falar", "Patrão Valdomiro").get("id", "") != "valdomiro_cavalo", "depois de aceitar não oferece mais")
		var salvo2: Dictionary = Salvar.coletar(m)
		c.meu = false
		Salvar.aplicar(m, salvo2)
		ok(c.meu and c.pelagem == "preto", "salvar e abrir mantém o preto")
		var velho: Dictionary = c.cavalo()
		(velho.o as Node).queue_free()
		m.animais.erase(velho)
		c.meu = false
		h.fatos.erase("cavalo_oferta")
		ok(HistoriaCavalo.ENC.valdomiro_visita.filter(func(p): return p.t == "escolha")[0].opcoes.size() == 5, "quatro cavalos e o \"agora não\" para escolher")
		h._fazer(HistoriaDados.NOS.cavalo_alazao.faz)
		ok(c.meu and c.pelagem == "alazao", "escolheu o alazão")
		var a: Dictionary = c.cavalo()
		ok(not a.is_empty(), "o cavalo do estábulo existe")
		m.pl.x = a.x - .5; m.pl.z = a.z; m.pl.f = 0.0
		ok(c.usar() and c.montado, "F perto do cavalo monta")
		ok(m.jogador.position.y >= 0.0, "Juca sobe na sela")
		m.mov.montaria = c.fator(false)
		var d: Vector2 = m.mov.passo(Vector2(1, 0), false, false, 1.0)
		ok(d.length() > 0.0, "anda montado")
		m.mov.parar(); m.mov.montaria = 1.0
		var d2: Vector2 = m.mov.passo(Vector2(1, 0), false, false, 1.0)
		ok(d.x > d2.x, "montado anda mais rápido que a pé")
		var x0: float = m.pl.x
		m.pl.x += 3.0
		c.atualizar(.016)
		ok(absf(a.x - m.pl.x) < .01, "o cavalo vai junto")
		ok(c.usar() and not c.montado, "F montado desce")
		ok(not a.has("montado"), "cavalo solto depois de descer")
		c.montar(a)
		c.nova_manha()
		ok(not c.montado, "nova manhã desmonta")
		ok(c.coletar().meu == true, "coletar guarda o cavalo")
		c.meu = false
		c.restaurar({"meu": true})
		ok(c.meu and c.pelagem == "baio", "restaurar traz o cavalo (save antigo vira baio)")
		c.restaurar({})
		ok(not c.meu, "save antigo (sem cavalo) abre")
		# montar e descer colado em cerca, água, parede: ninguém fica preso
		c.meu = true
		var pontos := {"cerca do piquete": Vector2(46.4, 11.0), "parede do estábulo": Vector2(48.0, 8.9), "canto do piquete": Vector2(46.4, 9.7)}
		for e in m.mapa.get("zones", []):
			pass
		for xi in range(460, 550, 2):
			var px := xi / 10.0
			if not m.hit(px, 11.0) and m.hit(px + .45, 11.0):
				pontos["cerca/parede do piquete"] = Vector2(px, 11.0)
				break
		var agua := _achar_agua()
		if agua != Vector2.ZERO:
			pontos["beira da água"] = agua
		for nome in pontos:
			var p: Vector2 = pontos[nome]
			if m.hit(p.x, p.y):
				print("(pulado: ponto sólido) ", nome)
				continue
			var cav: Dictionary = c.cavalo()
			cav.x = p.x + .5; cav.z = p.y; cav.erase("fora")
			m.pl.x = p.x; m.pl.z = p.y; m.pl.f = 0.0
			c.montar(cav)
			ok(c.montado, "monta em " + nome)
			c.atualizar(.016)
			c.apear()
			ok(not c.montado, "desce em " + nome)
			var livre := false
			for dir in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]:
				var nx: float = m.pl.x + dir.x * .15
				var nz: float = m.pl.z + dir.y * .15
				if m._livre(nx, nz) and not m.esbarra_em_alguem(m.pl.x, m.pl.z, nx, nz):
					livre = true
			if not livre:
				var qtos := 0
				for dir in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]:
					if m._livre(m.pl.x + dir.x * .15, m.pl.z + dir.y * .15):
						qtos += 1
				print("  (sem cavalo no caminho: %d direções livres; Juca em %s, cavalo em %s,%s)" % [qtos, Vector2(m.pl.x, m.pl.z), cav.x, cav.z])
			ok(livre, "não prende o Juca em " + nome)
		# passada: o casco em apoio anda para trás (relativo ao corpo) na velocidade do chão
		var ap: AnimationPlayer = c.cavalo().anim
		c.preparar(ap)
		var hsk: Skeleton3D = c.cavalo().o.find_child("Skeleton3D", true, false)
		for g in [["trote_m", 4.2], ["galope_m", 8.4]]:
			var vs := _vel_apoio(ap.get_animation(g[0]), hsk)
			var esc: float = clampf(float(g[1]) / (c.RENDE * float(c.GAITOS[g[0]])), .4, 3.5)
			var chao := vs * esc
			print("   ", g[0], ": casco em apoio a ", snappedf(vs, .01), " m/s na velocidade 1; com a animação a ", snappedf(esc, .01), "x dá ", snappedf(chao, .01), " m/s contra ", g[1], " m/s do chão")
			ok(absf(chao - float(g[1])) / float(g[1]) < .25, "casco não desliza no " + str(g[0]) + " (dentro de 25%)")
		print("FIM falhas=%d" % falhas)
		quit(1 if falhas > 0 else 0)
	return false

func _achar_agua() -> Vector2:
	for x in range(2, 60):
		for z in range(2, 60):
			if m.celula(float(x), float(z)) == 2 and not m.hit(float(x) - .9, float(z)):
				var n := 0
				for d in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]:
					if m._livre(float(x) - .9 + d.x * .15, float(z) + d.y * .15):
						n += 1
				if n >= 3 and x > 10:
					return Vector2(float(x) - .9, float(z))
	return Vector2.ZERO

## Velocidade média, para trás, dos cascos enquanto estão no chão (a metade mais baixa da passada).
func _vel_apoio(an: Animation, sk: Skeleton3D) -> float:
	var L := an.length
	var N := 60
	var soma := 0.0
	var n := 0
	for nome in ["casco.mao.l", "casco.mao.r", "casco.pata.l", "casco.pata.r"]:
		var b := sk.find_bone(nome)
		var ys := []
		var zs := []
		for i in N + 1:
			_pose(an, sk, L * i / N)
			var t := Transform3D.IDENTITY
			var k := b
			while k >= 0:
				t = sk.get_bone_pose(k) * t
				k = sk.get_bone_parent(k)
			ys.append(t.origin.y); zs.append(t.origin.z)
		var lim: float = float(ys.min()) + (float(ys.max()) - float(ys.min())) * .35
		for i in N:
			if ys[i] <= lim and zs[i + 1] < zs[i]:
				soma += (zs[i] - zs[i + 1]) / (L / N)
				n += 1
	return soma / maxf(1, n)

func _pose(an: Animation, sk: Skeleton3D, t: float) -> void:
	for ti in an.get_track_count():
		var bi := sk.find_bone(str(an.track_get_path(ti)).get_slice(":", 1))
		if bi < 0:
			continue
		match an.track_get_type(ti):
			Animation.TYPE_POSITION_3D: sk.set_bone_pose_position(bi, an.position_track_interpolate(ti, t))
			Animation.TYPE_ROTATION_3D: sk.set_bone_pose_rotation(bi, an.rotation_track_interpolate(ti, t))
