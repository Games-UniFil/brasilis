extends Node
func _ready() -> void:
	var falhas := 0
	for caminho in ["res://assets/fonts/Baloo2-ExtraBold.woff2", "res://assets/fonts/Baloo2-Bold.woff2",
			"res://assets/fonts/Nunito-Regular.woff2", "res://assets/fonts/Nunito-Bold.woff2"]:
		var f = load(caminho)
		if f is Font:
			# testa acentuação portuguesa de verdade
			var tam: Vector2 = (f as Font).get_string_size("ÁÃÇÉÍÓÔÕÚàâ ção", 0, -1, 32)
			print("  ✔ %s -> %s | largura de teste: %.1f" % [caminho.get_file(), f.get_class(), tam.x])
			if tam.x < 10.0:
				push_error("fonte carregou mas não mediu texto"); falhas += 1
		else:
			push_error("✘ falhou: %s" % caminho); falhas += 1
	for icone in ["play", "trofeu", "perfil", "chama", "seta_esq", "relogio", "certo", "errado",
			"mapa", "livro", "mascara", "medalha", "estrela", "alvo", "raio", "cadeado"]:
		var t = load("res://assets/icons/%s.svg" % icone)
		if t is Texture2D:
			print("  ✔ icone %s %dx%d" % [icone, t.get_width(), t.get_height()])
		else:
			push_error("✘ icone falhou: %s" % icone); falhas += 1
	for p in ["ondas", "bandeirinhas"]:
		var t = load("res://assets/patterns/%s.svg" % p)
		if t is Texture2D:
			print("  ✔ padrao %s %dx%d" % [p, t.get_width(), t.get_height()])
		else:
			push_error("✘ padrao falhou: %s" % p); falhas += 1
	print("FALHAS: %d" % falhas)
	get_tree().quit(falhas)
