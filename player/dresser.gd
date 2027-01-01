extends RefCounted
# يبني مجسم شخصية من معرّف شكلها: النموذج واللون، ويخفي الأسلحة

const Catalog = preload("res://config/catalog.gd")
const HIDDEN: Array = ["Knife", "Crossbow", "Throwable", "Axe", "Shield", "Mug", "Spellbook", "Wand", "Staff"]


static func build(id: String) -> Node3D:
	var entry: Dictionary = Catalog.look(id)
	var scene: PackedScene = load("res://characters/" + entry["model"] + ".glb")
	var character: Node3D = scene.instantiate()
	var tint: Color = entry["tint"]
	for mesh in character.find_children("*", "MeshInstance3D", true, false):
		for word in HIDDEN:
			if str(mesh.name).contains(word):
				mesh.visible = false
		if tint == Color.WHITE:
			continue
		for surface in mesh.mesh.get_surface_count():
			var material: Material = mesh.get_active_material(surface)
			if material is BaseMaterial3D:
				var copy: BaseMaterial3D = material.duplicate()
				copy.albedo_color = material.albedo_color * tint
				mesh.set_surface_override_material(surface, copy)
	var found: Array[Node] = character.find_children("*", "AnimationPlayer", true, false)
	if found.size() > 0 and found[0].has_animation("Idle"):
		found[0].get_animation("Idle").loop_mode = Animation.LOOP_LINEAR
		found[0].autoplay = "Idle"
	return character
