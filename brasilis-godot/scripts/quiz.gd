extends Control
## Mecânica central do jogo: exibe 5 perguntas da rodada sorteada por
## Categorias, com timer de 30s (bônus de pontos por velocidade), feedback
## visual imediato e avanço automático. Ao final, delega a GameData e segue
## para a tela de Resultado.

const TEMPO_TOTAL := 30
const PAUSA_FEEDBACK := 1.6

const COR_CERTO := Color("2EC46B")
const COR_ERRADO := Color("E63946")
const COR_ALERTA := Color("FF6B35")
const AMARELO := Color("FFD400")
const CREME := Color("FFF8E7")
const TEXTO_ESCURO := Color("10281B")

@onready var lbl_numero: Label = %LblNumeroPergunta
@onready var lbl_categoria: Label = %LblCategoriaAtual
@onready var barra_progresso: ProgressBar = %BarraProgresso
@onready var lbl_tempo: Label = %LblTempo
@onready var barra_tempo: ProgressBar = %BarraTempo
@onready var card_pergunta: PanelContainer = $Margem/Caixa/CardPergunta
@onready var lbl_pergunta: Label = %LblPergunta
@onready var imagem_pergunta: TextureRect = %ImagemPergunta
@onready var lbl_acertos: Label = %LblAcertos
@onready var lbl_pontos: Label = %LblPontos
@onready var timer: Timer = %Timer
@onready var botoes_alternativa: Array[Button] = [%AltBtn0, %AltBtn1, %AltBtn2, %AltBtn3]
@onready var textos_alternativa: Array[Label] = [%AltTexto0, %AltTexto1, %AltTexto2, %AltTexto3]
@onready var marcas_alternativa: Array[TextureRect] = [%Marca0, %Marca1, %Marca2, %Marca3]

var tempo_restante: int = TEMPO_TOTAL
var respondida: bool = false
var _pontos_exibidos: int = 0


func _ready() -> void:
	timer.wait_time = 1.0
	timer.one_shot = false
	timer.timeout.connect(_on_timer_tick)
	for i in botoes_alternativa.size():
		botoes_alternativa[i].pressed.connect(_on_alternativa_pressed.bind(i))

	if GameData.total_perguntas_rodada() == 0:
		GameData.ir_para("res://scenes/categorias.tscn")
		return

	_mostrar_pergunta()


# ---------------------------------------------------------------------------
# Estilos de feedback das alternativas
# ---------------------------------------------------------------------------

## Caixa colorida usada no estado "disabled" — é o estado em que os botões
## ficam depois que a pergunta é respondida, então é ali que o feedback aparece.
func _caixa_feedback(fundo: Color, borda: Color) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = fundo
	sb.set_corner_radius_all(20)
	sb.set_border_width_all(3)
	sb.border_color = borda
	sb.content_margin_left = 20
	sb.content_margin_right = 20
	sb.content_margin_top = 18
	sb.content_margin_bottom = 18
	sb.anti_aliasing = true
	return sb


func _limpar_feedback() -> void:
	for i in botoes_alternativa.size():
		var btn := botoes_alternativa[i]
		btn.remove_theme_stylebox_override("disabled")
		btn.rotation = 0.0
		btn.scale = Vector2.ONE
		btn.modulate = Color.WHITE
		marcas_alternativa[i].visible = false


func _pintar_alternativa(indice: int, acertou: bool) -> void:
	var btn := botoes_alternativa[indice]
	var marca := marcas_alternativa[indice]
	if acertou:
		btn.add_theme_stylebox_override("disabled", _caixa_feedback(Color("D8F6E4"), COR_CERTO))
		marca.texture = load("res://assets/icons/certo.svg")
		marca.modulate = COR_CERTO
		Anim.pulsar(btn, 1.04)
	else:
		btn.add_theme_stylebox_override("disabled", _caixa_feedback(Color("FBDDDF"), COR_ERRADO))
		marca.texture = load("res://assets/icons/errado.svg")
		marca.modulate = COR_ERRADO
		Anim.tremer(btn)
	marca.visible = true


# ---------------------------------------------------------------------------
# Fluxo da pergunta
# ---------------------------------------------------------------------------

