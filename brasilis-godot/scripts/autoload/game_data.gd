extends Node
## GameData — autoload (singleton) registrado em project.godot como "GameData".
##
## Guarda todo o estado do jogo: banco de perguntas (carregado de um JSON local),
## dados do jogador, ranking local e o estado da rodada de quiz em andamento.
## Tudo é 100% local (arquivo em user://) — não há servidor, API ou banco de
## dados remoto, conforme exigido pelas diretrizes do Projeto de Extensão.

const SAVE_PATH := "user://brasilis_save.json"
const PERGUNTAS_PATH := "res://data/perguntas.json"
const PERGUNTAS_POR_RODADA := 5
const TEMPO_POR_PERGUNTA := 30.0

var categorias: Array = []
var perguntas: Array = []

var jogador: Dictionary = {
	"nome": "",
	"pontos_totais": 0,
	"streak_atual": 0,
	"melhor_streak": 0,
	"total_partidas": 0,
	"ultima_jogada": "", # "AAAA-MM-DD"
}

# Cada item: {"nome": String, "pontos": int, "streak": int, "partidas": int}
var ranking_local: Array = []

## Preferências do jogador (salvas junto com o progresso).
var config: Dictionary = {"som": true}

## ids das perguntas vistas nas últimas rodadas. O sorteio dá prioridade às
## que ficaram de fora, para o jogador não ver sempre as mesmas.
var historico_ids: Array = []
const TAMANHO_HISTORICO := 40

## Nome bonito da categoria para a interface (o JSON usa "Historia", sem
## acento, como chave — mudar a chave quebraria saves e ícones antigos).
const NOMES_EXIBICAO := {"Historia": "História"}

# ---------- Estado da rodada atual ----------
var categoria_escolhida: String = "Mix"
var perguntas_rodada: Array = []
var indice_pergunta: int = 0
var acertos_rodada: int = 0
var pontos_rodada: int = 0
## Uma entrada por pergunta respondida na rodada, para a revisão no Resultado:
## {"pergunta", "escolhida", "correta", "acertou"}
var respostas_rodada: Array = []
## Conquistas liberadas pela última rodada (nomes), para comemorar no Resultado.
var conquistas_novas: Array = []

# Definição das conquistas (id, nome, descrição, ícone, condição)
const CONQUISTAS := [
	{"id": "primeira_vitoria", "nome": "Primeira Vitória", "descricao": "Complete seu primeiro quiz", "icone": "🎯"},
	{"id": "veterano", "nome": "Veterano", "descricao": "Jogue 10 partidas", "icone": "🎮"},
	{"id": "streak_7", "nome": "Dedicado", "descricao": "Mantenha um streak de 7 dias", "icone": "🔥"},
	{"id": "pontuador", "nome": "Pontuador", "descricao": "Alcance 500 pontos", "icone": "💯"},
	{"id": "mestre", "nome": "Mestre", "descricao": "Alcance 1000 pontos", "icone": "👑"},
	{"id": "lenda", "nome": "Lenda", "descricao": "Mantenha um streak de 30 dias", "icone": "⭐"},
]


func _ready() -> void:
	_carregar_perguntas()
	_carregar_save()
	_criar_cortina()
	_criar_audio()


func _carregar_perguntas() -> void:
	if not FileAccess.file_exists(PERGUNTAS_PATH):
		push_error("GameData: arquivo de perguntas não encontrado em %s" % PERGUNTAS_PATH)
		return
	var f := FileAccess.open(PERGUNTAS_PATH, FileAccess.READ)
	var texto := f.get_as_text()
	f.close()
	var resultado: Variant = JSON.parse_string(texto)
	if typeof(resultado) != TYPE_DICTIONARY:
		push_error("GameData: JSON de perguntas inválido")
		return
	categorias = resultado.get("categorias", [])
	perguntas = resultado.get("perguntas", [])


