extends Camera3D
## Câmara 3D oblíqua que segue o jogador — substitui a Camera2D que era
## filha do Player no jogo 2D. Mantém o enquadramento "2.5D" original
## (vista de cima inclinada, a olhar para norte/-Z) mas em perspetiva 3D:
## a câmara fica a `offset` do jogador e olha para um ponto ligeiramente
## à frente dele (look_offset -Z), revelando a estrada e a paragem.

@export var target_path: NodePath
## Distância do jogador: 15 m de altura, 11 m para sul, dá um ângulo de
## ~54° sobre o alvo — parecido com o zoom 1.5 da Camera2D original.
@export var offset: Vector3 = Vector3(0, 15, 11)
## Ponto olhado em relação ao jogador (negativo em Z = olhar mais para norte).
@export var look_offset: Vector3 = Vector3(0, 0, -2.5)
## Suavidade do seguimento (maior = segue mais colado).
@export var follow_speed: float = 6.0

var _target: Node3D
var _snapped := false


func _ready() -> void:
	if target_path != NodePath():
		_target = get_node_or_null(target_path) as Node3D
	if _target == null:
		_target = get_tree().get_first_node_in_group("player") as Node3D


func _physics_process(delta: float) -> void:
	if _target == null or not is_instance_valid(_target):
		return
	var desired := _target.global_position + offset
	if not _snapped:
		global_position = desired
		_snapped = true
	else:
		var t := 1.0 - exp(-follow_speed * delta)
		global_position = global_position.lerp(desired, t)
	var look_at_point := _target.global_position + look_offset
	if global_position.distance_squared_to(look_at_point) > 0.01:
		look_at(look_at_point, Vector3.UP)
