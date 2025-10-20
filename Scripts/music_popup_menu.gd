extends PopupMenu

signal play
signal play_next
signal add_to_queue
signal add_to_playlist

const PLAY_IDX = 0
const PLAY_NEXT_IDX = 1
const ADD_TO_QUEUE_IDX = 2
const ADD_TO_PLAYLIST_IDX = 3

var music_path:String

func _on_id_pressed(id: int) -> void:
	if id == PLAY_IDX:
		emit_signal("play", music_path, true)
	if id == PLAY_NEXT_IDX:
		emit_signal("play_next", music_path)
	if id == ADD_TO_QUEUE_IDX:
		emit_signal("add_to_queue", music_path)
	if id == ADD_TO_PLAYLIST_IDX:
		emit_signal("add_to_playlist", music_path)