func _carregar_save() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	var texto := f.get_as_text()
	f.close()
	var dados: Variant = JSON.parse_string(texto)
	if typeof(dados) != TYPE_DICTIONARY:
		return
	if dados.has("jogador"):
		for chave in jogador.keys():
			if dados["jogador"].has(chave):
				jogador[chave] = dados["jogador"][chave]
	if dados.has("ranking_local"):
		ranking_local = dados["ranking_local"]
	if typeof(dados.get("config")) == TYPE_DICTIONARY:
		for chave in config.keys():
			if dados["config"].has(chave):
				config[chave] = dados["config"][chave]
	if typeof(dados.get("historico_ids")) == TYPE_ARRAY:
		historico_ids = dados["historico_ids"]


func salvar() -> void:
	var dados := {
		"jogador": jogador,
		"ranking_local": ranking_local,
		"config": config,
		"historico_ids": historico_ids,
	}
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	f.store_string(JSON.stringify(dados, "\t"))
	f.close()


func tem_nome_jogador() -> bool:
	return String(jogador.get("nome", "")) != ""


func definir_nome_jogador(nome: String) -> void:
	jogador["nome"] = nome.strip_edges()
	salvar()


# ==================== Rodada de quiz ====================

func categorias_disponiveis() -> Array:
	return categorias


func nome_exibicao(categoria: String) -> String:
	return String(NOMES_EXIBICAO.get(categoria, categoria))


func sortear_perguntas(categoria: String) -> void:
	categoria_escolhida = categoria
	var pool: Array = []
	if categoria == "" or categoria == "Mix":
		pool = perguntas.duplicate()
	else:
		for p in perguntas:
			if p.get("categoria", "") == categoria:
				pool.append(p)
	pool.shuffle()
	# perguntas que o jogador não viu recentemente vêm primeiro
	var ineditas: Array = []
	var repetidas: Array = []
	for p in pool:
		if historico_ids.has(p.get("id")):
			repetidas.append(p)
		else:
			ineditas.append(p)
	pool = ineditas + repetidas
	var qtd: int = min(PERGUNTAS_POR_RODADA, pool.size())
	perguntas_rodada = []
	for p in pool.slice(0, qtd):
		perguntas_rodada.append(_com_alternativas_embaralhadas(p))
		historico_ids.append(p.get("id"))
	while historico_ids.size() > TAMANHO_HISTORICO:
		historico_ids.pop_front()
	indice_pergunta = 0
	acertos_rodada = 0
	pontos_rodada = 0
	respostas_rodada = []
	conquistas_novas = []


## No JSON a alternativa certa cai quase sempre na mesma letra; sem embaralhar,
## dava para "chutar B" e acertar mais da metade. As letras são refeitas
## depois de embaralhar para continuarem A, B, C, D na ordem da tela.
func _com_alternativas_embaralhadas(pergunta: Dictionary) -> Dictionary:
	var copia: Dictionary = pergunta.duplicate(true)
	var alternativas: Array = copia.get("alternativas", [])
	alternativas.shuffle()
	var letras := ["A", "B", "C", "D", "E", "F"]
	for i in alternativas.size():
		alternativas[i]["letra"] = letras[i]
	copia["alternativas"] = alternativas
	return copia


func pergunta_atual() -> Dictionary:
	if indice_pergunta >= 0 and indice_pergunta < perguntas_rodada.size():
		return perguntas_rodada[indice_pergunta]
	return {}


func total_perguntas_rodada() -> int:
	return perguntas_rodada.size()


func calcular_bonus_tempo(tempo_restante: float) -> int:
	if tempo_restante >= 25.0:
		return 50
	elif tempo_restante >= 20.0:
		return 40
	elif tempo_restante >= 15.0:
		return 30
	elif tempo_restante >= 10.0:
		return 20
	elif tempo_restante >= 5.0:
		return 10
	return 0


