extends SceneTree
## Gerador de cenas — roda uma única vez, headless, para montar os arquivos
## .tscn a partir de código (garante sintaxe válida sem precisar do editor
## gráfico). Uso:
##   godot --headless --path . --script tools/build_scenes.gd
##
## Não faz parte do jogo em si; é uma ferramenta de desenvolvimento.
##
## Cores, fontes e cantos NÃO ficam aqui: moram em theme/brasilis.tres, gerado
## por tools/build_theme.gd. Aqui só existe estrutura e hierarquia. Se você
## quiser mudar a cara do jogo, comece pelo tema.
##
## ⚠ DUAS REGRAS DE OURO (o motivo está na seção 8 do README):
##  1. Nó que existe só para organizar layout (margem, espaçador, VBox de
##     fundo, ícone dentro de botão) usa MOUSE_FILTER_IGNORE. Senão ele
##     engole o clique de quem está atrás.
##  2. O botão "Voltar" é o ÚLTIMO filho do root. Entre irmãos, quem vem
##     depois é desenhado por cima e recebe o clique primeiro.

const VERDE_ESCURO := Color("04331C")
const VERDE := Color("0B7A3E")
const VERDE_TOPO := Color("11A052")
const AMARELO := Color("FFD400")
const AZUL := Color("002776")
const LARANJA := Color("FF6B35")
const CREME := Color("FFF8E7")
const TEXTO_ESCURO := Color("10281B")

const LARGURA := 720
const ALTURA := 1280
const MARGEM_LATERAL := 36
## espaço reservado no topo para o botão Voltar flutuante não cobrir conteúdo
const ESPACO_TOPO := 108


func _initialize() -> void:
	print("== Gerando cenas do Desafio Brasilis ==")
	_build_home()
	_build_categorias()
	_build_quiz()
	_build_resultado()
	_build_ranking()
	_build_perfil()
	print("== Concluído ==")
	quit()


# ---------------------------------------------------------------------------
# Helpers de árvore
# ---------------------------------------------------------------------------

## Marca um nó (ainda fora da árvore) para virar %NomeUnico quando for
## registrado. Necessário porque `unique_name_in_owner` só vale depois que o
## nó tem dono, e dono só pode ser atribuído depois de entrar na árvore.
func _marcar(no: Node, nome: String) -> Node:
	no.name = nome
	no.set_meta("nome_unico", true)
	return no


## Atribui o dono a uma subárvore inteira. Godot exige que `root` já seja
## ancestral do nó no momento da atribuição — por isso isto roda DEPOIS do
## add_child, nunca antes.
func _registrar(no: Node, root: Node) -> void:
	if no != root:
		no.owner = root
		if no.has_meta("nome_unico"):
			no.unique_name_in_owner = true
	for filho in no.get_children():
		_registrar(filho, root)


func _own(node: Node, root: Node) -> void:
	_registrar(node, root)


## Adiciona `filho` em `pai` e registra a subárvore inteira na cena.
## Se `nome_unico` for informado, o nó vira acessível via %Nome nos scripts.
func _add(pai: Node, filho: Node, root: Node, nome_unico: String = "") -> void:
	pai.add_child(filho)
	if nome_unico != "":
		filho.name = nome_unico
		filho.set_meta("nome_unico", true)
	_registrar(filho, root)


func _root_control(nome: String, script_path: String) -> Control:
	var root := Control.new()
	root.name = nome
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var script: Script = load(script_path)
	if script == null:
		push_error("Falha ao carregar script: %s" % script_path)
	else:
		root.set_script(script)
	root.owner = null # é o próprio root; o owner dele fica nulo
	return root


func _salvar(root: Node, caminho: String) -> void:
	var pacote := PackedScene.new()
	var erro := pacote.pack(root)
	if erro != OK:
		push_error("Erro ao empacotar cena %s: %d" % [caminho, erro])
		return
	var erro_save := ResourceSaver.save(pacote, caminho)
	if erro_save != OK:
		push_error("Erro ao salvar cena %s: %d" % [caminho, erro_save])
	else:
		print("  ✔ %s" % caminho)


# ---------------------------------------------------------------------------
# Fundo festivo
# ---------------------------------------------------------------------------

