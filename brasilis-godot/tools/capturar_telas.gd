extends Node
## Tira um PNG de cada tela do jogo em capturas/ (pasta ignorada pelo git).
## Precisa de janela (não roda em --headless, que não renderiza):
##   godot4 --path . tools/capturar_telas.tscn
## Usa um save falso em memória; não grava nada em user://.

const TELAS := ["home", "categorias", "quiz", "resultado", "ranking", "perfil"]


func _ready() -> void:
	await get_tree().process_frame
	GameData.duracao_transicao = 0.0
	GameData.jogador = {
		"nome": "Henan", "pontos_totais": 1240, "streak_atual": 4,
		"melhor_streak": 7, "total_partidas": 12, "ultima_jogada": "",
	}
	GameData.ranking_local = [
		{"nome": "Henan", "pontos": 1240, "streak": 7, "partidas": 12},
		{"nome": "Mateus", "pontos": 980, "streak": 5, "partidas": 9},
		{"nome": "Ana", "pontos": 610, "streak": 3, "partidas": 6},
	]
	GameData.sortear_perguntas("Mix")
	GameData.perguntas_rodada[1] = GameData.perguntas.filter(func(q): return q.get("imagem", "") != "")[0]
	for i in 5:
		var p: Dictionary = GameData.perguntas_rodada[i]
		var certa := ""
		for a in p["alternativas"]:
			if a["correta"]:
				certa = a["texto"]
		var errada: String = p["alternativas"][0]["texto"] if p["alternativas"][0]["texto"] != certa else p["alternativas"][1]["texto"]
		GameData.respostas_rodada.append({"pergunta": p["texto"], "imagem": p.get("imagem", ""), "escolhida": certa if i != 2 else errada,
			"correta": certa, "acertou": i != 2})
	GameData.acertos_rodada = 4
	GameData.pontos_rodada = 520
	GameData.conquistas_novas = ["Veterano"]
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://capturas"))
	var extra: Array = OS.get_cmdline_user_args()
	var lista: Array = extra if not extra.is_empty() else TELAS
	for tela in lista:
		await _capturar(String(tela))
	get_tree().quit()


## `tela` pode ser "resultado:PainelRevisao" para capturar com um modal aberto.
func _capturar(tela: String) -> void:
	var partes := tela.split(":")
	var cena := (load("res://scenes/%s.tscn" % partes[0]) as PackedScene).instantiate()
	get_tree().root.add_child(cena)
	if partes.size() > 1:
		cena.get_node("%" + partes[1]).visible = true
	await get_tree().create_timer(1.6).timeout
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png("res://capturas/%s.png" % tela.replace(":", "_"))
	print("capturada: ", tela)
	cena.queue_free()
	await get_tree().process_frame