func _mostrar_pergunta() -> void:
	respondida = false
	var pergunta := GameData.pergunta_atual()
	if pergunta.is_empty():
		_finalizar_quiz()
		return

	_limpar_feedback()
	# o botão clicado na pergunta anterior ficaria com a borda de foco e
	# pareceria uma resposta já marcada
	get_viewport().gui_release_focus()

	lbl_numero.text = "Pergunta %d de %d" % [GameData.indice_pergunta + 1, GameData.total_perguntas_rodada()]
	lbl_categoria.text = GameData.nome_exibicao(String(pergunta.get("categoria", "")))
	barra_progresso.max_value = GameData.total_perguntas_rodada()
	barra_progresso.value = GameData.indice_pergunta + 1
	lbl_pergunta.text = String(pergunta.get("texto", ""))

	var caminho_imagem: String = String(pergunta.get("imagem", ""))
	if caminho_imagem != "" and ResourceLoader.exists(caminho_imagem):
		imagem_pergunta.texture = load(caminho_imagem)
		imagem_pergunta.visible = true
	else:
		imagem_pergunta.texture = null
		imagem_pergunta.visible = false

	var alternativas: Array = pergunta.get("alternativas", [])
	for i in botoes_alternativa.size():
		var btn := botoes_alternativa[i]
		btn.disabled = false
		if i < alternativas.size():
			var a: Dictionary = alternativas[i]
			textos_alternativa[i].text = String(a.get("texto", ""))
			btn.visible = true
		else:
			btn.visible = false

	_atualizar_placar(false)

	# a pergunta e as alternativas entram animadas a cada rodada
	var entrando: Array = [card_pergunta]
	for btn in botoes_alternativa:
		if btn.visible:
			entrando.append(btn)
	Anim.entrada_em_cascata(entrando, 0.05)

	tempo_restante = TEMPO_TOTAL
	_atualizar_tempo_visual()
	timer.start()


func _atualizar_placar(animar: bool = true) -> void:
	lbl_acertos.text = "Acertos: %d" % GameData.acertos_rodada
	if animar and GameData.pontos_rodada != _pontos_exibidos:
		Anim.contar(lbl_pontos, GameData.pontos_rodada, "Pontos: %d", 0.6, _pontos_exibidos)
		Anim.pulsar(lbl_pontos, 1.12)
	else:
		lbl_pontos.text = "Pontos: %d" % GameData.pontos_rodada
	_pontos_exibidos = GameData.pontos_rodada


func _on_timer_tick() -> void:
	tempo_restante -= 1
	_atualizar_tempo_visual()
	if tempo_restante <= 0:
		timer.stop()
		respondida = true
		_travar_botoes()
		GameData.registrar_resposta(false, 0.0, "")
		GameData.tocar("erro")
		_marcar_correta()
		await get_tree().create_timer(PAUSA_FEEDBACK).timeout
		_ir_para_proxima()


func _atualizar_tempo_visual() -> void:
	lbl_tempo.text = str(max(tempo_restante, 0))
	barra_tempo.max_value = TEMPO_TOTAL
	barra_tempo.value = max(tempo_restante, 0)

	if tempo_restante <= 5:
		barra_tempo.modulate = COR_ERRADO
		lbl_tempo.add_theme_color_override("font_color", COR_ERRADO)
	elif tempo_restante <= 10:
		barra_tempo.modulate = COR_ALERTA
		lbl_tempo.add_theme_color_override("font_color", COR_ALERTA)
	else:
		barra_tempo.modulate = Color.WHITE
		lbl_tempo.add_theme_color_override("font_color", AMARELO)

	# batida do relógio nos últimos 10 segundos
	if tempo_restante <= 10 and tempo_restante > 0 and not respondida:
		Anim.bater(lbl_tempo, 1.18)
		if tempo_restante <= 5:
			GameData.tocar("tique")


func _on_alternativa_pressed(indice: int) -> void:
	if respondida:
		return
	respondida = true
	timer.stop()
	_travar_botoes()

	var pergunta := GameData.pergunta_atual()
	var alternativas: Array = pergunta.get("alternativas", [])
	var escolhida: Dictionary = alternativas[indice]
	var correta := bool(escolhida.get("correta", false))

	GameData.registrar_resposta(correta, float(tempo_restante), String(escolhida.get("texto", "")))
	GameData.tocar("acerto" if correta else "erro")

	_pintar_alternativa(indice, correta)
	if not correta:
		_marcar_correta()
	_atualizar_placar()

	await get_tree().create_timer(PAUSA_FEEDBACK).timeout
	_ir_para_proxima()


func _marcar_correta() -> void:
	var pergunta := GameData.pergunta_atual()
	var alternativas: Array = pergunta.get("alternativas", [])
	for i in alternativas.size():
		if bool(alternativas[i].get("correta", false)):
			_pintar_alternativa(i, true)


func _travar_botoes() -> void:
	for btn in botoes_alternativa:
		btn.disabled = true


func _ir_para_proxima() -> void:
	if not is_inside_tree():
		return
	if GameData.avancar_pergunta():
		_mostrar_pergunta()
	else:
		_finalizar_quiz()


func _finalizar_quiz() -> void:
	timer.stop()
	GameData.finalizar_rodada()
	GameData.ir_para("res://scenes/resultado.tscn")