## `escolhida` é o texto da alternativa clicada ("" quando o tempo acabou).
func registrar_resposta(correta: bool, tempo_restante: float, escolhida: String = "") -> int:
	var pergunta := pergunta_atual()
	var texto_correta := ""
	for a in pergunta.get("alternativas", []):
		if bool(a.get("correta", false)):
			texto_correta = String(a.get("texto", ""))
	respostas_rodada.append({
		"pergunta": String(pergunta.get("texto", "")),
		"imagem": String(pergunta.get("imagem", "")),
		"escolhida": escolhida,
		"correta": texto_correta,
		"acertou": correta,
	})
	if not correta:
		return 0
	var bonus := calcular_bonus_tempo(tempo_restante)
	var pontos := 100 + bonus
	acertos_rodada += 1
	pontos_rodada += pontos
	return pontos


func avancar_pergunta() -> bool:
	indice_pergunta += 1
	return indice_pergunta < perguntas_rodada.size()


func finalizar_rodada() -> void:
	var antes := _ids_desbloqueados()
	jogador["pontos_totais"] = int(jogador.get("pontos_totais", 0)) + pontos_rodada
	jogador["total_partidas"] = int(jogador.get("total_partidas", 0)) + 1
	_atualizar_streak()
	_atualizar_ranking_local()
	conquistas_novas = []
	for c in conquistas_desbloqueadas():
		if c["desbloqueada"] and not antes.has(c["id"]):
			conquistas_novas.append(c["nome"])
	salvar()


func _ids_desbloqueados() -> Array:
	var ids: Array = []
	for c in conquistas_desbloqueadas():
		if c["desbloqueada"]:
			ids.append(c["id"])
	return ids


# ==================== Streak (dias consecutivos, local) ====================

func _hoje_str() -> String:
	var d := Time.get_date_dict_from_system()
	return "%04d-%02d-%02d" % [d.year, d.month, d.day]


func _dias_entre(data_a: String, data_b: String) -> int:
	# Retorna (data_b - data_a) em dias inteiros. data_a == "" => -1 (sem histórico).
	if data_a == "":
		return -1
	var seg_a := Time.get_unix_time_from_datetime_string(data_a + "T00:00:00")
	var seg_b := Time.get_unix_time_from_datetime_string(data_b + "T00:00:00")
	return int(round((seg_b - seg_a) / 86400.0))


func _atualizar_streak() -> void:
	var hoje := _hoje_str()
	var ultima: String = jogador.get("ultima_jogada", "")
	var diff := _dias_entre(ultima, hoje)
	if diff == 0:
		pass # já jogou hoje: mantém o streak atual
	elif diff == 1:
		jogador["streak_atual"] = int(jogador.get("streak_atual", 0)) + 1
	else:
		jogador["streak_atual"] = 1
	jogador["ultima_jogada"] = hoje
	if int(jogador["streak_atual"]) > int(jogador.get("melhor_streak", 0)):
		jogador["melhor_streak"] = jogador["streak_atual"]


# ==================== Ranking local ====================

func _atualizar_ranking_local() -> void:
	var nome: String = jogador.get("nome", "Jogador")
	var idx := -1
	for i in ranking_local.size():
		if ranking_local[i].get("nome", "") == nome:
			idx = i
			break
	var entrada := {
		"nome": nome,
		"pontos": int(jogador["pontos_totais"]),
		"streak": int(jogador["melhor_streak"]),
		"partidas": int(jogador["total_partidas"]),
	}
	if idx >= 0:
		ranking_local[idx] = entrada
	else:
		ranking_local.append(entrada)
	ranking_local.sort_custom(func(a, b): return int(a["pontos"]) > int(b["pontos"]))


func ranking_ordenado() -> Array:
	return ranking_local


# ==================== Conquistas ====================