## Fundo em degradê verde + ondas do calçadão bem sutis por cima.
## Tudo IGNORE: é decoração, não pode interceptar clique nenhum.
func _fundo(root: Node, com_bandeirinhas: bool = false) -> void:
	var grad := Gradient.new()
	grad.set_color(0, VERDE_TOPO)
	grad.set_color(1, VERDE_ESCURO)

	var tex := GradientTexture2D.new()
	tex.gradient = grad
	tex.width = LARGURA
	tex.height = ALTURA
	tex.fill_from = Vector2(0.15, 0.0)
	tex.fill_to = Vector2(0.85, 1.0)

	var fundo := TextureRect.new()
	fundo.name = "Fundo"
	fundo.texture = tex
	fundo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	fundo.stretch_mode = TextureRect.STRETCH_SCALE
	fundo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fundo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_add(root, fundo, root)

	var ondas := TextureRect.new()
	ondas.name = "Ondas"
	ondas.texture = load("res://assets/patterns/ondas.svg")
	ondas.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ondas.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	ondas.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ondas.modulate = Color(1, 1, 1, 0.032)
	ondas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_add(root, ondas, root)

	if com_bandeirinhas:
		var bandeiras := TextureRect.new()
		bandeiras.name = "Bandeirinhas"
		bandeiras.texture = load("res://assets/patterns/bandeirinhas.svg")
		bandeiras.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		bandeiras.stretch_mode = TextureRect.STRETCH_SCALE
		bandeiras.set_anchors_preset(Control.PRESET_TOP_WIDE)
		bandeiras.offset_top = 0
		bandeiras.offset_bottom = 92
		bandeiras.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_add(root, bandeiras, root)


# ---------------------------------------------------------------------------
# Helpers de layout (todos IGNORE — ver regra de ouro nº 1)
# ---------------------------------------------------------------------------

func _margem(root: Node, topo: int = ESPACO_TOPO, base: int = 40) -> MarginContainer:
	var m := MarginContainer.new()
	m.name = "Margem"
	m.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m.add_theme_constant_override("margin_left", MARGEM_LATERAL)
	m.add_theme_constant_override("margin_right", MARGEM_LATERAL)
	m.add_theme_constant_override("margin_top", topo)
	m.add_theme_constant_override("margin_bottom", base)
	_add(root, m, root)
	return m


func _caixa(separacao: int = 16, alinhamento := BoxContainer.ALIGNMENT_BEGIN) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", separacao)
	v.alignment = alinhamento
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return v


func _linha(separacao: int = 12, alinhamento := BoxContainer.ALIGNMENT_BEGIN) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", separacao)
	h.alignment = alinhamento
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return h


func _espaco(altura: float = 0.0, expandir: bool = false, proporcao: float = 1.0) -> Control:
	var e := Control.new()
	e.name = "Espaco"
	e.custom_minimum_size = Vector2(0, altura)
	e.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if expandir:
		e.size_flags_vertical = Control.SIZE_EXPAND_FILL
		e.size_flags_stretch_ratio = proporcao
	return e


# ---------------------------------------------------------------------------
# Helpers de conteúdo
# ---------------------------------------------------------------------------

func _label(texto: String, variacao: String = "", centralizado: bool = true,
		quebrar_linha: bool = true) -> Label:
	var l := Label.new()
	l.text = texto
	if variacao != "":
		l.theme_type_variation = variacao
	if centralizado:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if quebrar_linha:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _icone(nome: String, tamanho: float = 30.0, cor: Color = Color.WHITE) -> TextureRect:
	var tr := TextureRect.new()
	tr.name = "Icone"
	tr.texture = load("res://assets/icons/%s.svg" % nome)
	tr.custom_minimum_size = Vector2(tamanho, tamanho)
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.modulate = cor
	tr.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return tr


func _botao(texto: String, variacao: String = "", altura: float = 0.0) -> Button:
	var b := Button.new()
	b.text = texto
	if variacao != "":
		b.theme_type_variation = variacao
	if altura > 0.0:
		b.custom_minimum_size = Vector2(0, altura)
	return b


## Botão com ícone à esquerda do texto. `icon` nativo do Button já respeita
## o clique corretamente (não é um nó filho), então é seguro.
func _botao_icone(texto: String, icone: String, variacao: String = "",
		altura: float = 0.0, cor_icone: Color = Color.WHITE,
		tamanho_icone: int = 32) -> Button:
	var b := _botao(texto, variacao, altura)
	b.icon = load("res://assets/icons/%s.svg" % icone)
	b.expand_icon = false
	# o SVG é importado em 64px; sem limitar, o ícone domina o botão
	b.add_theme_constant_override("icon_max_width", tamanho_icone)
	# ícone colado ao texto: com alinhamento centralizado o Godot joga o ícone
	# para a borda esquerda e o texto para o meio, o que parece desalinhado
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.add_theme_color_override("icon_normal_color", cor_icone)
	b.add_theme_color_override("icon_hover_color", cor_icone)
	b.add_theme_color_override("icon_pressed_color", cor_icone)
	return b


