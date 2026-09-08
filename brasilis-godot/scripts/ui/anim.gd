class_name Anim
extends RefCounted
## Animações reutilizáveis da interface.
##
## Regra de ouro adotada aqui: **nunca animar `position` ou `size`** de um nó
## que esteja dentro de um Container. O container reposiciona os filhos quando
## reordena o layout e a animação some (ou pisca). `scale`, `rotation`,
## `modulate` e `pivot_offset` não são gerenciados pelo container — esses são
## seguros. Por isso as entradas usam fade + escala em vez de deslizar.

const COR_CERTO := Color("2EC46B")
const COR_ERRADO := Color("E63946")

## Interruptor global de animação. As suítes de teste desligam isto: animação
## mexe em `scale`, e escala altera o retângulo usado na detecção de clique —
## o teste ficaria medindo alvo em movimento. Também serve como base para uma
## futura opção de "reduzir animações" na acessibilidade.
static var ativado: bool = true


static func _centralizar_pivo(no: Control) -> void:
	no.pivot_offset = no.size * 0.5


## Entrada suave de um elemento: aparece crescendo levemente.
static func entrada(no: Control, atraso: float = 0.0, duracao: float = 0.34) -> void:
	if no == null or not no.is_inside_tree() or not ativado:
		return
	_centralizar_pivo(no)
	no.modulate.a = 0.0
	no.scale = Vector2(0.94, 0.94)
	var t := no.create_tween()
	t.set_parallel(true)
	t.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	t.tween_property(no, "modulate:a", 1.0, duracao).set_delay(atraso)
	t.tween_property(no, "scale", Vector2.ONE, duracao).set_delay(atraso)


## Entrada em cascata: cada elemento entra um pouquinho depois do anterior.
static func entrada_em_cascata(nos: Array, passo: float = 0.07, atraso_inicial: float = 0.0) -> void:
	var i := 0
	for no in nos:
		if no is Control:
			entrada(no as Control, atraso_inicial + i * passo)
			i += 1


## Pulso rápido de destaque (acerto, ganho de pontos).
static func pulsar(no: Control, escala: float = 1.08, duracao: float = 0.16) -> void:
	if no == null or not no.is_inside_tree() or not ativado:
		return
	_centralizar_pivo(no)
	var t := no.create_tween()
	t.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(no, "scale", Vector2(escala, escala), duracao)
	t.tween_property(no, "scale", Vector2.ONE, duracao * 1.4)


## Tremida de negação (resposta errada). Usa rotação, não posição — ver o
## comentário no topo do arquivo.
static func tremer(no: Control, forca: float = 0.05, ciclos: int = 3) -> void:
	if no == null or not no.is_inside_tree() or not ativado:
		return
	_centralizar_pivo(no)
	var t := no.create_tween()
	t.set_trans(Tween.TRANS_SINE)
	for i in ciclos:
		var f: float = forca * (1.0 - float(i) / float(ciclos + 1))
		t.tween_property(no, "rotation", f, 0.05)
		t.tween_property(no, "rotation", -f, 0.05)
	t.tween_property(no, "rotation", 0.0, 0.05)


## Pisca a cor de fundo de um elemento e volta ao normal.
static func brilho(no: CanvasItem, cor: Color, duracao: float = 0.5) -> void:
	if no == null or not no.is_inside_tree() or not ativado:
		return
	var original: Color = no.modulate
	no.modulate = cor
	var t := no.create_tween()
	t.tween_property(no, "modulate", original, duracao).set_trans(Tween.TRANS_CUBIC)


## Faz um número "subir contando" até o valor final.
static func contar(lbl: Label, ate: int, formato: String = "%d", duracao: float = 0.8,
		de: int = 0) -> void:
	if lbl == null:
		return
	if not ativado or not lbl.is_inside_tree():
		lbl.text = formato % ate
		return
	if ate == de:
		lbl.text = formato % ate
		return
	var t := lbl.create_tween()
	t.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	t.tween_method(
		func(v: float) -> void: lbl.text = formato % int(round(v)),
		float(de), float(ate), duracao)


## Batida contínua, usada no timer quando o tempo está acabando.
static func bater(no: Control, escala: float = 1.14, duracao: float = 0.28) -> void:
	if no == null or not no.is_inside_tree() or not ativado:
		return
	_centralizar_pivo(no)
	var t := no.create_tween()
	t.set_trans(Tween.TRANS_QUAD)
	t.tween_property(no, "scale", Vector2(escala, escala), duracao * 0.4)
	t.tween_property(no, "scale", Vector2.ONE, duracao * 0.6)
