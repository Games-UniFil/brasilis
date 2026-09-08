extends SceneTree
## Gerador do tema global (theme/brasilis.tres) — ferramenta de dev.
##
##   godot --headless --path . --script tools/build_theme.gd
##
## Toda a identidade visual do jogo (paleta, tipografia, cantos, sombras e
## estados de botão) mora aqui. Mexeu aqui, mudou o jogo inteiro — as cenas
## não repetem cor nem tamanho de fonte.
##
## Direção visual: "festivo brasileiro" — verde saturado de fundo, amarelo
## bandeira como cor de ação, azul profundo para texto sobre amarelo, laranja
## e vermelho para calor e alerta, creme para as superfícies de leitura.

# --- Paleta -----------------------------------------------------------------
const VERDE_ESCURO := Color("053A20")
const VERDE := Color("0B7A3E")
const VERDE_CLARO := Color("12A254")
const AMARELO := Color("FFD400")
const AMARELO_ESCURO := Color("E0B500")
const AZUL := Color("002776")
const LARANJA := Color("FF6B35")
const VERMELHO := Color("E63946")
const CREME := Color("FFF8E7")
const TEXTO_ESCURO := Color("10281B")

const FONTE_TITULO := "res://assets/fonts/Baloo2-ExtraBold.woff2"
const FONTE_TITULO_MEDIO := "res://assets/fonts/Baloo2-Bold.woff2"
const FONTE_CORPO := "res://assets/fonts/Nunito-Regular.woff2"
const FONTE_CORPO_FORTE := "res://assets/fonts/Nunito-Bold.woff2"

const DESTINO := "res://theme/brasilis.tres"

var f_titulo: Font
var f_titulo_medio: Font
var f_corpo: Font
var f_corpo_forte: Font


func _initialize() -> void:
	print("== Gerando tema do Desafio Brasilis ==")
	f_titulo = load(FONTE_TITULO)
	f_titulo_medio = load(FONTE_TITULO_MEDIO)
	f_corpo = load(FONTE_CORPO)
	f_corpo_forte = load(FONTE_CORPO_FORTE)
	if f_titulo == null or f_corpo == null:
		push_error("Fontes não carregaram — rode o import antes.")
		quit(1)
		return

	var tema := Theme.new()
	tema.default_font = f_corpo
	tema.default_font_size = 18

	_botao_base(tema)
	_botao_primario(tema)
	_botao_card(tema)
	_botao_fantasma(tema)
	_botao_circular(tema)
	_labels(tema)
	_paineis(tema)
	_entrada_texto(tema)
	_barra_progresso(tema)

	DirAccess.make_dir_recursive_absolute("res://theme")
	var erro := ResourceSaver.save(tema, DESTINO)
	if erro != OK:
		push_error("Erro ao salvar tema: %d" % erro)
		quit(1)
		return
	print("  ✔ %s" % DESTINO)
	print("== Concluído ==")
	quit()


# --- Helpers ----------------------------------------------------------------

func _caixa(cor: Color, raio: int = 20) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = cor
	sb.set_corner_radius_all(raio)
	sb.anti_aliasing = true
	return sb


func _margens(sb: StyleBoxFlat, h: int, v: int) -> StyleBoxFlat:
	sb.content_margin_left = h
	sb.content_margin_right = h
	sb.content_margin_top = v
	sb.content_margin_bottom = v
	return sb


func _sombra(sb: StyleBoxFlat, tamanho: int, deslocamento: int, alpha: float = 0.28) -> StyleBoxFlat:
	sb.shadow_color = Color(0, 0, 0, alpha)
	sb.shadow_size = tamanho
	sb.shadow_offset = Vector2(0, deslocamento)
	return sb


func _borda(sb: StyleBoxFlat, largura: int, cor: Color) -> StyleBoxFlat:
	sb.set_border_width_all(largura)
	sb.border_color = cor
	return sb