## Pílula (chip) com ícone opcional + label. Devolve [painel, label] para que
## o chamador registre o label com nome único.
func _chip(icone: String, texto: String, variacao_painel: String = "Chip",
		variacao_label: String = "Chip", cor_icone: Color = Color.WHITE) -> Array:
	var painel := PanelContainer.new()
	painel.theme_type_variation = variacao_painel
	painel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	painel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER

	var linha := _linha(8)
	linha.alignment = BoxContainer.ALIGNMENT_CENTER
	painel.add_child(linha)

	if icone != "":
		linha.add_child(_icone(icone, 22, cor_icone))

	var lbl := _label(texto, variacao_label, false, false)
	linha.add_child(lbl)
	return [painel, lbl, linha]


## Registra na cena os nós internos criados por _chip.
func _registrar_chip(chip: Array, root: Node, nome_label: String = "") -> PanelContainer:
	var painel: PanelContainer = chip[0]
	var lbl: Label = chip[1]
	var linha: HBoxContainer = chip[2]
	_own(linha, root)
	if nome_label != "":
		lbl.name = nome_label
		lbl.unique_name_in_owner = true
	return painel


func _painel(variacao: String) -> PanelContainer:
	var p := PanelContainer.new()
	p.theme_type_variation = variacao
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return p


func _badge(letra: String, tamanho: float = 46.0, variacao := "Badge",
		variacao_texto := "BadgeTexto") -> PanelContainer:
	var p := _painel(variacao)
	p.custom_minimum_size = Vector2(tamanho, tamanho)
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var l := _label(letra, variacao_texto)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	p.add_child(l)
	return p


## Barra de progresso fina, sem o texto de porcentagem.
func _barra(altura: float = 12.0) -> ProgressBar:
	var b := ProgressBar.new()
	b.custom_minimum_size = Vector2(0, altura)
	b.show_percentage = false
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.value = 0
	return b


## ⚠ Chamar por ÚLTIMO na montagem da cena (regra de ouro nº 2).
func _botao_voltar(root: Node) -> Button:
	var btn := _botao_icone("Voltar", "seta_esq", "BotaoFantasma", 0.0, CREME, 20)
	btn.custom_minimum_size = Vector2(124, 46)
	btn.alignment = HORIZONTAL_ALIGNMENT_CENTER
	btn.set_anchors_preset(Control.PRESET_TOP_LEFT)
	btn.position = Vector2(MARGEM_LATERAL, 30)
	_add(root, btn, root, "BtnVoltar")
	return btn


# ---------------------------------------------------------------------------
# Modal com rolagem (Como jogar, Sobre, Revisão)
# ---------------------------------------------------------------------------

const TEXTO_COMO_JOGAR := """1. Toque em JOGAR e escolha uma categoria: Geografia, História ou Folclore. O Mix mistura todas.

2. Cada rodada tem 5 perguntas, e você tem 30 segundos para responder cada uma.

3. Acertou? Ganha 100 pontos, mais um bônus de até 50 se responder rápido.

4. Errou ou o tempo acabou? O jogo mostra a resposta certa. No fim da rodada dá para revisar todas as perguntas.

5. Jogue todo dia para aumentar sua sequência de dias, que aparece no canto da tela inicial.

6. Junte pontos e partidas para liberar as conquistas do seu Perfil."""

const TEXTO_SOBRE := """O Desafio Brasilis é um jogo educativo sobre a geografia, a história e o folclore do Brasil, feito para estudantes de 11 a 14 anos.

É um Projeto de Extensão da UniFil, alinhado à ODS 4 (Educação de Qualidade): um recurso gratuito, que roda no navegador e pode ser usado na escola ou em casa.

Equipe
Henan Heiiji Shirahige: desenvolvimento
Mateus Henrique: conteúdo e documentação

Feito com Godot Engine 4. Fontes Baloo 2 e Nunito (SIL Open Font License). Ícones e sons criados para o projeto.

Seu progresso fica salvo só neste aparelho. Nenhum dado é enviado pela internet.

Versão 1.0"""


