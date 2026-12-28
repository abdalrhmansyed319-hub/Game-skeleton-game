extends Node3D
## A contextual prompt. Optionally held, hand-usable and conditionally enabled.

var id := ""
var prompt = ""            # String or Callable returning String
var cb := Callable()
var cond := Callable()
var radius := 1.9
var hold := 0.0
var hand_ok := false
var body_ok := true
var _outline: MeshInstance3D

func enabled() -> bool:
	return not cond.is_valid() or bool(cond.call())

func text() -> String:
	return prompt.call() if prompt is Callable else str(prompt)

func _ready() -> void:
	var m := TorusMesh.new()
	m.inner_radius = 0.36
	m.outer_radius = 0.42
	_outline = MeshInstance3D.new()
	_outline.mesh = m
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color.WHITE
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.no_depth_test = true
	_outline.material_override = mat
	_outline.visible = false
	add_child(_outline)

func _process(_delta: float) -> void:
	var on: bool = Settings.get_v("outlines") and enabled()
	if _outline.visible != on:
		_outline.visible = on
	if on:
		_outline.global_position = Vector3(global_position.x, 0.4 if global_position.y < 0.6 else global_position.y, global_position.z)
