extends Control
## Tela de resultado — resumo da rodada (acertos, pontos, aproveitamento) e
## navegação para jogar novamente, ver ranking ou voltar à Home.

const AZUL := Color("002776")

@onready var selo: PanelContainer = %SeloResultado
@onready var icone_resultado: TextureRect = %IconeResultado
@onready var lbl_titulo: Label = %LblTitulo
@onready var lbl_acertos: Label = %LblAcertos
@onready var lbl_pontos: Label = %LblPontos
@onready var lbl_porcentagem: Label = %LblPorcentagem
@onready var lbl_mensagem: Label = %LblMensagem
@onready var btn_jogar_novamente: Button = %BtnJogarNovamente
@onready var btn_ver_ranking: Button = %BtnVerRanking
@onready var btn_voltar_home: Button = %BtnVoltarHome
@onready var btn_revisar: Button = %BtnRevisar
@onready var painel_revisao: Control = %PainelRevisao
@onready var lista_revisao: VBoxContainer = %ListaRevisao
@onready var chip_conquista: PanelContainer = %ChipConquista
@onready var lbl_conquista: Label = %LblConquistaNova

const CREME := Color("FFF8E7")
const TEXTO_ESCURO := Color("10281B")
const COR_CERTO := Color("2EC46B")
const COR_ERRADO := Color("E63946")


func _ready() -> void:
	var acertos := GameData.acertos_rodada
	var total := GameData.total_perguntas_rodada()
	var pontos := GameData.pontos_rodada
	var porcentagem := 0
	if total > 0:
		porcentagem = int(round(float(acertos) / float(total) * 100.0))

	lbl_acertos.text = "%d / %d" % [acertos, total]
	lbl_pontos.text = "0"
	lbl_porcentagem.text = "0%"

	if porcentagem >= 80:
		icone_resultado.texture = Icones.textura("trofeu")
		lbl_titulo.text = "Excelente!"
		lbl_mensagem.text = "Você mandou muito bem. Continue assim!"
	elif porcentagem >= 60:
		icone_resultado.texture = Icones.textura("estrela")
		lbl_titulo.text = "Muito bom!"
		lbl_mensagem.text = "Bom trabalho! Continue praticando."
	else:
		icone_resultado.texture = Icones.textura("alvo")
		lbl_titulo.text = "Continue tentando!"
		lbl_mensagem.text = "Não desista — a prática leva à perfeição."
	icone_resultado.modulate = AZUL

	btn_jogar_novamente.pressed.connect(func(): GameData.ir_para("res://scenes/categorias.tscn"))
	btn_ver_ranking.pressed.connect(func(): GameData.ir_para("res://scenes/ranking.tscn"))
	btn_voltar_home.pressed.connect(func(): GameData.ir_para("res://scenes/home.tscn"))
	btn_revisar.pressed.connect(_abrir_revisao)
	%BtnFecharRevisao.pressed.connect(func(): painel_revisao.visible = false)
	btn_revisar.visible = not GameData.respostas_rodada.is_empty()
	_montar_revisao()

	if not GameData.conquistas_novas.is_empty():
		var nomes: Array = GameData.conquistas_novas
		lbl_conquista.text = ("Nova conquista: %s!" if nomes.size() == 1 else "Novas conquistas: %s!") \
			% ", ".join(PackedStringArray(nomes))
		chip_conquista.visible = true

	_animar_entrada(pontos, porcentagem)


## A pontuação sobe contando — é o momento de recompensa da rodada.
func _animar_entrada(pontos: int, porcentagem: int) -> void:
	Anim.entrada_em_cascata(
		[selo, lbl_titulo, lbl_mensagem, lbl_pontos, lbl_acertos, lbl_porcentagem,
		btn_jogar_novamente, btn_revisar, btn_ver_ranking.get_parent()], 0.06)

	await get_tree().create_timer(0.35).timeout
	if not is_inside_tree():
		return
	Anim.pulsar(selo, 1.12, 0.22)
	if not GameData.conquistas_novas.is_empty():
		GameData.tocar("conquista")
		Anim.pulsar(chip_conquista, 1.15, 0.25)
	elif porcentagem >= 60:
		GameData.tocar("vitoria")
	Anim.contar(lbl_pontos, pontos, "%d", 0.9)
	Anim.contar(lbl_porcentagem, porcentagem, "%d%%", 0.9)


func _abrir_revisao() -> void:
	painel_revisao.visible = true
	Anim.entrada(painel_revisao.get_node("MargemModal/Cartao"))


## Um cartão por pergunta: enunciado, a resposta dada (vermelha se errada) e a
## certa. É o momento em que o erro vira aprendizado.
func _montar_revisao() -> void:
	for filho in lista_revisao.get_children():
		filho.queue_free()
	var n := 0
	for r in GameData.respostas_rodada:
		n += 1
		var card := PanelContainer.new()
		var estilo := StyleBoxFlat.new()
		estilo.bg_color = Color("FFFFFF")
		estilo.set_corner_radius_all(18)
		estilo.set_border_width_all(2)
		estilo.border_color = COR_CERTO if r["acertou"] else COR_ERRADO
		estilo.content_margin_left = 16
		estilo.content_margin_right = 16
		estilo.content_margin_top = 12
		estilo.content_margin_bottom = 12
		estilo.anti_aliasing = true
		card.add_theme_stylebox_override("panel", estilo)
		card.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lista_revisao.add_child(card)

		var caixa := VBoxContainer.new()
		caixa.add_theme_constant_override("separation", 6)
		caixa.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(caixa)

		var cab := HBoxContainer.new()
		cab.add_theme_constant_override("separation", 10)
		cab.mouse_filter = Control.MOUSE_FILTER_IGNORE
		caixa.add_child(cab)
		cab.add_child(Icones.criar("certo" if r["acertou"] else "errado", 26,
			COR_CERTO if r["acertou"] else COR_ERRADO))
		cab.add_child(_texto("%d. %s" % [n, r["pergunta"]], 18, TEXTO_ESCURO, true))

		var imagem: String = String(r.get("imagem", ""))
		if imagem != "" and ResourceLoader.exists(imagem):
			var foto := TextureRect.new()
			foto.texture = load(imagem)
			foto.custom_minimum_size = Vector2(0, 110)
			foto.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			foto.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			foto.mouse_filter = Control.MOUSE_FILTER_IGNORE
			caixa.add_child(foto)

		if r["acertou"]:
			caixa.add_child(_texto("Você acertou: %s" % r["correta"], 17, Color("1E8A4C")))
		else:
			var dada: String = r["escolhida"] if r["escolhida"] != "" else "tempo esgotado"
			caixa.add_child(_texto("Sua resposta: %s" % dada, 17, Color("B3262F")))
			caixa.add_child(_texto("Resposta certa: %s" % r["correta"], 17, Color("1E8A4C")))


func _texto(t: String, tamanho: int, cor: Color, expandir: bool = false) -> Label:
	var l := Label.new()
	l.text = t
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", tamanho)
	l.add_theme_color_override("font_color", cor)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if expandir:
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	else:
		l.custom_minimum_size = Vector2(1, 0)
	return l