## Monta um modal escondido com cabeçalho, área com rolagem e botão Fechar.
## Devolve o contêiner da área rolável, onde o chamador põe o conteúdo.
## O script da cena liga o botão `nome_fechar` e mostra/esconde `nome`.
func _modal(root: Node, nome: String, icone: String, titulo: String, nome_fechar: String) -> VBoxContainer:
	var painel := Control.new()
	painel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	painel.mouse_filter = Control.MOUSE_FILTER_STOP # bloqueia o que está atrás
	painel.visible = false
	_add(root, painel, root, nome)

	var escurecer := ColorRect.new()
	escurecer.name = "Escurecer"
	escurecer.color = Color(0, 0, 0, 0.6)
	escurecer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	escurecer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_add(painel, escurecer, root)

	var margem := MarginContainer.new()
	margem.name = "MargemModal"
	margem.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margem.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margem.add_theme_constant_override("margin_left", 32)
	margem.add_theme_constant_override("margin_right", 32)
	margem.add_theme_constant_override("margin_top", 110)
	margem.add_theme_constant_override("margin_bottom", 110)
	_add(painel, margem, root)

	var cartao := _painel("Modal")
	cartao.name = "Cartao"
	_add(margem, cartao, root)

	var caixa := _caixa(16)
	_add(cartao, caixa, root)

	var cabecalho := _linha(12)
	_add(caixa, cabecalho, root)
	_add(cabecalho, _icone(icone, 34, VERDE), root)
	var lbl_titulo := _label(titulo, "TituloCard", false, false)
	lbl_titulo.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_add(cabecalho, lbl_titulo, root)

	var rolagem := ScrollContainer.new()
	rolagem.name = "Rolagem"
	rolagem.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	rolagem.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_add(caixa, rolagem, root)

	var conteudo := _caixa(12)
	conteudo.name = "Conteudo"
	conteudo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_add(rolagem, conteudo, root)

	var btn := _botao("Fechar", "BotaoPrimario", 64)
	_add(caixa, btn, root, nome_fechar)
	return conteudo


func _texto_modal(texto: String) -> Label:
	var l := _label(texto, "", false)
	l.add_theme_color_override("font_color", TEXTO_ESCURO)
	l.add_theme_font_size_override("font_size", 19)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l


# ---------------------------------------------------------------------------
# Home
# ---------------------------------------------------------------------------

func _build_home() -> void:
	var root := _root_control("Home", "res://scripts/home.gd")
	_fundo(root, true)

	var margem := _margem(root, 118, 48)
	var caixa := _caixa(18, BoxContainer.ALIGNMENT_CENTER)
	caixa.name = "Caixa"
	_add(margem, caixa, root)

	# --- marca ---
	var titulo := _label("DESAFIO\nBRASILIS", "TituloJogo")
	titulo.add_theme_constant_override("line_spacing", -18)
	_add(caixa, titulo, root, "LblTitulo")

	var subtitulo := _label(
		"Um quiz sobre a cultura, a história\ne a geografia do Brasil", "Subtitulo")
	_add(caixa, subtitulo, root, "LblSubtitulo")

	caixa.add_child(_espaco(28))
	_own(caixa.get_child(caixa.get_child_count() - 1), root)

	# --- ações ---
	var btn_jogar := _botao_icone("JOGAR", "play", "BotaoPrimario", 84, AZUL, 38)
	_add(caixa, btn_jogar, root, "BtnJogar")

	var btn_ranking := _botao_icone("Ranking", "trofeu", "", 70, AMARELO, 30)
	_add(caixa, btn_ranking, root, "BtnRanking")

	var btn_perfil := _botao_icone("Perfil", "perfil", "", 70, CREME, 30)
	_add(caixa, btn_perfil, root, "BtnPerfil")

	var linha_extra := _linha(14)
	_add(caixa, linha_extra, root)
	var btn_como := _botao_icone("Como jogar", "ajuda", "BotaoFantasma", 58, CREME, 24)
	btn_como.alignment = HORIZONTAL_ALIGNMENT_CENTER
	btn_como.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_add(linha_extra, btn_como, root, "BtnComoJogar")
	var btn_sobre := _botao_icone("Sobre", "info", "BotaoFantasma", 58, CREME, 24)
	btn_sobre.alignment = HORIZONTAL_ALIGNMENT_CENTER
	btn_sobre.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_add(linha_extra, btn_sobre, root, "BtnSobre")

	# --- chip de streak, canto superior direito ---
	var chip := _chip("chama", "0 dias", "Chip", "Chip", LARANJA)
	var painel_chip: PanelContainer = chip[0]
	painel_chip.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	# nó ancorado (fora de container) precisa de retângulo explícito, senão
	# ele adota o tamanho mínimo e o texto quebra letra a letra
	painel_chip.offset_left = -196
	painel_chip.offset_right = -MARGEM_LATERAL
	painel_chip.offset_top = 30
	painel_chip.offset_bottom = 86
	_add(root, painel_chip, root)
	painel_chip.name = "ChipStreak"
	_registrar_chip(chip, root, "StreakLabel")

	# --- liga/desliga som, canto superior esquerdo ---
	var btn_som := _botao_icone("", "som", "BotaoFantasma", 0.0, CREME, 26)
	btn_som.custom_minimum_size = Vector2(56, 56)
	btn_som.alignment = HORIZONTAL_ALIGNMENT_CENTER
	btn_som.set_anchors_preset(Control.PRESET_TOP_LEFT)
	btn_som.position = Vector2(MARGEM_LATERAL, 30)
	btn_som.tooltip_text = "Ligar/desligar som"
	_add(root, btn_som, root, "BtnSom")

	# --- modais de informação ---
	var como := _modal(root, "PainelComoJogar", "ajuda", "Como jogar", "BtnFecharComoJogar")
	_add(como, _texto_modal(TEXTO_COMO_JOGAR), root)
	var sobre := _modal(root, "PainelSobre", "info", "Sobre o jogo", "BtnFecharSobre")
	_add(sobre, _texto_modal(TEXTO_SOBRE), root)

	# --- modal de primeiro acesso (por cima de tudo) ---
	_painel_nome(root)

	_salvar(root, "res://scenes/home.tscn")


