class_name DestinationLabel3D
extends Node3D
## Rótulo flutuante 3D (destino do passageiro / do táxi) — equivalente 3D do
## destination_label.gd do jogo 2D: pílula escura + texto branco em maiúsculas
## e barra de progresso opcional por baixo (lugares ocupados do táxi).
## Vive como filho da personagem/táxi em label_height metros acima da origem
## (os pés) e usa billboards, por isso está sempre legível para a câmara,
## tal como o rótulo 2D original ignorava a escala/rotação do pai.

@export var text: String = "":
	set(value):
		text = value
		if _label:
			_label.text = value
		_update_size()
@export var font_size: int = 48:
	set(value):
		font_size = value
		if _label:
			_label.font_size = value
		_update_size()
## Altura do centro do rótulo acima da origem do pai (pés da personagem).
@export var label_height: float = 2.05
@export var show_bar: bool = false:
	set(value):
		show_bar = value
		_refresh_layout()
@export_range(0.0, 1.0, 0.01) var bar_value: float = 0.0:
	set(value):
		bar_value = clampf(value, 0.0, 1.0)
		_refresh_bar()

const PIXEL_SIZE := 0.004
const PILL_HEIGHT := 0.36
const BAR_HEIGHT := 0.055
const BAR_GAP := 0.09

var _label: Label3D
var _pill: MeshInstance3D
var _pill_quad: QuadMesh
var _bar_bg: MeshInstance3D
var _bar_bg_quad: QuadMesh
var _bar_fg: MeshInstance3D
var _bar_fg_quad: QuadMesh
var _pill_width := 1.0


func _ready() -> void:
	_pill = _make_quad(Color(0.09, 0.11, 0.15, 0.88), 9)
	_pill_quad = _pill.mesh as QuadMesh
	add_child(_pill)

	_bar_bg = _make_quad(Color(0, 0, 0, 0.55), 9)
	_bar_bg_quad = _bar_bg.mesh as QuadMesh
	add_child(_bar_bg)

	_bar_fg = _make_quad(Color(0.30, 0.85, 0.40, 1.0), 10)
	_bar_fg_quad = _bar_fg.mesh as QuadMesh
	add_child(_bar_fg)

	_label = Label3D.new()
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.no_depth_test = true
	_label.render_priority = 11
	_label.pixel_size = PIXEL_SIZE
	_label.font_size = font_size
	_label.modulate = Color.WHITE
	_label.outline_size = 16
	_label.outline_modulate = Color(0, 0, 0, 0.85)
	_label.text = text
	var bold := FontVariation.new()
	bold.base_font = ThemeDB.fallback_font
	bold.variation_embolden = 0.5
	_label.font = bold
	add_child(_label)
	_refresh_layout()


func _make_quad(color: Color, priority: int) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(1, 1)
	mi.mesh = quad
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.no_depth_test = true
	mat.albedo_color = color
	mat.render_priority = priority
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


func _update_size() -> void:
	# Largura estimada do texto (aprox. 0.115 m por carácter a font_size 48);
	# a pílula só precisa de acompanhar o comprimento do destino.
	var scale_factor := float(maxi(font_size, 1)) / 48.0
	_pill_width = (0.34 + text.length() * 0.115) * scale_factor
	_refresh_layout()


func _refresh_layout() -> void:
	if _pill == null:
		return
	_pill_quad.size = Vector2(_pill_width, PILL_HEIGHT * float(maxi(font_size, 1)) / 48.0)
	_pill.position = Vector3(0, label_height, 0)
	if _label:
		_label.position = Vector3(0, label_height, 0)
	var bar_visible := show_bar
	if _bar_bg:
		_bar_bg.visible = bar_visible
	if _bar_fg:
		_bar_fg.visible = bar_visible
	_refresh_bar()


func _refresh_bar() -> void:
	if _bar_bg == null:
		return
	var bar_y := label_height - PILL_HEIGHT * 0.5 - BAR_GAP - BAR_HEIGHT * 0.5
	_bar_bg_quad.size = Vector2(_pill_width, BAR_HEIGHT)
	_bar_bg.position = Vector3(0, bar_y, 0)
	var w := _pill_width * bar_value
	_bar_fg_quad.size = Vector2(maxf(w, 0.001), BAR_HEIGHT)
	# Barra ancorada à esquerda: o centro desloca-se metade do que falta.
	_bar_fg.position = Vector3(-(_pill_width - w) * 0.5, bar_y, 0)
