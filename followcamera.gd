extends Camera3D

@export var target : Node3D

var base_offset: Vector3
func _ready():
	base_offset = self.global_position - target.global_position

func _process(delta: float) -> void:
	self.global_position = target.global_position + base_offset
