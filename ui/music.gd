extends AudioStreamPlayer
# موسيقى الواجهة: هادئة في الخلفية، وتخفت حتى تتوقف أثناء المباراة

const Settings = preload("res://data/settings.gd")
const STREAM: AudioStreamOggVorbis = preload("res://music/menu.ogg")
const LOUDNESS: float = -16.0   # أخفض من أصوات اللعبة
const SILENT: float = -60.0
const FADE: float = 60.0        # ديسيبل في الثانية

static var _resume_at: float = 0.0   # تكمل من مكانها بعد العودة للقائمة

var wanted: bool = true


func _ready() -> void:
	var track: AudioStreamOggVorbis = STREAM.duplicate()
	track.loop = true
	stream = track
	volume_db = SILENT
	play(_resume_at)


func _process(delta: float) -> void:
	var on: bool = wanted and Settings.music
	volume_db = move_toward(volume_db, LOUDNESS if on else SILENT, FADE * delta)
	stream_paused = not on and volume_db <= SILENT


func _exit_tree() -> void:
	_resume_at = get_playback_position()