## Diálogo que pede o apelido no primeiro acesso. Fica por último na árvore
## de propósito: precisa cobrir e bloquear a tela enquanto estiver visível.
func _painel_nome(root: Node) -> void:
	var painel := Control.new()
	painel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	painel.mouse_filter = Control.MOUSE_FILTER_STOP # modal: bloqueia o que está atrás
	_add(root, painel, root, "PainelNome")

	var escurecer := ColorRect.new()
	escurecer.name = "Escurecer"
	escurecer.color = Color(0, 0, 0, 0.55)
	escurecer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	escurecer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_add(painel, escurecer, root)

	var centro := MarginContainer.new()
	centro.name = "CentroModal"
	centro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	centro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	centro.add_theme_constant_override("margin_left", 48)
	centro.add_theme_constant_override("margin_right", 48)
	centro.add_theme_constant_override("margin_top", 380)
	centro.add_theme_constant_override("margin_bottom", 380)
	_add(painel, centro, root)

	var cartao := _painel("Modal")
	cartao.name = "CartaoNome"
	cartao.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_add(centro, cartao, root)

	var caixa := _caixa(16)
	_add(cartao, caixa, root)

	var icone_linha := _linha(0)
	icone_linha.alignment = BoxContainer.ALIGNMENT_CENTER
	_add(caixa, icone_linha, root)
	var ic := _icone("perfil", 44, VERDE)
	_add(icone_linha, ic, root)

	var titulo := _label("Como podemos te chamar?", "TituloCard")
	_add(caixa, titulo, root)

	var entrada := LineEdit.new()
	entrada.placeholder_text = "Seu nome ou apelido"
	entrada.alignment = HORIZONTAL_ALIGNMENT_CENTER
	entrada.max_length = 18
	entrada.custom_minimum_size = Vector2(0, 62)
	_add(caixa, entrada, root, "NomeInput")

	var btn := _botao("Começar", "BotaoPrimario", 68)
	_add(caixa, btn, root, "BtnConfirmarNome")


# ---------------------------------------------------------------------------
# Categorias
# ---------------------------------------------------------------------------

func _build_categorias() -> void:
	var root := _root_control("Categorias", "res://scripts/categorias.gd")
	_fundo(root)

	var margem := _margem(root, ESPACO_TOPO + 12, 40)
	var caixa := _caixa(14)
	caixa.name = "Caixa"
	_add(margem, caixa, root)

	var titulo := _label("Escolha a categoria", "TituloTela")
	_add(caixa, titulo, root, "LblTituloTela")

	var sub := _label("Ou jogue com perguntas de todas elas", "Subtitulo")
	_add(caixa, sub, root, "LblSubtitulo")

	var esp := _espaco(10)
	_add(caixa, esp, root)

	# os cards são criados em tempo de execução por categorias.gd
	var lista := _caixa(14)
	_add(caixa, lista, root, "CategoriasContainer")

	var esp2 := _espaco(0, true)
	_add(caixa, esp2, root)

	var btn_mix := _botao("MIX — todas as categorias", "BotaoPrimario", 82)
	btn_mix.add_theme_font_size_override("font_size", 24)
	_add(caixa, btn_mix, root, "BtnMix")

	_botao_voltar(root) # por último: precisa ficar por cima do conteúdo
	_salvar(root, "res://scenes/categorias.tscn")


# ---------------------------------------------------------------------------
# Quiz
# ---------------------------------------------------------------------------

