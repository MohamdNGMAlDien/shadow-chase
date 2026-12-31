extends RefCounted
# هل يرى الصياد لاعباً؟ مخروط المصباح، والجدران تحجب دائماً

const Balance = preload("res://config/balance.gd")


static func sees(space: PhysicsDirectSpaceState3D, hunter, player) -> bool:
	var offset: Vector3 = player.position - hunter.position
	offset.y = 0.0
	var distance: float = offset.length()
	if distance > Balance.VIEW_RANGE:
		return false
	if distance > Balance.CLOSE_SIGHT:
		var forward: Vector3 = Vector3(0, 0, -1).rotated(Vector3.UP, hunter.model.rotation.y)
		if forward.angle_to(offset) > deg_to_rad(Balance.VIEW_ANGLE):
			return false
	# المنحني أخفض، فتحجبه الحواجز المنخفضة
	var height: float = 0.55 if player.is_crouching else 1.3
	var eye: Vector3 = hunter.position + Vector3(0, 1.4, 0)
	var query := PhysicsRayQueryParameters3D.create(eye, player.position + Vector3(0, height, 0), 1)
	return space.intersect_ray(query).is_empty()
