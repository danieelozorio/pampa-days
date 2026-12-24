extends SceneTree
## Teste sem tela da robustez do save: godot --headless --path projeto --script res://ferramentas/teste_salvar_robusto.gd
## Confere cópia de segurança, arquivo corrompido, versão nova demais e save incompleto.
func _initialize() -> void:
	var falhas := 0
	Salvar.apagar()
	var bom := {"versao": 1, "salvo_em": 100.0, "dia": 3, "minuto": 400.0, "pilas": 50, "balde": 0, "sel": 0, "mochila": [], "materiais": {}, "caixa": {}, "niveis": {}, "jogador": [1.0, 2.0, 0.0], "consertos": [], "arado": [], "molhado": [], "plantas": [], "removidos": [], "golpes": {}}
	var f := FileAccess.open(Salvar.ARQUIVO, FileAccess.WRITE); f.store_string(JSON.stringify(bom)); f.close()
	if Salvar.ler().get("dia", 0) != 3: print("FALHA: save bom não leu"); falhas += 1
	# arquivo principal corrompido: cai na cópia
	f = FileAccess.open(Salvar.ARQUIVO_COPIA, FileAccess.WRITE); f.store_string(JSON.stringify(bom)); f.close()
	f = FileAccess.open(Salvar.ARQUIVO, FileAccess.WRITE); f.store_string("{\"versao\":1,\"dia\":"); f.close()
	if Salvar.ler().get("dia", 0) != 3: print("FALHA: não caiu na cópia"); falhas += 1
	# versão futura é recusada
	var novo := bom.duplicate(); novo["versao"] = 99; novo["salvo_em"] = 200.0
	f = FileAccess.open(Salvar.ARQUIVO, FileAccess.WRITE); f.store_string(JSON.stringify(novo)); f.close()
	if Salvar.ler().get("dia", 0) != 3: print("FALHA: versão futura aceita"); falhas += 1
	# save sem chaves obrigatórias é recusado
	var inc := bom.duplicate(); inc.erase("plantas"); inc["salvo_em"] = 300.0
	f = FileAccess.open(Salvar.ARQUIVO, FileAccess.WRITE); f.store_string(JSON.stringify(inc)); f.close()
	if Salvar.ler().get("salvo_em", 0) != 100.0: print("FALHA: save incompleto aceito"); falhas += 1
	Salvar.apagar()
	if not Salvar.ler().is_empty(): print("FALHA: apagar não limpou"); falhas += 1
	print("teste_salvar_robusto: ", "OK" if falhas == 0 else "%d falhas" % falhas)
	quit(1 if falhas > 0 else 0)
