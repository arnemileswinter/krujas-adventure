@tool
extends StaticBody3D

@export var height_min := -1.0:
	set(new_value):
		height_min	= new_value
		_realign_heightmaps()
@export var height_max := 1.0:
	set(new_value):
		height_max	= new_value
		_realign_heightmaps()
@export
var heightmap_image : Texture2D : 
	set(new_value):
		heightmap_image = new_value
		_realign_heightmaps()

@onready
var heightmap_collision_shape : CollisionShape3D = $HeightmapCollisionShape
@onready
var heightmap_mesh_instance : MeshInstance3D = $HeightmapMeshinstance
@onready
var water_mesh_instance : MeshInstance3D = $WaterMeshinstance

func _realign_heightmaps():
	if heightmap_image:
		var new_aabb = AABB(
				Vector3.ZERO,
				Vector3(
					heightmap_image.get_size().x,
					max(abs(height_min),height_max),
					heightmap_image.get_size().y
				)
			)
			
		var img = heightmap_image.get_image()
		if img.is_compressed():
			img.decompress()
		if img.get_format() != Image.FORMAT_RF:
			img.convert(Image.FORMAT_RF)
		if heightmap_collision_shape:
			var shape : HeightMapShape3D = heightmap_collision_shape.shape
			if shape:
				shape.update_map_data_from_image(img, height_min, height_max)
				
		
		if water_mesh_instance:
			water_mesh_instance.custom_aabb = new_aabb

			var water_mesh : PlaneMesh = water_mesh_instance.mesh
			water_mesh.size.x = (img.get_width()-1) * 2
			water_mesh.size.y = (img.get_height()-1) * 2
			water_mesh.subdivide_depth = (water_mesh.size.x - 1) * 2
			water_mesh.subdivide_width = (water_mesh.size.y - 1) * 2
			water_mesh.custom_aabb = new_aabb

			
			
		if heightmap_mesh_instance:
			heightmap_mesh_instance.custom_aabb = new_aabb
			
			var plane_mesh : PlaneMesh = heightmap_mesh_instance.mesh
			plane_mesh.size.x = img.get_width()-1
			plane_mesh.size.y = img.get_height()-1
			plane_mesh.subdivide_depth = plane_mesh.size.x - 1
			plane_mesh.subdivide_width = plane_mesh.size.y - 1
			var mat : ShaderMaterial = plane_mesh.surface_get_material(0)
			mat.set_shader_parameter("heightmap", heightmap_image)
			mat.set_shader_parameter("height_min", height_min)
			mat.set_shader_parameter("height_max", height_max)
			plane_mesh.custom_aabb = new_aabb
