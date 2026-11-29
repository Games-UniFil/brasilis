extends Control
## Tela de seleção de categoria — monta os cards a partir de GameData.categorias
## e inicia uma rodada de quiz (5 perguntas) ao escolher.

const CREME := Color("FFF8E7")
const TEXTO_ESCURO := Color("10281B")

@onready var btn_voltar: Button = %BtnVoltar
@onready var categorias_container: Container = %CategoriasContainer
@onready var btn_mix: Button = %BtnMix
@onready var lbl_titulo: Label = %LblTituloTela
@onready var lbl_subtitulo: Label = %LblSubtitulo


func _ready() -> void:
	btn_voltar.pressed.connect(func(): GameData.ir_para("res://scenes/home.tscn"))
	btn_mix.pressed.connect(func(): _iniciar_quiz("Mix"))
	_montar_categorias()

	var entrando: Array = [lbl_titulo, lbl_subtitulo]
	entrando.append_array(categorias_container.get_children())
	entrando.append(btn_mix)
	Anim.entrada_em_cascata(entrando, 0.06)


func _montar_categorias() -> void:
	for filho in categorias_container.get_children():
		filho.queue_free()

	for cat in GameData.categorias_disponiveis():
		categorias_container.add_child(_criar_card(cat))


## Card de categoria: distintivo colorido com o ícone + nome + descrição.
## Todos os filhos do botão precisam ser MOUSE_FILTER_IGNORE, senão engolem
## o clique destinado ao próprio botão (ver seção 8 do README).
func _criar_card(cat: Dictionary) -> Button:
	var nome := String(cat.get("nome", ""))
	var cor := Color(String(cat.get("cor", "#FFD400")))

	var btn := Button.new()
	btn.theme_type_variation = &"BotaoCard"
	btn.custom_minimum_size = Vector2(0, 104)
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn.pressed.connect(_iniciar_quiz.bind(nome))

	var conteudo := MarginContainer.new()
	conteudo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	conteudo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	conteudo.add_theme_constant_override("margin_left", 18)
	conteudo.add_theme_constant_override("margin_right", 20)
	conteudo.add_theme_constant_override("margin_top", 12)
	conteudo.add_theme_constant_override("margin_bottom", 12)
	btn.add_child(conteudo)

	var linha := HBoxContainer.new()
	linha.add_theme_constant_override("separation", 16)
	linha.mouse_filter = Control.MOUSE_FILTER_IGNORE
	conteudo.add_child(linha)

	# distintivo circular na cor da categoria
	var selo := PanelContainer.new()
	selo.theme_type_variation = &"Badge"
	selo.custom_minimum_size = Vector2(64, 64)
	selo.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	selo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = cor
	estilo.set_corner_radius_all(999)
	estilo.anti_aliasing = true
	selo.add_theme_stylebox_override("panel", estilo)
	selo.add_child(Icones.criar(Icones.de_categoria(nome), 36, TEXTO_ESCURO))
	linha.add_child(selo)

	var textos := VBoxContainer.new()
	textos.add_theme_constant_override("separation", 2)
	textos.alignment = BoxContainer.ALIGNMENT_CENTER
	textos.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	textos.mouse_filter = Control.MOUSE_FILTER_IGNORE
	linha.add_child(textos)

	var lbl_nome := Label.new()
	lbl_nome.text = GameData.nome_exibicao(nome)
	lbl_nome.theme_type_variation = &"TituloCard"
	lbl_nome.mouse_filter = Control.MOUSE_FILTER_IGNORE
	textos.add_child(lbl_nome)

	var lbl_desc := Label.new()
	lbl_desc.text = "%s · %d perguntas" % [String(cat.get("descricao", "")), _contar_perguntas(nome)]
	lbl_desc.theme_type_variation = &"LegendaEscura"
	lbl_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl_desc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	textos.add_child(lbl_desc)

	return btn


func _iniciar_quiz(categoria: String) -> void:
	GameData.sortear_perguntas(categoria)
	GameData.ir_para("res://scenes/quiz.tscn")


func _contar_perguntas(categoria: String) -> int:
	var n := 0
	for p in GameData.perguntas:
		if p.get("categoria", "") == categoria:
			n += 1
	return n
