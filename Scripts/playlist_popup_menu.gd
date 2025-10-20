extends PopupMenu

signal play
signal play_next
signal edit

const PLAY_IDX = 0
const PLAY_NEXT_IDX = 1
const EDIT_IDX = 2

var playlist_name:String

func _on_id_pressed(id: int) -> void:
	if id == PLAY_IDX:
		emit_signal("play", playlist_name, true)
	if id == PLAY_NEXT_IDX:
		emit_signal("play_next", playlist_name)
	if id == EDIT_IDX:
		emit_signal("edit", playlist_name)