func conquistas_desbloqueadas() -> Array:
	var resultado: Array = []
	for c in CONQUISTAS:
		var desbloqueada := false
		match c["id"]:
			"primeira_vitoria":
				desbloqueada = int(jogador.get("total_partidas", 0)) >= 1
			"veterano":
				desbloqueada = int(jogador.get("total_partidas", 0)) >= 10
			"streak_7":
				desbloqueada = int(jogador.get("melhor_streak", 0)) >= 7
			"pontuador":
				desbloqueada = int(jogador.get("pontos_totais", 0)) >= 500
			"mestre":
				desbloqueada = int(jogador.get("pontos_totais", 0)) >= 1000
			"lenda":
				desbloqueada = int(jogador.get("melhor_streak", 0)) >= 30
		var item: Dictionary = (c as Dictionary).duplicate()
		item["desbloqueada"] = desbloqueada
		resultado.append(item)
	return resultado


# ==================== Utilidades de navegação ====================

## Duração do fade entre telas, em segundos. As suítes de teste zeram este
## valor para não precisarem esperar a animação.
var duracao_transicao: float = 0.22

var _cortina: ColorRect
var _em_transicao: bool = false


func _criar_cortina() -> void:
	var camada := CanvasLayer.new()
	camada.name = "CamadaTransicao"
	camada.layer = 128
	add_child(camada)

	_cortina = ColorRect.new()
	_cortina.name = "Cortina"
	_cortina.color = Color(0.02, 0.16, 0.09, 0.0)
	_cortina.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	# só bloqueia clique enquanto a troca acontece; fora disso é invisível
	_cortina.mouse_filter = Control.MOUSE_FILTER_IGNORE
	camada.add_child(_cortina)


## Troca de cena com um fade curto. Sem isso a navegação "pisca" de forma
## abrupta; com isso o jogo parece contínuo.
func ir_para(caminho_cena: String) -> void:
	if _em_transicao:
		return
	_em_transicao = true

	if duracao_transicao > 0.0 and is_instance_valid(_cortina):
		_cortina.mouse_filter = Control.MOUSE_FILTER_STOP
		var fechar := create_tween()
		fechar.tween_property(_cortina, "color:a", 1.0, duracao_transicao)
		await fechar.finished

	var erro := get_tree().change_scene_to_file(caminho_cena)
	if erro != OK:
		push_error("Falha ao trocar para a cena %s: %d" % [caminho_cena, erro])
	await get_tree().process_frame

	if duracao_transicao > 0.0 and is_instance_valid(_cortina):
		var abrir := create_tween()
		abrir.tween_property(_cortina, "color:a", 0.0, duracao_transicao)
		await abrir.finished
		_cortina.mouse_filter = Control.MOUSE_FILTER_IGNORE

	_em_transicao = false


# ==================== Som ====================

const SONS := {
	"clique": preload("res://assets/sons/clique.wav"),
	"acerto": preload("res://assets/sons/acerto.wav"),
	"erro": preload("res://assets/sons/erro.wav"),
	"tique": preload("res://assets/sons/tique.wav"),
	"vitoria": preload("res://assets/sons/vitoria.wav"),
	"conquista": preload("res://assets/sons/conquista.wav"),
}

var _players: Array[AudioStreamPlayer] = []
var _proximo_player: int = 0


func _criar_audio() -> void:
	for i in 4:
		var p := AudioStreamPlayer.new()
		p.name = "Som%d" % i
		add_child(p)
		_players.append(p)
	# todo botão do jogo ganha o som de clique, sem precisar ligar um por um;
	# botões com a meta "sem_clique" (as alternativas do quiz) têm som próprio
	get_tree().node_added.connect(_on_node_added)


func _on_node_added(no: Node) -> void:
	if no is BaseButton and not no.has_meta("sem_clique"):
		(no as BaseButton).pressed.connect(tocar.bind("clique"))


func som_ativado() -> bool:
	return bool(config.get("som", true))


func alternar_som() -> bool:
	config["som"] = not som_ativado()
	salvar()
	return som_ativado()


func tocar(nome: String) -> void:
	if not som_ativado() or not SONS.has(nome) or _players.is_empty():
		return
	var p := _players[_proximo_player]
	_proximo_player = (_proximo_player + 1) % _players.size()
	p.stream = SONS[nome]
	p.volume_db = -6.0 if nome == "tique" else 0.0
	p.play()
