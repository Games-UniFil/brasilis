extends Control
## Ranking local — melhores pontuações salvas no dispositivo (user://),
## sem servidor nem conta online.

const OURO := Color("FFD400")
const PRATA := Color("C9D1D9")
const BRONZE := Color("CD7F32")
const LARANJA := Color("FF6B35")
const TEXTO_ESCURO := Color("10281B")
const VERDE := Color("0B7A3E")

@onready var btn_voltar: Button = %BtnVoltar
@onready var lista_container: Container = %ListaContainer
@onready var lbl_vazio: Label = %LblVazio


func _ready() -> void:
	btn_voltar.pressed.connect(func(): GameData.ir_para("res://scenes/home.tscn"))
	_montar_ranking()
	Anim.entrada_em_cascata(lista_container.get_children(), 0.05)


func _montar_ranking() -> void:
	for filho in lista_container.get_children():
		filho.queue_free()

	var ranking := GameData.ranking_ordenado()
	lbl_vazio.visible = ranking.is_empty()

	for i in ranking.size():
		lista_container.add_child(_criar_linha(i, ranking[i]))


## Uma linha do ranking: posição (medalha nos 3 primeiros), nome, pontos e streak.
func _criar_linha(posicao: int, item: Dictionary) -> PanelContainer:
	var card := PanelContainer.new()
	card.theme_type_variation = &"CardClaro"
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var linha := HBoxContainer.new()
	linha.add_theme_constant_override("separation", 14)
	linha.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(linha)

	linha.add_child(_selo_posicao(posicao))

	var textos := VBoxContainer.new()
	textos.add_theme_constant_override("separation", 0)
	textos.alignment = BoxContainer.ALIGNMENT_CENTER
	textos.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	textos.mouse_filter = Control.MOUSE_FILTER_IGNORE
	linha.add_child(textos)

	var lbl_nome := Label.new()
	lbl_nome.text = String(item.get("nome", "Jogador"))
	lbl_nome.theme_type_variation = &"TituloCard"
	lbl_nome.mouse_filter = Control.MOUSE_FILTER_IGNORE
	textos.add_child(lbl_nome)

	var partidas := int(item.get("partidas", 0))
	var lbl_sub := Label.new()
	lbl_sub.text = "%d %s" % [partidas, "partida" if partidas == 1 else "partidas"]
	lbl_sub.theme_type_variation = &"LegendaEscura"
	lbl_sub.mouse_filter = Control.MOUSE_FILTER_IGNORE
	textos.add_child(lbl_sub)

	# streak
	var caixa_streak := HBoxContainer.new()
	caixa_streak.add_theme_constant_override("separation", 4)
	caixa_streak.alignment = BoxContainer.ALIGNMENT_CENTER
	caixa_streak.mouse_filter = Control.MOUSE_FILTER_IGNORE
	caixa_streak.add_child(Icones.criar("chama", 22, LARANJA))
	var lbl_streak := Label.new()
	lbl_streak.text = str(int(item.get("streak", 0)))
	lbl_streak.theme_type_variation = &"LegendaEscura"
	lbl_streak.mouse_filter = Control.MOUSE_FILTER_IGNORE
	caixa_streak.add_child(lbl_streak)
	linha.add_child(caixa_streak)

	# pontos
	var lbl_pontos := Label.new()
	lbl_pontos.text = "%d pts" % int(item.get("pontos", 0))
	lbl_pontos.theme_type_variation = &"TituloCard"
	lbl_pontos.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	lbl_pontos.custom_minimum_size = Vector2(112, 0)
	lbl_pontos.mouse_filter = Control.MOUSE_FILTER_IGNORE
	linha.add_child(lbl_pontos)

	return card


## Medalha colorida nos três primeiros; número simples do quarto em diante.
func _selo_posicao(posicao: int) -> Control:
	var selo := PanelContainer.new()
	selo.custom_minimum_size = Vector2(52, 52)
	selo.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	selo.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var cores := [OURO, PRATA, BRONZE]
	var estilo := StyleBoxFlat.new()
	estilo.set_corner_radius_all(999)
	estilo.anti_aliasing = true
	estilo.bg_color = cores[posicao] if posicao < 3 else VERDE
	selo.add_theme_stylebox_override("panel", estilo)

	if posicao < 3:
		selo.add_child(Icones.criar("medalha", 30, TEXTO_ESCURO))
	else:
		var lbl := Label.new()
		lbl.text = "%d" % (posicao + 1)
		lbl.theme_type_variation = &"BadgeTexto"
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		selo.add_child(lbl)

	return selo
