extends Node3D

var towards : Vector3
var acc = 0.0
var space_state : PhysicsDirectSpaceState3D

func _ready():
	space_state = get_world_3d().direct_space_state

func _physics_process(delta: float) -> void:
	acc += delta
	while acc >= 1.0:
		# Generate random direction
		towards = Vector3.RIGHT.rotated(Vector3.UP, randf() * 2 * PI) * (randf() * 5.0)
		
		# Calculate target position
		var target_pos = self.global_position + towards
		
		# Raycast from high above the target position downwards
		var ray_origin = Vector3(target_pos.x, 1000.0, target_pos.z)
		var ray_end = Vector3(target_pos.x, -1000.0, target_pos.z)
		
		var query = PhysicsRayQueryParameters3D.create(ray_origin, ray_end, 2)
		var result = space_state.intersect_ray(query)
		# If we hit something, place the object at the collision point
		if result:
			self.global_position = result.position
			print("wandering target hit")
		
		acc -= 1.0