func _build_quiz() -> void:
	var root := _root_control("Quiz", "res://scripts/quiz.gd")
	_fundo(root)

	var margem := _margem(root, 40, 32)
	var caixa := _caixa(14)
	caixa.name = "Caixa"
	_add(margem, caixa, root)

	# --- cabeçalho: contador + categoria ---
	var cabecalho := _linha(12)
	_add(caixa, cabecalho, root)

	var lbl_numero := _label("Pergunta 1 de 5", "Legenda", false)
	lbl_numero.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl_numero.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_add(cabecalho, lbl_numero, root, "LblNumeroPergunta")

	var chip_cat := _chip("", "Categoria", "Chip", "Chip")
	var painel_cat: PanelContainer = chip_cat[0]
	painel_cat.name = "ChipCategoria"
	painel_cat.size_flags_horizontal = Control.SIZE_SHRINK_END
	_add(cabecalho, painel_cat, root)
	_registrar_chip(chip_cat, root, "LblCategoriaAtual")

	var progresso := _barra(10)
	_add(caixa, progresso, root, "BarraProgresso")

	# --- timer ---
	var linha_tempo := _linha(14)
	_add(caixa, linha_tempo, root)

	var chip_tempo := _chip("relogio", "30", "ChipEscuro", "NumeroMedio", AMARELO)
	var painel_tempo: PanelContainer = chip_tempo[0]
	painel_tempo.name = "ChipTempo"
	painel_tempo.custom_minimum_size = Vector2(118, 0)
	painel_tempo.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_add(linha_tempo, painel_tempo, root)
	_registrar_chip(chip_tempo, root, "LblTempo")

	var barra_tempo := _barra(16)
	barra_tempo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	barra_tempo.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_add(linha_tempo, barra_tempo, root, "BarraTempo")

	# --- card da pergunta ---
	# folga menor em cima que embaixo: o bloco descola do cabeçalho sem
	# afundar no meio da tela
	_add(caixa, _espaco(0, true, 0.4), root)

	var card := _painel("CardClaro")
	card.name = "CardPergunta"
	_add(caixa, card, root)

	var caixa_card := _caixa(14)
	_add(card, caixa_card, root)

	var imagem := TextureRect.new()
	imagem.custom_minimum_size = Vector2(0, 200)
	imagem.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	imagem.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	imagem.mouse_filter = Control.MOUSE_FILTER_IGNORE
	imagem.visible = false
	_add(caixa_card, imagem, root, "ImagemPergunta")

	var lbl_pergunta := _label("Pergunta", "Pergunta")
	_add(caixa_card, lbl_pergunta, root, "LblPergunta")

	# --- alternativas ---
	var esp := _espaco(4)
	_add(caixa, esp, root)

	var letras := ["A", "B", "C", "D"]
	for i in 4:
		var btn := _alternativa(root, letras[i], i)
		_add(caixa, btn, root, "AltBtn%d" % i)

	var esp2 := _espaco(0, true)
	_add(caixa, esp2, root)

	# --- placar do rodapé ---
	var rodape := _linha(12)
	_add(caixa, rodape, root)

	var chip_acertos := _chip("certo", "Acertos: 0", "ChipEscuro", "Placar", Color("2EC46B"))
	var pa: PanelContainer = chip_acertos[0]
	pa.name = "ChipAcertos"
	pa.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_add(rodape, pa, root)
	_registrar_chip(chip_acertos, root, "LblAcertos")

	var chip_pontos := _chip("raio", "Pontos: 0", "ChipEscuro", "Placar", AMARELO)
	var pp: PanelContainer = chip_pontos[0]
	pp.name = "ChipPontos"
	pp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_add(rodape, pp, root)
	_registrar_chip(chip_pontos, root, "LblPontos")

	var timer := Timer.new()
	_add(root, timer, root, "Timer")

	_salvar(root, "res://scenes/quiz.tscn")


## Botão de alternativa: distintivo com a letra + texto.
## Todos os filhos são IGNORE para que o clique chegue ao botão.
func _alternativa(_root: Node, letra: String, indice: int) -> Button:
	var btn := _botao("", "BotaoCard", 84)
	btn.set_meta("sem_clique", true) # acerto/erro já têm som próprio

	var conteudo := MarginContainer.new()
	conteudo.name = "Conteudo"
	conteudo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	conteudo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	conteudo.add_theme_constant_override("margin_left", 16)
	conteudo.add_theme_constant_override("margin_right", 20)
	conteudo.add_theme_constant_override("margin_top", 10)
	conteudo.add_theme_constant_override("margin_bottom", 10)
	btn.add_child(conteudo)

	var linha := _linha(16)
	conteudo.add_child(linha)

	var badge := _badge(letra, 48)
	badge.name = "Badge%d" % indice
	linha.add_child(badge)

	var texto := _label("Alternativa", "", false)
	texto.add_theme_color_override("font_color", TEXTO_ESCURO)
	texto.add_theme_font_size_override("font_size", 19)
	texto.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texto.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	texto.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	linha.add_child(_marcar(texto, "AltTexto%d" % indice))

	var marca := _icone("certo", 30, Color("2EC46B"))
	marca.visible = false
	linha.add_child(_marcar(marca, "Marca%d" % indice))

	return btn


