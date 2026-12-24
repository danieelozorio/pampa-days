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
	for k in ["mochila", "materiais", "jogador", "plantas", "arado", "golpes", "dia"]:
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
	# campos fundos tortos: o save é aceito, mas saneado (nada de erro ao aplicar)
	var torto := bom.duplicate(true); torto["seq"] = 12
	torto["mochila"] = [{"id": "item_que_nao_existe", "n": 1}, {"id": "pa", "n": 1}]
	torto["obras"] = {"niveis": "x", "campo_sul": 5}
	torto["bichos"] = {"lista": [5, {"tipo": "dragao", "nome": "x"}, {"tipo": "galinha", "nome": 7}], "cochos": 3}
	torto["caes"] = [3, {"id": "pingo"}]
	torto["lugar"] = ["vila", {}, 1, 2]
	torto["atividades"] = {"visitados": 4, "hoje": [], "casos": "a"}
	_escrever(A, torto)
	var t := Salvar.ler()
	_esperar(t.get("seq", 0) == 12, "save com campos fundos tortos deveria ser aceito saneado")
	_esperar(t.get("chuva", null) == false, "chuva padrão ausente")
	_esperar(t.mochila[0] == null and t.mochila[1].id == "pa", "item inexistente deveria sumir da mochila")
	_esperar(t.obras.niveis.is_empty() and t.obras.campo_sul == false, "obras tortas não saneadas")
	_esperar(t.bichos.lista.is_empty() and t.caes.is_empty() and t.lugar.is_empty(), "bichos/cães/lugar tortos não saneados")
	_esperar(not t.atividades.has("visitados") and not t.atividades.has("hoje") and not t.atividades.has("casos"), "atividades tortas não saneadas")
	# posição absurda: o save vale, mas o Juca vai para a porteira leste
	var longe := bom.duplicate(true); longe["seq"] = 20; longe["jogador"] = [99999.0, 2.0, 0.0]; longe["pilas"] = 777
	_escrever(A, longe)
	var lo := Salvar.ler()
	_esperar(lo.get("seq", 0) == 20 and lo.pilas == 777, "save com jogador fora do mundo deveria valer")
	_esperar(lo.jogador == [53.0, 14.5, PI], "jogador fora do mundo deveria ir para a porteira")
	longe["jogador"] = [1.0, -400.0, 0.0]
	_escrever(A, longe); _esperar(Salvar.ler().jogador == [53.0, 14.5, PI], "jogador com z absurdo deveria ir para a porteira")
	var enorme := bom.duplicate(true); enorme["seq"] = 21; enorme["pilas"] = 9.9e15
	enorme["mochila"] = [{"id": "pa", "n": 2000000000}]; enorme["materiais"] = {"tabua": 1e12, "prego": -5}
	enorme["arado"] = [[1, 2], [9999, 3], [-4, 1]]; enorme["molhado"] = [[1, 2], [3, 5000]]
	enorme["plantas"] = [[1, 2, "cenoura", 0, 0], [70000, 1, "milho", 0, 0], [3, 3, "milho", -2, 0]]
	_escrever(A, enorme)
	var g := Salvar.ler()
	_esperar(g.get("seq", 0) == 21, "save com quantidades enormes deveria ser aceito limitado")
	_esperar(g.pilas == Salvar.TETO_PILAS and g.mochila[0].n == Salvar.TETO_ITEM, "teto de pilas/itens")
	_esperar(g.materiais.tabua == Salvar.TETO_ITEM and g.materiais.prego == 0, "teto de materiais")
	_esperar(g.arado.size() == 1 and g.molhado.size() == 1 and g.plantas.size() == 1, "quadrados fora do mapa deveriam sumir")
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
