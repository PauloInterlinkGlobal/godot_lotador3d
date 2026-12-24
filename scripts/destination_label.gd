extends Node2D
## Rótulo flutuante estilo "pílula" (fundo escuro + texto branco em maiúsculas),
## com barra de progresso opcional por baixo (usada no táxi).
## Segue o nó pai automaticamente e ignora a escala/rotação dele,
## por isso o tamanho do texto fica igual em qualquer personagem.

@export var text: String = "":
	set(value):
		text = value
		queue_redraw()
@export var font_size: int = 12:
	set(value):
		font_size = value
		queue_redraw()
@export var text_color: Color = Color.WHITE
@export var bg_color: Color = Color(0.09, 0.11, 0.15, 0.88)
@export var padding: Vector2 = Vector2(8, 3)
@export var corner_radius: int = 7
## Distância do rótulo em relação ao centro do nó pai (negativo = acima)
@export var offset: Vector2 = Vector2(0, -60)

@export_group("Barra")
@export var show_bar: bool = false:
	set(value):
		show_bar = value
		queue_redraw()
@export_range(0.0, 1.0, 0.01) var bar_value: float = 0.0:
	set(value):
		bar_value = clampf(value, 0.0, 1.0)
		queue_redraw()
@export var bar_color: Color = Color(0.30, 0.85, 0.40)

const BAR_HEIGHT := 4.0
const BAR_GAP := 2.0

var _font: Font
var _style := StyleBoxFlat.new()

func _ready() -> void:
	top_level = true
	z_as_relative = false
	z_index = 100
	var bold := FontVariation.new()
	bold.base_font = ThemeDB.fallback_font
	bold.variation_embolden = 0.5
	_font = bold
	_follow_parent()
	queue_redraw()

func _process(_delta: float) -> void:
	_follow_parent()

func _follow_parent() -> void:
	var parent_node := get_parent() as Node2D
	if parent_node:
		global_position = parent_node.global_position + offset

func _draw() -> void:
	if _font == null or text.is_empty():
		return

	var text_size := _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
	var box_size := text_size + padding * 2.0
	var total_height := box_size.y
	if show_bar:
		total_height += BAR_GAP + BAR_HEIGHT

	# A base do rótulo (pílula + barra) fica em y = 0, centrado em x = 0
	var top_left := Vector2(-box_size.x / 2.0, -total_height)

	_style.bg_color = bg_color
	_style.set_corner_radius_all(corner_radius)
	draw_style_box(_style, Rect2(top_left, box_size))

	var baseline := top_left + Vector2(padding.x, padding.y + _font.get_ascent(font_size))
	draw_string(_font, baseline, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, text_color)

	if show_bar:
		var bar_pos := top_left + Vector2(0, box_size.y + BAR_GAP)
		draw_rect(Rect2(bar_pos, Vector2(box_size.x, BAR_HEIGHT)), Color(0, 0, 0, 0.55))
		draw_rect(Rect2(bar_pos, Vector2(box_size.x * bar_value, BAR_HEIGHT)), bar_color)
