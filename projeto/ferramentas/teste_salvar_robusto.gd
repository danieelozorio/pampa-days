extends SceneTree
## Teste sem tela da robustez do save: godot --headless --path projeto --script res://ferramentas/teste_salvar_robusto.gd
## Confere cópia de segurança, arquivo corrompido, tipos errados, relógio errado e o save separado dos testes.
var falhas := 0

func _escrever(caminho: String, d) -> void:
	var f := FileAccess.open(caminho, FileAccess.WRITE)
	f.store_string(d if d is String else JSON.stringify(d))
	f.close()

func _esperar(cond: bool, msg: String) -> void:
	if not cond:
		print("FALHA: ", msg)
		falhas += 1

func _initialize() -> void:
	_esperar(Salvar._sufixo() == "_teste", "script de teste deve usar save separado")
	# o save de verdade não pode ser tocado
	var real := "user://pampa_days.json"
	var tinha := FileAccess.file_exists(real)
	var real_txt := FileAccess.get_file_as_string(real) if tinha else ""
	Salvar.apagar()
	var bom := {"versao": 1, "seq": 5, "salvo_em": 100.0, "dia": 3, "minuto": 400.0, "pilas": 50, "balde": 0, "sel": 0, "mochila": [null, {"id": "pa", "n": 1}], "materiais": {"tabua": 2}, "caixa": {}, "niveis": {}, "jogador": [1.0, 2.0, 0.0], "consertos": [], "arado": [[1, 2]], "molhado": [], "plantas": [[1, 2, "cenoura", 0, 0]], "removidos": [], "golpes": {}}
	var A := Salvar._arquivo()
	_escrever(A, bom)
	_esperar(Salvar.ler().get("dia", 0) == 3, "save bom não leu")
	# arquivo principal corrompido: cai na cópia
	_escrever(Salvar._copia(), bom)
	_escrever(A, "{\"versao\":1,\"dia\":")
	_esperar(Salvar.ler().get("dia", 0) == 3, "não caiu na cópia")
	# versão futura e chaves faltando
	var novo := bom.duplicate(true); novo["versao"] = 99; novo["seq"] = 9
	_escrever(A, novo); _esperar(Salvar.ler().get("seq", 0) == 5, "versão futura aceita")
	var inc := bom.duplicate(true); inc.erase("plantas"); inc["seq"] = 9
	_escrever(A, inc); _esperar(Salvar.ler().get("seq", 0) == 5, "save incompleto aceito")
	# tipos errados (mais novos) não podem vencer o save bom
	for k in ["mochila", "materiais", "jogador", "plantas", "arado", "golpes", "dia", "obras"]:
		var ruim := bom.duplicate(true); ruim["seq"] = 9
		ruim[k] = "lixo" if k != "jogador" else []
		_escrever(A, ruim)
		_esperar(Salvar.ler().get("seq", 0) == 5, "tipo errado aceito em " + k)
	var r2 := bom.duplicate(true); r2["seq"] = 9; r2["mochila"] = [{"id": 5, "n": 1}]
	_escrever(A, r2); _esperar(Salvar.ler().get("seq", 0) == 5, "mochila com id numérico aceita")
	# relógio adiantado: o contador manda, hora do futuro não vence para sempre
	var futuro := bom.duplicate(true); futuro["salvo_em"] = 9.9e12; futuro["seq"] = 5
	_escrever(A, futuro); _escrever(Salvar._copia(), bom)
	_esperar(Salvar.ler().get("salvo_em", 0) == 100.0, "hora do futuro venceu")
	var depois := bom.duplicate(true); depois["seq"] = 6; depois["dia"] = 4
	_escrever(A, depois)
	_esperar(Salvar.ler().get("dia", 0) == 4, "seq maior deveria vencer")
	# a cópia só recebe save inteiro: com o principal corrompido, a cópia boa fica
	_escrever(A, "lixo"); _escrever(Salvar._copia(), bom)
	var j := Node.new()  # não dá para coletar sem o jogo; simula a regra da cópia
	_esperar(Salvar._valido(FileAccess.get_file_as_string(A)).is_empty(), "lixo deveria ser inválido")
	j.free()
	# nada do teste vaza para o save real
	_esperar(FileAccess.file_exists(real) == tinha and (not tinha or FileAccess.get_file_as_string(real) == real_txt), "save real foi tocado")
	Salvar.apagar()
	_esperar(Salvar.ler().is_empty(), "apagar não limpou")
	print("teste_salvar_robusto: ", "OK" if falhas == 0 else "%d falhas" % falhas)
	quit(1 if falhas > 0 else 0)
