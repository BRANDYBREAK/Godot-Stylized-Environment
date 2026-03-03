@tool
extends MultiMeshInstance3D

@export_group("Dependencies")
@export var terrain_node: MeshInstance3D
@export var mask_texture: Texture2D
@export var density: int = 10000

@export_group("Global Mapping")
@export var total_terrain_size: Vector2 = Vector2(40.0, 40.0)
@export var total_terrain_center: Vector3 = Vector3.ZERO

@export_group("Randomization")
@export var min_scale: float = 0.8
@export var max_scale: float = 1.3
@export var slope_alignment: float = 1.0
## How strictly the mask affects edge size (higher = sharper falloff).
@export var edge_falloff_strength: float = 1.0

@export_group("Controls")
@export var generate: bool = false:
	set(val):
		if val: 
			_populate_with_edge_scaling()
			generate = false

func _populate_with_edge_scaling():
	if not multimesh or not terrain_node or not mask_texture:
		return

	var mesh = terrain_node.get_mesh()
	var global_xform = terrain_node.global_transform
	var aabb = mesh.get_aabb()
	
	# Calculate world boundaries for the 20m quadrant
	var world_min = global_xform * aabb.position
	var world_max = global_xform * (aabb.position + aabb.size)
	var real_min = Vector3(min(world_min.x, world_max.x), min(world_min.y, world_max.y), min(world_min.z, world_max.z))
	var real_max = Vector3(max(world_min.x, world_max.x), max(world_min.y, world_max.y), max(world_min.z, world_max.z))

	var img = mask_texture.get_image()
	if img.is_compressed(): img.decompress()
	var img_size = img.get_size()
	
	var space_state = terrain_node.get_world_3d().direct_space_state
	var rng = RandomNumberGenerator.new()
	rng.randomize()

	multimesh.instance_count = density
	var valid_count = 0
	
	var global_min_x = total_terrain_center.x - (total_terrain_size.x / 2.0)
	var global_min_z = total_terrain_center.z - (total_terrain_size.y / 2.0)

	for i in range(density):
		var x = rng.randf_range(real_min.x, real_max.x)
		var z = rng.randf_range(real_min.z, real_max.z)
		
		# Map to Global UV for the 40m total area
		var uv_x = (x - global_min_x) / total_terrain_size.x
		var uv_z = (z - global_min_z) / total_terrain_size.y
		
		if uv_x < 0 or uv_x > 1 or uv_z < 0 or uv_z > 1: continue
		
		var pixel = img.get_pixel(
			clamp(int(uv_x * (img_size.x - 1)), 0, img_size.x - 1), 
			clamp(int(uv_z * (img_size.y - 1)), 0, img_size.y - 1)
		)
		
		# 1. SCALE CALCULATION BASED ON MASK
		# Invert the Red channel: 0 red (black) = 1.0 scale, 1.0 red = 0.0 scale
		var mask_multiplier = clamp(1.0 - pixel.r, 0.0, 1.0)
		mask_multiplier = pow(mask_multiplier, edge_falloff_strength)
		
		# If the spot is too "Red", don't plant anything at all
		if mask_multiplier < 0.1: continue

		var ray_origin = Vector3(x, real_max.y + 5.0, z)
		var ray_end = Vector3(x, real_min.y - 5.0, z)
		var query = PhysicsRayQueryParameters3D.create(ray_origin, ray_end)
		var result = space_state.intersect_ray(query)

		if result:
			var normal = result.normal.lerp(Vector3.UP, 1.0 - slope_alignment).normalized()
			var xform = Transform3D()
			
			# Align to Normal
			xform.basis.y = normal
			xform.basis.x = -xform.basis.z.cross(normal).normalized()
			xform.basis.z = xform.basis.x.cross(normal).normalized()
			
			# Apply Random Rotation
			xform = xform.rotated_local(Vector3.UP, rng.randf_range(0, TAU))
			
			# 2. COMBINE RANDOM SCALE WITH MASK MULTIPLIER
			var random_s = rng.randf_range(min_scale, max_scale)
			var final_scale = random_s * mask_multiplier
			xform = xform.scaled_local(Vector3.ONE * final_scale)
			
			xform.origin = result.position
			
			multimesh.set_instance_transform(valid_count, xform)
			valid_count += 1

	multimesh.visible_instance_count = valid_count
	print("Populated Quadrant with Edge Scaling: ", valid_count)