## Registra os 5 estados de um tipo de botão de uma vez.
func _estados_botao(tema: Theme, tipo: String, normal: StyleBoxFlat, hover: StyleBoxFlat,
		pressed: StyleBoxFlat, desabilitado: StyleBoxFlat) -> void:
	tema.set_stylebox("normal", tipo, normal)
	tema.set_stylebox("hover", tipo, hover)
	tema.set_stylebox("pressed", tipo, pressed)
	tema.set_stylebox("disabled", tipo, desabilitado)
	# foco: mesma caixa do normal com contorno amarelo, para navegação por teclado
	var foco := normal.duplicate() as StyleBoxFlat
	_borda(foco, 3, AMARELO)
	tema.set_stylebox("focus", tipo, foco)


# --- Botões -----------------------------------------------------------------

## Botão padrão: superfície verde clara sobre o fundo, texto creme.
func _botao_base(tema: Theme) -> void:
	var normal := _margens(_caixa(VERDE_CLARO.darkened(0.18), 22), 24, 18)
	_borda(normal, 2, CREME * Color(1, 1, 1, 0.18))
	_sombra(normal, 6, 4, 0.25)

	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = VERDE_CLARO

	var pressed := normal.duplicate() as StyleBoxFlat
	pressed.bg_color = VERDE_CLARO.darkened(0.34)
	pressed.shadow_size = 0
	pressed.content_margin_top = 20
	pressed.content_margin_bottom = 16

	var desab := normal.duplicate() as StyleBoxFlat
	desab.bg_color = Color(1, 1, 1, 0.08)
	desab.shadow_size = 0

	_estados_botao(tema, "Button", normal, hover, pressed, desab)
	tema.set_font("font", "Button", f_corpo_forte)
	tema.set_font_size("font_size", "Button", 20)
	tema.set_color("font_color", "Button", CREME)
	tema.set_color("font_hover_color", "Button", Color.WHITE)
	tema.set_color("font_pressed_color", "Button", CREME)
	tema.set_color("font_disabled_color", "Button", Color(1, 1, 1, 0.35))
	tema.set_constant("h_separation", "Button", 14)


## Ação principal (JOGAR, Começar, Jogar de novo): amarelo bandeira.
func _botao_primario(tema: Theme) -> void:
	tema.set_type_variation("BotaoPrimario", "Button")
	var normal := _margens(_caixa(AMARELO, 28), 28, 22)
	_sombra(normal, 10, 6, 0.32)

	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = AMARELO.lightened(0.14)

	var pressed := normal.duplicate() as StyleBoxFlat
	pressed.bg_color = AMARELO_ESCURO
	pressed.shadow_size = 2
	pressed.shadow_offset = Vector2(0, 2)
	pressed.content_margin_top = 24
	pressed.content_margin_bottom = 20

	var desab := normal.duplicate() as StyleBoxFlat
	desab.bg_color = AMARELO.darkened(0.5)
	desab.shadow_size = 0

	_estados_botao(tema, "BotaoPrimario", normal, hover, pressed, desab)
	tema.set_font("font", "BotaoPrimario", f_titulo_medio)
	tema.set_font_size("font_size", "BotaoPrimario", 26)
	tema.set_color("font_color", "BotaoPrimario", AZUL)
	tema.set_color("font_hover_color", "BotaoPrimario", AZUL)
	tema.set_color("font_pressed_color", "BotaoPrimario", AZUL)
	tema.set_constant("h_separation", "BotaoPrimario", 14)


