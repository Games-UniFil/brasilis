class_name Icones
extends RefCounted
## Catálogo central de ícones vetoriais (SVG) do jogo.
##
## Existe porque emoji NÃO funciona: a fonte embutida no jogo não tem esses
## glifos e eles aparecem como quadradinhos pretos. Todo ícone aqui é um SVG
## branco em `assets/icons/`, tingido por `modulate` conforme o contexto.

const BASE := "res://assets/icons/%s.svg"

## Mapeia o nome da categoria (vindo de data/perguntas.json) para um ícone.
const POR_CATEGORIA := {
	"Geografia": "mapa",
	"Historia": "livro",
	"História": "livro",
	"Folclore": "mascara",
	"Mix": "estrela",
}

## Mapeia o id da conquista (GameData.CONQUISTAS) para um ícone.
const POR_CONQUISTA := {
	"primeira_vitoria": "alvo",
	"veterano": "play",
	"streak_7": "chama",
	"pontuador": "raio",
	"mestre": "trofeu",
	"lenda": "medalha",
}


static func textura(nome: String) -> Texture2D:
	var caminho := BASE % nome
	if not ResourceLoader.exists(caminho):
		push_warning("Ícone inexistente: %s" % nome)
		return null
	return load(caminho) as Texture2D


static func de_categoria(nome_categoria: String) -> String:
	return String(POR_CATEGORIA.get(nome_categoria, "estrela"))


static func de_conquista(id: String) -> String:
	return String(POR_CONQUISTA.get(id, "medalha"))


## Cria um TextureRect pronto para uso em layout.
## mouse_filter IGNORE é obrigatório: ícone dentro de botão não pode roubar
## o clique destinado ao botão (ver seção 8 do README).
static func criar(nome: String, tamanho: float = 28.0, cor: Color = Color.WHITE) -> TextureRect:
	var tr := TextureRect.new()
	tr.texture = textura(nome)
	tr.custom_minimum_size = Vector2(tamanho, tamanho)
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.modulate = cor
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tr.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return tr
