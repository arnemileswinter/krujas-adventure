extends CharacterBody3D
@export var target_node : Node3D
@export var speed : float = 2.0
@export var arrival_distance : float = 0.5
@export var rotation_speed : float = 10.0

@export var animation_player : AnimationPlayer

# Water physics parameters
@export_group("Water Physics")
@export var water_level : float = 0.0  # Y position of water surface
@export var buoyancy_force : float = 15.0  # Upward force when in water
@export var water_drag : float = 0.92  # Velocity dampening (0-1, lower = more drag)
@export var bob_amplitude : float = 0.3  # How much to bob up and down
@export var bob_frequency : float = 2.0  # How fast to bob
@export var submerge_depth : float = 0.5  # How deep the character goes before full buoyancy

# Debouncing
var has_arrived : bool = false

var time_in_water : float = 0.0

func _physics_process(delta: float) -> void:
	# Calculate direction and distance to target
	var target_position = target_node.global_position if target_node else global_position
	var direction = target_position - global_position
	var distance = direction.length()
	
	# Check if we're in water
	var is_in_water = global_position.y < water_level
	var water_depth = water_level - global_position.y if is_in_water else 0.0
	
	# Check if we're close enough to the target
	if distance < arrival_distance:
		animation_player.play("Idle", 1.0)
		velocity.x = 0
		velocity.z = 0
		
		# Only fire on_arrived once when we first arrive
		if not has_arrived:
			has_arrived = true
			if target_node.has_method("on_arrived"):
				target_node.call("on_arrived", self)
	else:
		# Reset the flag when we leave the arrival zone
		has_arrived = false
		
		animation_player.play("Walk", 1.0)
		
		var move_direction = direction.normalized()
		
		# Reduce speed when in water
		var current_speed = speed * (0.6 if is_in_water else 1.0)
		velocity.x = move_direction.x * current_speed
		velocity.z = move_direction.z * current_speed
		
		# Rotate towards target
		var target_rotation = atan2(move_direction.x, move_direction.z)
		rotation.y = lerp_angle(rotation.y, target_rotation, rotation_speed * delta)
	
	# Water physics
	if is_in_water:
		time_in_water += delta
		
		# Calculate buoyancy based on submersion depth
		var submersion_ratio = clamp(water_depth / submerge_depth, 0.0, 1.0)
		var buoyancy = buoyancy_force * submersion_ratio
		
		# Add bobbing effect (sine wave)
		var bob_effect = sin(time_in_water * bob_frequency) * bob_amplitude * submersion_ratio
		
		# Apply buoyancy and bobbing
		velocity.y += (buoyancy + bob_effect) * delta
		
		# Apply water drag to all velocity components
		velocity.x *= water_drag
		velocity.z *= water_drag
		velocity.y *= pow(water_drag, 0.5)  # Less drag on vertical movement
		
		# Prevent sinking too deep
		if global_position.y < water_level - submerge_depth:
			velocity.y = max(velocity.y, 0)
			
	else:
		# Above water - apply gravity
		time_in_water = 0.0
		if not is_on_floor():
			velocity.y -= 9.8 * delta
	
	# Move the character
	move_and_slide()