## Card clicável (alternativas do quiz, categorias): superfície creme.
func _botao_card(tema: Theme) -> void:
	tema.set_type_variation("BotaoCard", "Button")
	var normal := _margens(_caixa(CREME, 20), 20, 18)
	_sombra(normal, 6, 4, 0.22)

	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = Color.WHITE
	_borda(hover, 3, AMARELO)

	var pressed := normal.duplicate() as StyleBoxFlat
	pressed.bg_color = CREME.darkened(0.1)
	pressed.shadow_size = 0

	var desab := normal.duplicate() as StyleBoxFlat
	desab.bg_color = Color("EFE9D8")
	desab.shadow_size = 0

	_estados_botao(tema, "BotaoCard", normal, hover, pressed, desab)
	tema.set_font("font", "BotaoCard", f_corpo_forte)
	tema.set_font_size("font_size", "BotaoCard", 19)
	tema.set_color("font_color", "BotaoCard", TEXTO_ESCURO)
	tema.set_color("font_hover_color", "BotaoCard", TEXTO_ESCURO)
	tema.set_color("font_pressed_color", "BotaoCard", TEXTO_ESCURO)
	tema.set_color("font_disabled_color", "BotaoCard", Color(TEXTO_ESCURO, 0.42))
	tema.set_constant("h_separation", "BotaoCard", 16)


## Secundário discreto (Voltar): contorno, sem preenchimento.
func _botao_fantasma(tema: Theme) -> void:
	tema.set_type_variation("BotaoFantasma", "Button")
	var normal := _margens(_caixa(Color(1, 1, 1, 0.1), 22), 18, 12)
	_borda(normal, 2, CREME * Color(1, 1, 1, 0.45))

	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = Color(1, 1, 1, 0.22)
	_borda(hover, 2, CREME)

	var pressed := normal.duplicate() as StyleBoxFlat
	pressed.bg_color = Color(0, 0, 0, 0.18)

	_estados_botao(tema, "BotaoFantasma", normal, hover, pressed, normal.duplicate() as StyleBoxFlat)
	tema.set_font("font", "BotaoFantasma", f_corpo_forte)
	tema.set_font_size("font_size", "BotaoFantasma", 17)
	tema.set_color("font_color", "BotaoFantasma", CREME)
	tema.set_color("font_hover_color", "BotaoFantasma", Color.WHITE)
	tema.set_constant("h_separation", "BotaoFantasma", 10)


## Botão só de ícone, redondo.
func _botao_circular(tema: Theme) -> void:
	tema.set_type_variation("BotaoCircular", "Button")
	var normal := _margens(_caixa(Color(1, 1, 1, 0.12), 999), 14, 14)
	_borda(normal, 2, CREME * Color(1, 1, 1, 0.4))
	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = Color(1, 1, 1, 0.24)
	var pressed := normal.duplicate() as StyleBoxFlat
	pressed.bg_color = Color(0, 0, 0, 0.2)
	_estados_botao(tema, "BotaoCircular", normal, hover, pressed, normal.duplicate() as StyleBoxFlat)


# --- Textos -----------------------------------------------------------------

func _variacao_label(tema: Theme, nome: String, fonte: Font, tamanho: int, cor: Color) -> void:
	tema.set_type_variation(nome, "Label")
	tema.set_font("font", nome, fonte)
	tema.set_font_size("font_size", nome, tamanho)
	tema.set_color("font_color", nome, cor)


func _labels(tema: Theme) -> void:
	tema.set_font("font", "Label", f_corpo)
	tema.set_font_size("font_size", "Label", 18)
	tema.set_color("font_color", "Label", CREME)

	_variacao_label(tema, "TituloJogo", f_titulo, 58, AMARELO)
	_variacao_label(tema, "TituloTela", f_titulo, 38, CREME)
	_variacao_label(tema, "TituloCard", f_titulo_medio, 24, TEXTO_ESCURO)
	_variacao_label(tema, "Subtitulo", f_corpo, 17, CREME * Color(1, 1, 1, 0.82))
	_variacao_label(tema, "Pergunta", f_corpo_forte, 23, TEXTO_ESCURO)
	_variacao_label(tema, "NumeroGrande", f_titulo, 76, AMARELO)
	_variacao_label(tema, "NumeroMedio", f_titulo_medio, 34, CREME)
	_variacao_label(tema, "Chip", f_corpo_forte, 17, TEXTO_ESCURO)
	_variacao_label(tema, "Legenda", f_corpo, 15, CREME * Color(1, 1, 1, 0.7))
	_variacao_label(tema, "LegendaEscura", f_corpo, 15, TEXTO_ESCURO * Color(1, 1, 1, 0.75))
	_variacao_label(tema, "BadgeTexto", f_titulo_medio, 22, CREME)
	_variacao_label(tema, "BadgeTextoEscuro", f_titulo_medio, 22, AZUL)
	_variacao_label(tema, "Placar", f_titulo_medio, 20, CREME)


