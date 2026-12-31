extends RefCounted
# إعدادات اللاعب على هاتفه: حساسية الكاميرا والصوت والاهتزاز

const PATH: String = "user://settings.cfg"
const SENSITIVITY: Array = [["منخفضة", 0.6], ["متوسطة", 1.0], ["عالية", 1.6]]
const SOUND: Array = [["كامل", 0.0], ["هادئ (غرفة واحدة)", -14.0], ["مغلق", -80.0]]

static var sensitivity: int = 1
static var sound: int = 0
static var vibration: bool = true


static func look_factor() -> float:
	return SENSITIVITY[sensitivity][1]


static func vibrate(milliseconds: int) -> void:
	if vibration:
		Input.vibrate_handheld(milliseconds)


static func apply() -> void:
	AudioServer.set_bus_volume_db(0, SOUND[sound][1])
	AudioServer.set_bus_mute(0, sound == 2)


static func load_data() -> void:
	var file := ConfigFile.new()
	file.load(PATH)
	sensitivity = clampi(file.get_value("settings", "sensitivity", 1), 0, SENSITIVITY.size() - 1)
	sound = clampi(file.get_value("settings", "sound", 0), 0, SOUND.size() - 1)
	vibration = file.get_value("settings", "vibration", true)
	apply()


static func save_data() -> void:
	var file := ConfigFile.new()
	file.set_value("settings", "sensitivity", sensitivity)
	file.set_value("settings", "sound", sound)
	file.set_value("settings", "vibration", vibration)
	file.save(PATH)