# ---------------------------------------------------------------------------
# Resultado
# ---------------------------------------------------------------------------

func _build_resultado() -> void:
	var root := _root_control("Resultado", "res://scripts/resultado.gd")
	_fundo(root, true)

	var margem := _margem(root, 120, 44)
	var caixa := _caixa(16, BoxContainer.ALIGNMENT_CENTER)
	caixa.name = "Caixa"
	_add(margem, caixa, root)

	# selo com ícone (troféu / estrela / medalha, definido em resultado.gd)
	var linha_selo := _linha(0)
	linha_selo.alignment = BoxContainer.ALIGNMENT_CENTER
	_add(caixa, linha_selo, root)

	var selo := _badge("", 116, "BadgeAmarelo")
	_add(linha_selo, selo, root, "SeloResultado")

	var icone_selo := _icone("trofeu", 62, AZUL)
	_add(selo, icone_selo, root)
	icone_selo.name = "IconeResultado"
	icone_selo.unique_name_in_owner = true

	var titulo := _label("Excelente!", "TituloTela")
	_add(caixa, titulo, root, "LblTitulo")

	var mensagem := _label("Mensagem", "Subtitulo")
	_add(caixa, mensagem, root, "LblMensagem")

	# aparece só quando a rodada libera uma conquista (resultado.gd)
	var chip_conq := _chip("medalha", "Nova conquista!", "Chip", "Chip", LARANJA)
	var painel_conq: PanelContainer = chip_conq[0]
	painel_conq.visible = false
	_add(caixa, painel_conq, root, "ChipConquista")
	_registrar_chip(chip_conq, root, "LblConquistaNova")

	var esp := _espaco(12)
	_add(caixa, esp, root)

	# pontuação em destaque
	var card := _painel("CardEscuro")
	card.name = "CardPontos"
	_add(caixa, card, root)

	var caixa_pontos := _caixa(2)
	_add(card, caixa_pontos, root)

	var lbl_pontos := _label("0", "NumeroGrande")
	_add(caixa_pontos, lbl_pontos, root, "LblPontos")

	var legenda_pontos := _label("pontos nesta rodada", "Legenda")
	_add(caixa_pontos, legenda_pontos, root)

	# acertos + aproveitamento lado a lado
	var linha_stats := _linha(14)
	_add(caixa, linha_stats, root)

	_add(linha_stats, _stat_card(root, "certo", "0 / 0", "acertos", "LblAcertos", Color("2EC46B")), root)
	_add(linha_stats, _stat_card(root, "alvo", "0%", "aproveitamento", "LblPorcentagem", AMARELO), root)

	var esp2 := _espaco(18)
	_add(caixa, esp2, root)

	var btn_novamente := _botao_icone("Jogar de novo", "play", "BotaoPrimario", 78, AZUL, 32)
	_add(caixa, btn_novamente, root, "BtnJogarNovamente")

	var btn_revisar := _botao_icone("Revisar respostas", "livro", "", 66, CREME, 28)
	_add(caixa, btn_revisar, root, "BtnRevisar")

	var linha_btns := _linha(14)
	_add(caixa, linha_btns, root)

	var btn_ranking := _botao_icone("Ranking", "trofeu", "BotaoFantasma", 58, AMARELO, 24)
	btn_ranking.alignment = HORIZONTAL_ALIGNMENT_CENTER
	btn_ranking.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_add(linha_btns, btn_ranking, root, "BtnVerRanking")

	var btn_home := _botao("Início", "BotaoFantasma", 58)
	btn_home.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_add(linha_btns, btn_home, root, "BtnVoltarHome")

	# revisão pergunta a pergunta; a lista é preenchida em resultado.gd
	var revisao := _modal(root, "PainelRevisao", "livro", "Suas respostas", "BtnFecharRevisao")
	var lista := _caixa(12)
	lista.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_add(revisao, lista, root, "ListaRevisao")

	_salvar(root, "res://scenes/resultado.tscn")