# --- Superfícies ------------------------------------------------------------

func _painel(tema: Theme, nome: String, sb: StyleBoxFlat) -> void:
	tema.set_type_variation(nome, "PanelContainer")
	tema.set_stylebox("panel", nome, sb)


func _paineis(tema: Theme) -> void:
	var base := _margens(_caixa(Color(0, 0, 0, 0.22), 24), 20, 18)
	tema.set_stylebox("panel", "PanelContainer", base)

	# card claro de leitura (pergunta, itens de lista)
	var card := _margens(_caixa(CREME, 24), 24, 22)
	_sombra(card, 10, 6, 0.28)
	_painel(tema, "CardClaro", card)

	# bloco escuro translúcido sobre o fundo verde
	var escuro := _margens(_caixa(Color(0, 0, 0, 0.26), 24), 22, 20)
	_borda(escuro, 2, Color(1, 1, 1, 0.12))
	_painel(tema, "CardEscuro", escuro)

	# pílula amarela (streak, categoria atual)
	var chip := _margens(_caixa(AMARELO, 999), 18, 10)
	_sombra(chip, 6, 3, 0.25)
	_painel(tema, "Chip", chip)

	# pílula translúcida
	var chip_claro := _margens(_caixa(Color(0, 0, 0, 0.3), 999), 18, 10)
	_borda(chip_claro, 2, Color(1, 1, 1, 0.18))
	_painel(tema, "ChipEscuro", chip_claro)

	# fundo de diálogo modal
	var modal := _margens(_caixa(CREME, 28), 28, 26)
	_sombra(modal, 22, 10, 0.45)
	_painel(tema, "Modal", modal)

	# distintivo circular: letra da alternativa, avatar do perfil, medalhas
	var badge := _margens(_caixa(VERDE, 999), 0, 0)
	_painel(tema, "Badge", badge)

	var badge_amarelo := _margens(_caixa(AMARELO, 999), 0, 0)
	_painel(tema, "BadgeAmarelo", badge_amarelo)


func _entrada_texto(tema: Theme) -> void:
	var normal := _margens(_caixa(Color.WHITE, 18), 20, 16)
	_borda(normal, 2, TEXTO_ESCURO * Color(1, 1, 1, 0.18))
	var foco := normal.duplicate() as StyleBoxFlat
	_borda(foco, 3, VERDE_CLARO)
	tema.set_stylebox("normal", "LineEdit", normal)
	tema.set_stylebox("focus", "LineEdit", foco)
	tema.set_font("font", "LineEdit", f_corpo_forte)
	tema.set_font_size("font_size", "LineEdit", 20)
	tema.set_color("font_color", "LineEdit", TEXTO_ESCURO)
	tema.set_color("font_placeholder_color", "LineEdit", TEXTO_ESCURO * Color(1, 1, 1, 0.45))
	tema.set_color("caret_color", "LineEdit", VERDE)


func _barra_progresso(tema: Theme) -> void:
	var fundo := _caixa(Color(0, 0, 0, 0.32), 999)
	var preenchimento := _caixa(AMARELO, 999)
	tema.set_stylebox("background", "ProgressBar", fundo)
	tema.set_stylebox("fill", "ProgressBar", preenchimento)
	tema.set_font_size("font_size", "ProgressBar", 1)
	tema.set_color("font_color", "ProgressBar", Color(0, 0, 0, 0))
