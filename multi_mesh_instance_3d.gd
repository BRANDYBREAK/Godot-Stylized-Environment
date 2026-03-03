
extends MultiMeshInstance3D
@export var target_mesh : Node3D

func _ready() -> void:
	if not multimesh : return
	
	multimesh.use_colors = true
	
	if target_mesh is MeshInstance3D:
		var mdt = MeshDataTool.new()
		
		mdt.create_from_surface(target_mesh.mesh,0)
		for i in multimesh.instance_count:
			var pos  = multimesh.get_instance_transform(i).origin
	
