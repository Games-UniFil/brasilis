extends Control
## Tela de Perfil — estatísticas do jogador e conquistas, tudo lido do
## save local (GameData.jogador).

const AMARELO := Color("FFD400")
const AZUL := Color("002776")
const TEXTO_ESCURO := Color("10281B")

@onready var btn_voltar: Button = %BtnVoltar
@onready var lbl_nome: Label = %LblNome
@onready var lbl_pontos: Label = %LblPontos
@onready var lbl_streak: Label = %LblStreak
@onready var lbl_partidas: Label = %LblPartidas
@onready var lbl_melhor_streak: Label = %LblMelhorStreak
@onready var conquistas_container: Container = %ConquistasContainer
@onready var avatar: PanelContainer = %Avatar


func _ready() -> void:
	btn_voltar.pressed.connect(func(): GameData.ir_para("res://scenes/home.tscn"))
	_carregar_dados()
	_montar_conquistas()

	Anim.entrada(avatar)
	Anim.entrada(lbl_nome, 0.05)
	Anim.entrada_em_cascata(conquistas_container.get_children(), 0.04, 0.18)


func _carregar_dados() -> void:
	var j := GameData.jogador
	lbl_nome.text = String(j.get("nome", "Jogador"))
	# os números sobem contando, dá vida à tela de estatísticas
	Anim.contar(lbl_pontos, int(j.get("pontos_totais", 0)), "%d", 0.8)
	Anim.contar(lbl_streak, int(j.get("streak_atual", 0)), "%d", 0.6)
	Anim.contar(lbl_partidas, int(j.get("total_partidas", 0)), "%d", 0.6)
	Anim.contar(lbl_melhor_streak, int(j.get("melhor_streak", 0)), "%d", 0.6)


func _montar_conquistas() -> void:
	for filho in conquistas_container.get_children():
		filho.queue_free()

	for c in GameData.conquistas_desbloqueadas():
		conquistas_container.add_child(_criar_conquista(c))


## Cartão de conquista: medalha dourada quando desbloqueada, cadeado quando não.
func _criar_conquista(c: Dictionary) -> PanelContainer:
	var desbloqueada := bool(c.get("desbloqueada", false))

	var card := PanelContainer.new()
	card.theme_type_variation = &"CardEscuro"
	card.custom_minimum_size = Vector2(0, 150)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var caixa := VBoxContainer.new()
	caixa.add_theme_constant_override("separation", 6)
	caixa.alignment = BoxContainer.ALIGNMENT_CENTER
	caixa.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(caixa)

	# selo circular com o ícone da conquista
	var linha := HBoxContainer.new()
	linha.alignment = BoxContainer.ALIGNMENT_CENTER
	linha.mouse_filter = Control.MOUSE_FILTER_IGNORE
	caixa.add_child(linha)

	var selo := PanelContainer.new()
	selo.custom_minimum_size = Vector2(58, 58)
	selo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var estilo := StyleBoxFlat.new()
	estilo.set_corner_radius_all(999)
	estilo.anti_aliasing = true
	estilo.bg_color = AMARELO if desbloqueada else Color(1, 1, 1, 0.12)
	selo.add_theme_stylebox_override("panel", estilo)
	var nome_icone: String = (Icones.de_conquista(String(c.get("id", ""))) if desbloqueada else "cadeado")
	selo.add_child(Icones.criar(nome_icone, 32, AZUL if desbloqueada else Color(1, 1, 1, 0.55)))
	linha.add_child(selo)

	var lbl_nome := Label.new()
	lbl_nome.text = String(c.get("nome", ""))
	lbl_nome.theme_type_variation = &"Placar"
	lbl_nome.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_nome.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl_nome.mouse_filter = Control.MOUSE_FILTER_IGNORE
	caixa.add_child(lbl_nome)

	var lbl_desc := Label.new()
	lbl_desc.text = String(c.get("descricao", ""))
	lbl_desc.theme_type_variation = &"Legenda"
	lbl_desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl_desc.add_theme_font_size_override("font_size", 13)
	lbl_desc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	caixa.add_child(lbl_desc)

	card.modulate = Color(1, 1, 1, 1.0 if desbloqueada else 0.55)
	return card
