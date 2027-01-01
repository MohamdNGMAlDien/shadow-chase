extends RefCounted
# يبني مجسم شخصية من معرّف شكلها: النموذج واللون، ويخفي الأسلحة

const Catalog = preload("res://config/catalog.gd")
const RECOLOR = preload("res://player/recolor.gdshader")
const HIDDEN: Array = ["Knife", "Crossbow", "Throwable", "Axe", "Shield", "Mug", "Spellbook", "Wand", "Staff"]


static func build(id: String) -> Node3D:
	var entry: Dictionary = Catalog.look(id)
	var scene: PackedScene = load("res://characters/" + entry["model"] + ".glb")
	var character: Node3D = scene.instantiate()
	var wash: Color = entry["wash"]
	for mesh in character.find_children("*", "MeshInstance3D", true, false):
		for word in HIDDEN:
			if str(mesh.name).contains(word):
				mesh.visible = false
		if wash == Color.WHITE or not mesh.visible:
			continue
		for surface in mesh.mesh.get_surface_count():
			var material: Material = mesh.get_active_material(surface)
			if material is BaseMaterial3D and material.albedo_texture != null:
				var dyed := ShaderMaterial.new()
				dyed.shader = RECOLOR
				dyed.set_shader_parameter("albedo_texture", material.albedo_texture)
				dyed.set_shader_parameter("wash", wash)
				mesh.set_surface_override_material(surface, dyed)
	var found: Array[Node] = character.find_children("*", "AnimationPlayer", true, false)
	if found.size() > 0 and found[0].has_animation("Idle"):
		found[0].get_animation("Idle").loop_mode = Animation.LOOP_LINEAR
		found[0].autoplay = "Idle"
	return character