## Cartão de estatística usado no Resultado (ícone, valor grande, legenda).
func _stat_card(_root: Node, icone: String, valor: String, legenda: String,
		nome_unico: String, cor_icone: Color) -> PanelContainer:
	var card := _painel("CardEscuro")
	card.name = "Stat_" + nome_unico
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL

	var caixa := _caixa(4)
	card.add_child(caixa)

	var linha := _linha(0)
	linha.alignment = BoxContainer.ALIGNMENT_CENTER
	caixa.add_child(linha)
	caixa.get_child(0).add_child(_icone(icone, 30, cor_icone))

	var lbl_valor := _label(valor, "NumeroMedio")
	caixa.add_child(_marcar(lbl_valor, nome_unico))

	var lbl_legenda := _label(legenda, "Legenda")
	caixa.add_child(lbl_legenda)

	return card


# ---------------------------------------------------------------------------
# Ranking
# ---------------------------------------------------------------------------

func _build_ranking() -> void:
	var root := _root_control("Ranking", "res://scripts/ranking.gd")
	_fundo(root)

	var margem := _margem(root, ESPACO_TOPO + 12, 40)
	var caixa := _caixa(14)
	caixa.name = "Caixa"
	_add(margem, caixa, root)

	var linha_titulo := _linha(12)
	linha_titulo.alignment = BoxContainer.ALIGNMENT_CENTER
	_add(caixa, linha_titulo, root)
	var ic := _icone("trofeu", 40, AMARELO)
	_add(linha_titulo, ic, root)
	var titulo := _label("Ranking local", "TituloTela", false, false)
	_add(linha_titulo, titulo, root)

	var sub := _label("Melhores pontuações salvas neste dispositivo", "Subtitulo")
	_add(caixa, sub, root)

	var esp := _espaco(6)
	_add(caixa, esp, root)

	var rolagem := ScrollContainer.new()
	rolagem.name = "Rolagem"
	rolagem.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rolagem.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_add(caixa, rolagem, root)

	var lista := _caixa(12)
	lista.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_add(rolagem, lista, root, "ListaContainer")

	var vazio := _label(
		"Nenhuma partida registrada ainda.\nJogue uma rodada para aparecer aqui!", "Subtitulo")
	_add(caixa, vazio, root, "LblVazio")

	_botao_voltar(root) # por último: precisa ficar por cima do conteúdo
	_salvar(root, "res://scenes/ranking.tscn")


# ---------------------------------------------------------------------------
# Perfil
# ---------------------------------------------------------------------------

func _build_perfil() -> void:
	var root := _root_control("Perfil", "res://scripts/perfil.gd")
	_fundo(root)

	var margem := _margem(root, ESPACO_TOPO + 4, 36)
	var caixa := _caixa(14)
	caixa.name = "Caixa"
	_add(margem, caixa, root)

	# --- avatar + nome ---
	var linha_avatar := _linha(0)
	linha_avatar.alignment = BoxContainer.ALIGNMENT_CENTER
	_add(caixa, linha_avatar, root)

	var avatar := _badge("", 104, "BadgeAmarelo")
	_add(linha_avatar, avatar, root, "Avatar")
	var ic_avatar := _icone("perfil", 54, AZUL)
	_add(avatar, ic_avatar, root)

	var nome := _label("Jogador", "TituloTela")
	_add(caixa, nome, root, "LblNome")

	# --- grade de estatísticas ---
	var grade := GridContainer.new()
	grade.name = "GradeStats"
	grade.columns = 2
	grade.add_theme_constant_override("h_separation", 14)
	grade.add_theme_constant_override("v_separation", 14)
	grade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_add(caixa, grade, root)

	_add(grade, _stat_card(root, "raio", "0", "pontos totais", "LblPontos", AMARELO), root)
	_add(grade, _stat_card(root, "chama", "0", "streak atual", "LblStreak", LARANJA), root)
	_add(grade, _stat_card(root, "play", "0", "partidas", "LblPartidas", Color("2EC46B")), root)
	_add(grade, _stat_card(root, "medalha", "0", "melhor streak", "LblMelhorStreak", CREME), root)

	var esp := _espaco(8)
	_add(caixa, esp, root)

	var titulo_conq := _label("Conquistas", "TituloCard", false)
	titulo_conq.add_theme_color_override("font_color", CREME)
	_add(caixa, titulo_conq, root)

	var rolagem := ScrollContainer.new()
	rolagem.name = "Rolagem"
	rolagem.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rolagem.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_add(caixa, rolagem, root)

	var grade_conq := GridContainer.new()
	grade_conq.columns = 3
	grade_conq.add_theme_constant_override("h_separation", 12)
	grade_conq.add_theme_constant_override("v_separation", 12)
	grade_conq.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grade_conq.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_add(rolagem, grade_conq, root, "ConquistasContainer")

	_botao_voltar(root) # por último: precisa ficar por cima do conteúdo
	_salvar(root, "res://scenes/perfil.tscn")
