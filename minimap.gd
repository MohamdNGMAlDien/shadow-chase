extends Control
# خريطة الصياد المصغرة: يظهر عليها من ليس في مخبأ أثناء الإنصات

const CELL: float = 8.0
const WorldScript = preload("res://world.gd")

var main


func _process(_delta: float) -> void:
	var game = main.game
	var id: int = multiplayer.get_unique_id() if main.touch.visible else 0
	visible = game.active and not game.over and game.wait_left <= 0.0 and id != 0 and id == game.hunter_id
	if visible:
		queue_redraw()


func _draw() -> void:
	var game = main.game
	var origin := Vector2(size.x - WorldScript.WIDTH * CELL - 20.0, 185.0)
	draw_rect(Rect2(origin, Vector2(WorldScript.WIDTH, WorldScript.DEPTH) * CELL), Color(0, 0, 0, 0.55))
	for area in WorldScript.AREAS:
		var rect: Rect2i = area[0]
		draw_rect(Rect2(origin + Vector2(rect.position) * CELL, Vector2(rect.size) * CELL), Color(0.55, 0.57, 0.65, 0.75))
	for player in main.players.get_children():
		var id: int = int(str(player.name))
		var point: Vector2 = origin + Vector2(player.position.x, player.position.z) * CELL
		if id == game.hunter_id:
			var forward: Vector3 = Vector3(0, 0, -1).rotated(Vector3.UP, player.model.rotation.y)
			draw_circle(point, 6.0, Color(1.0, 0.2, 0.2))
			draw_line(point, point + Vector2(forward.x, forward.z) * 16.0, Color(1.0, 0.2, 0.2), 3.0)
		elif game.reveal_left > 0.0 and player.hidden_in == null and not game.is_done(id):
			draw_circle(point, 6.0, Color(1.0, 0.9, 0.1))
