extends Node
## Som ambiente (paragem de táxi) em loop. Registado como Autoload "AudioManager",
## por isso não reinicia quando a cena é recarregada e continua durante a pausa.

const MUSIC_PATH := "res://assets/music/son_de_ambiente.ogg"
const VOLUME_DB := -6.0

var muted := false
var _player: AudioStreamPlayer

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_player = AudioStreamPlayer.new()
	_player.name = "AmbientPlayer"
	_player.bus = "Master"
	_player.volume_db = VOLUME_DB
	var stream := load(MUSIC_PATH)
	if stream == null:
		push_warning("AudioManager: não foi possível carregar %s" % MUSIC_PATH)
		return
	if stream is AudioStreamOggVorbis:
		stream.loop = true
	_player.stream = stream
	add_child(_player)
	_player.play()

func toggle_mute() -> bool:
	set_muted(not muted)
	return muted

func set_muted(value: bool) -> void:
	muted = value
	if is_instance_valid(_player):
		_player.stream_paused = muted
