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

	_animar_entrada(pontos, porcentagem)


## A pontuação sobe contando — é o momento de recompensa da rodada.
func _animar_entrada(pontos: int, porcentagem: int) -> void:
	Anim.entrada_em_cascata(
		[selo, lbl_titulo, lbl_mensagem, lbl_pontos, lbl_acertos, lbl_porcentagem,
		btn_jogar_novamente, btn_ver_ranking, btn_voltar_home], 0.06)

	await get_tree().create_timer(0.35).timeout
	if not is_inside_tree():
		return
	Anim.pulsar(selo, 1.12, 0.22)
	Anim.contar(lbl_pontos, pontos, "%d", 0.9)
	Anim.contar(lbl_porcentagem, porcentagem, "%d%%", 0.9)
