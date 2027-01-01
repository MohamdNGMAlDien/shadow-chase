extends RefCounted
# طريقة الاتصال في مكان واحد. اللعبة تستعمل واجهة Godot للشبكة،
# فإضافة الأونلاين لاحقاً تعني إرجاع نوع آخر من MultiplayerPeer من هنا

const Balance = preload("res://config/balance.gd")
const PORT: int = 7777


static func offline() -> MultiplayerPeer:
	return OfflineMultiplayerPeer.new()


# يعيد null عند الفشل
static func host() -> MultiplayerPeer:
	var peer := ENetMultiplayerPeer.new()
	if peer.create_server(PORT, Balance.MAX_VICTIMS) != OK:
		return null
	return peer


static func join(address: String) -> MultiplayerPeer:
	var peer := ENetMultiplayerPeer.new()
	if peer.create_client(address, PORT) != OK:
		return null
	return peer


# مهلة أطول قبل اعتبار الطرف منقطعاً، فتحتمل اللعبة مكالمة قصيرة
static func patient(api: MultiplayerAPI, id: int) -> void:
	var peer = api.multiplayer_peer
	if peer is ENetMultiplayerPeer and peer.get_peer(id) != null:
		peer.get_peer(id).set_timeout(32, Balance.DROP_MIN_MS, Balance.DROP_MAX_MS)


static func is_hosting(api: MultiplayerAPI) -> bool:
	return api.multiplayer_peer is ENetMultiplayerPeer and api.is_server()


# عناوين الشبكة المحلية لهذا الهاتف
static func local_addresses() -> Array[String]:
	var addresses: Array[String] = []
	for address in IP.get_local_addresses():
		if address.begins_with("192.168.") or address.begins_with("10.") or address.begins_with("172."):
			addresses.append(address)
	return addresses
