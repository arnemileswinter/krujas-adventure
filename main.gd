extends Node3D

@export var target_node : Node3D

func _physics_process(delta: float) -> void:
	if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		var camera = get_viewport().get_camera_3d()
		if camera:
				# Get mouse position
				var mouse_pos = get_viewport().get_mouse_position()
				
				# Create ray from camera
				var ray_origin = camera.project_ray_origin(mouse_pos)
				var ray_direction = camera.project_ray_normal(mouse_pos)
				
				# Set up raycast parameters
				var space_state = get_world_3d().direct_space_state
				var ray_length = 1000.0  # Adjust as needed
				var query = PhysicsRayQueryParameters3D.create(
					ray_origin,
					ray_origin + ray_direction * ray_length,
					2
				)
				
				# Perform the raycast
				var result = space_state.intersect_ray(query)
				if target_node and result:
					target_node.global_position = result.position
					if target_node.has_method("placed"):
						target_node.call("placed")
