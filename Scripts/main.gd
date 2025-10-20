extends Control

const MOUSE_MOVEMENT_TOLERANCE := 1.0

var music_position_float := 0.0 #position of music when paused to set so we can resume 
var music_slider_drag := false #whether the slider for the music is being dragged or not
var mouse_moving := false #whether the mouse is being moved or not
var music_current = 0 #current music position in minutes:seconds
var music_end = 0 #full music length in minutes:seconds
var music_name #current song name
var music_files := {} #file data of playable songs
var playlist_list := {"Favorites":{}} #dictionary of playlists
var queue := [] #queue of songs to play
var song_to_add_to_playlist := "" #string containing the path of the song
var playlist_to_edit := {} #dictionary that gets the edited playlist data and changes to old playlist data to it
var playlist_to_edit_name := "" #string containing the key(name) of the playlist that is being edited

func _ready() -> void:
	if !FileAccess.file_exists("user://music_library.json"):
		save_music_library() #if the file doesn't exist, create it with function
	music_files = load_music_library() #loads playable songs, gets json if exists
	show_music_list() #shows music in music tab
	playlist_list = load_playlists() #loads any playlists
	show_playlists() #shows playlists in playlist tab
	
	%PlaylistContainer/Favorites/PlaylistMenuBar/Options.playlist_name = "Favorites"
	%PlaylistContainer/Favorites/PlaylistMenuBar/Options.connect("play", play_playlist)
	%PlaylistContainer/Favorites/PlaylistMenuBar/Options.connect("play_next", play_playlist_next)
	%PlaylistContainer/Favorites/PlaylistMenuBar/Options.connect("edit", edit_playlist)

func load_music_library():
	var path = "user://music_library.json"
	if FileAccess.file_exists(path):
		var file = FileAccess.open(path, FileAccess.READ)
		var data = file.get_as_text()
		file.close()
		var parse_result = JSON.parse_string(data)
		if parse_result == null: #if null json, return empty
			return {}
		if typeof(parse_result) != TYPE_DICTIONARY:
			#if it's not a dictionary, something went wrong
			#but won't error, instead it'll return empty
			print("JSON parsing error")
			return {}
		if parse_result.get("files"): #if files exists in dictionary
			var data_received = parse_result.files
			if typeof(data_received) == TYPE_DICTIONARY:
				return data_received
	return {}

func load_playlists():
	var path = "user://music_library.json"
	if FileAccess.file_exists(path):
		var file = FileAccess.open(path, FileAccess.READ)
		var data = file.get_as_text()
		file.close()
		var parse_result = JSON.parse_string(data)
		if typeof(parse_result) != TYPE_DICTIONARY:
			#if it's not a dictionary, something went wrong
			#but won't error, instead it'll return empty
			print("JSON parsing error")
			return {}
		if parse_result.get("playlists") != null:
			var data_received = parse_result.playlists
			if typeof(data_received) == TYPE_DICTIONARY:
				return data_received
		return {"Favorites":{}}
	return {"Favorites":{}}

func show_music_list():
	for music in music_files:
		var file_path = music_files[music]["path"]
		if %MusicContainer.get_child_count() == 0:
			add_song_to_list(music, file_path)
		else:
			var not_in_list = true
			for node in %MusicContainer.get_children():
				var node_name_check = music.replace(".", "_")
				node_name_check = node_name_check.replace(":", "_")
				node_name_check = node_name_check.replace("@", "_")
				node_name_check = node_name_check.replace("/", "_")
				node_name_check = node_name_check.replace("\"", "_")
				node_name_check = node_name_check.replace("%", "_")
				if node.name == node_name_check:
					not_in_list = false
					break
			if not_in_list:
				add_song_to_list(music, file_path)

func add_song_to_list(file_name: String, file_path: String):
	var music_item = HBoxContainer.new()
	music_item.set_name(file_name) #sets name as title
	music_item.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var music_item_name = Label.new()
	music_item_name.text = file_name #sets text as title
	music_item_name.custom_minimum_size = Vector2(1000, 0)
	music_item.add_child(music_item_name)
	var music_item_options = MenuBar.new()
	var popup_options = PopupMenu.new()
	popup_options.set_name("Options")
	popup_options.add_item("Play")
	popup_options.add_item("Play Next")
	popup_options.add_item("Add to Queue")
	popup_options.add_item("Add to Playlist")
	popup_options.set_script(load("res://Scripts/music_popup_menu.gd"))
	popup_options.music_path = file_path
	popup_options.connect("id_pressed", popup_options._on_id_pressed)
	popup_options.connect("play", load_song)
	popup_options.connect("play_next", load_song_next)
	popup_options.connect("add_to_queue", load_song_to_queue)
	popup_options.connect("add_to_playlist", add_to_playlist)
	music_item_options.add_child(popup_options)
	music_item.add_child(music_item_options)
	%MusicContainer.add_child(music_item)

func get_filename_from_path(path: String):
	if path.find("/") != -1:
		path = path.erase(path.find("/"), path.rfind("/")+1) #erases path info from string
	#each if statement returns without their respective format in the string
	if path.to_lower().ends_with(".mp3"):
		return path.erase(path.to_lower().find(".mp3"), path.length())
	if path.to_lower().ends_with(".ogg"):
		return path.erase(path.to_lower().find(".ogg"), path.length())
	if path.to_lower().ends_with(".wav"):
				return path.erase(path.to_lower().find(".wav"), path.length())
	return path #otherwise, just return the file without the path

func show_playlists():
	for playlist_name in playlist_list:
		if playlist_name != "Favorites":
			var not_in_list = true
			for playlist_node in %PlaylistContainer.get_children():
				if playlist_node.get_node("Label").text == playlist_name:
					not_in_list = false
					break #breaks the for loop for checking the playlists shown
			if not_in_list: 
				var new_playlist_node = %PlaylistContainer/Favorites.duplicate()
				new_playlist_node.set_name(playlist_name)
				new_playlist_node.get_node("Label").text = playlist_name
				var options = new_playlist_node.get_node("PlaylistMenuBar").get_node("Options")
				options.playlist_name = playlist_name
				options.connect("play", play_playlist)
				options.connect("play_next", play_playlist_next)
				options.connect("edit", edit_playlist)
				%PlaylistContainer.add_child(new_playlist_node)
				var add_to_playlist_check = $AddToPlaylistDialog/AddToPlaylistContainer/Favorites.duplicate()
				add_to_playlist_check.set_name(playlist_name)
				add_to_playlist_check.text = playlist_name
				$AddToPlaylistDialog/AddToPlaylistContainer.add_child(add_to_playlist_check)

func _on_scan_files_button_pressed():
	$FileDialog.popup() #open file dialog
	$FileDialog.file_mode = FileDialog.FILE_MODE_OPEN_DIR #file dial only able to open folders
	if $FileDialog.is_connected("file_selected", _on_file_dialog_file_selected): #if other signal is connected
		$FileDialog.disconnect("file_selected", _on_file_dialog_file_selected) #disconnect old signal
		$FileDialog.connect("dir_selected", _on_folder_selected) #connect new signal
	elif !$FileDialog.is_connected("dir_selected", _on_folder_selected): #else if the signal isn't connected
		$FileDialog.connect("dir_selected", _on_folder_selected) #connect signal

func _on_folder_selected(path):
	var dir = DirAccess.open(path)
	if dir:
		dir.list_dir_begin()
		var file_path = dir.get_next()
		while file_path != "":
			if file_path.to_lower().ends_with(".mp3") or \
			file_path.to_lower().ends_with(".ogg") or \
			file_path.to_lower().ends_with(".wav"):
				var music_file_name = get_filename_from_path(file_path)
				if !music_files.keys().has(music_file_name):
					var music_path = {"path":path+"/"+file_path}
					music_files[music_file_name] = music_path
				save_music_library()
			file_path = dir.get_next()
		dir.list_dir_end()
	save_music_library()

func save_music_library():
	var data = { #dictionary of data
		"files": music_files, #key for music file dictionaries
		"playlists": playlist_list #key for playlist dictionaries
	}
	var file = FileAccess.open("user://music_library.json", FileAccess.WRITE) #creates file if it doesn't exist, gets it and writes to it
	file.store_string(JSON.stringify(data)) #stores the data dictionary that was created
	file.close()
	music_current = 0 #resets values
	%SongTimeSlider.value = 0
	show_music_list() #reload music list
	show_playlists() #reload playlists

func _process(_delta: float) -> void:
	if $AudioStreamPlayer.playing: #while the stream is playing
		%currentPosition.text = "  " + convert_time($AudioStreamPlayer.get_playback_position()) + " " #ui text
		%SongTimeSlider.value = $AudioStreamPlayer.get_playback_position()
	else: #if the stream isn't playing
		%PlayPauseButton.text = "Play" #set text to play (when pressed, will play music again)
	if music_slider_drag: #if the music slider is being dragged
		if Input.get_last_mouse_velocity().length() <= MOUSE_MOVEMENT_TOLERANCE: #if the mouse hasn't been moving for awhile
			mouse_moving = false #mouse isn't moving
		else: #if the mouse HAS been moving
			mouse_moving = true #mouse is moving

func convert_time(time: float):
	var seconds = int(time) % 60
	@warning_ignore("integer_division")
	var minutes = (int(time) / 60) % 60
	@warning_ignore("integer_division")
	var hours = (int(time) / 60 / 60) % 24
	
	if hours == 0: #if it doesn't have any hours
		return str(minutes).pad_zeros(2) + ":" + str(seconds).pad_zeros(2) #omit hours
	return str(hours) + ":" + str(minutes).pad_zeros(2) + ":" + str(seconds).pad_zeros(2)

func _on_open_file_button_pressed() -> void:
	$FileDialog.popup() #open file dialog
	$FileDialog.file_mode = FileDialog.FILE_MODE_OPEN_FILE #file dialog only able to open files
	if $FileDialog.is_connected("dir_selected", _on_folder_selected): #if other signal is connected
		$FileDialog.disconnect("dir_selected", _on_folder_selected) #disconnect old signal
		$FileDialog.connect("file_selected", _on_file_dialog_file_selected) #connect new signal
	elif !$FileDialog.is_connected("file_selected", _on_file_dialog_file_selected): #else if signal isn't connected
		$FileDialog.connect("file_selected", _on_file_dialog_file_selected) #connect signal

func _on_file_dialog_file_selected(path: String) -> void:
	var music_file_name = get_filename_from_path(path)
	if !music_files.keys().has(music_file_name):
		var music_path = {"path":path}
		music_files[music_file_name] = music_path
	save_music_library()
	load_song(path)

func load_song(path: String, clear := false): #loads a song to the stream to be played
	if clear: #if pressed play using options, then clear queue and add new song(s)
		queue.clear()
		queue.push_front(path)
		load_queue()
	$AudioStreamPlayer.stream = load_music_data(path)
	music_name = get_filename_from_path(path)
	%songPath.text = music_name
	%PlayPauseButton.text = "Play"
	%currentPosition.text = "  " + convert_time($AudioStreamPlayer.get_playback_position()) + " "
	%endTime.text = " " + convert_time($AudioStreamPlayer.stream.get_length()) + "  "
	%SongTimeSlider.max_value = $AudioStreamPlayer.stream.get_length()
	music_current = 0
	music_position_float = 0
	%SongTimeSlider.value = 0

func load_song_next(path: String): #loads a song to the queue to be played next
	queue.push_front(path) #push front = adds to beginning of the array
	load_queue()

func load_song_to_queue(path: String): #loads a song to the queue at the end of the queue
	queue.push_back(path) #push back = adds at the end of the array
	load_queue()

func load_queue():
	print(queue) #make queue ui, load ui with this function
	if !$AudioStreamPlayer.stream: #if there's NOT a stream (playing or paused)
		load_next_in_queue() #then play the next song in the queue

func load_next_in_queue(): #plays the next song in the queue
	if queue.size() != 0: #if the queue isn't empty
		load_song(queue.pop_front()) #load the next song in the queue and delete it from the queue

func _on_audio_stream_player_finished() -> void: #when the stream is finished
	if queue.size() != 0: #if the queue isn't empty
		load_next_in_queue() #load the next song in the queue
		$AudioStreamPlayer.play(music_position_float) #play the loaded song from the start (mpf should be 0.0)
		%PlayPauseButton.text = "Pause"

func load_music_data(path):
	var file = FileAccess.open(path, FileAccess.READ)
	var sound = AudioStreamMP3.new()
	sound.data = file.get_buffer(file.get_length())
	return sound

func _on_play_pause_button_pressed() -> void:
	if $AudioStreamPlayer.playing:
		music_position_float = $AudioStreamPlayer.get_playback_position()
		$AudioStreamPlayer.stop()
		%PlayPauseButton.text = "Play"
	else:
		$AudioStreamPlayer.play(music_position_float)
		%PlayPauseButton.text = "Pause"

func _on_song_time_slider_drag_started() -> void:
	music_slider_drag = true

func _on_song_time_slider_drag_ended(_value_changed: bool) -> void:
	music_slider_drag = false
	%PlayPauseButton.text = "Pause"

func _on_song_time_slider_value_changed(value: float) -> void:
	if music_slider_drag && mouse_moving:
		music_position_float = value
		$AudioStreamPlayer.play(value)
		%PlayPauseButton.text = "Pause"
	elif music_slider_drag:
		$AudioStreamPlayer.stop()
		music_position_float = value
		%PlayPauseButton.text = "Play"

func _input(event):
	if event is InputEventMouseButton:
		if !event.pressed && music_slider_drag:
				music_slider_drag = false
				$AudioStreamPlayer.play(music_position_float)
				%PlayPauseButton.text = "Pause"

func _on_create_new_playlist_button_pressed() -> void:
	#opens create new playlist menu
	%CreateNewPlaylistDialog.visible = true

func _on_create_playlist_button_pressed() -> void:
	#calls the function that adds a new playlist and 
	#hides the create new playlist menu
	var playlist_name = %CreatePlaylistTextEdit.text
	add_new_playlist(playlist_name)
	%CreatePlaylistTextEdit.text = ""

func add_new_playlist(playlist_name: String):
	#adds a new playlist to the list
	#must get array of keys and look for string inside of it
	if !playlist_list.keys().has(playlist_name):
		playlist_list[playlist_name] = {}
		save_music_library()

func add_to_playlist(file_name: String):
	song_to_add_to_playlist = file_name
	$AddToPlaylistDialog.visible = true

func play_playlist(playlist_name: String, clear:= false):
	if clear:
		queue.clear()
	for key in playlist_list[playlist_name]:
		queue.append(key)
	load_next_in_queue()

func play_playlist_next(playlist_name: String):
	for key in playlist_list[playlist_name]:
		load_song_next(key)

func edit_playlist(playlist_name: String):
	if playlist_list[playlist_name] != {}:
		playlist_to_edit_name = playlist_name
		for music_path in playlist_list[playlist_name]:
			var node = HBoxContainer.new()
			node.editor_description = music_path
			var label = Label.new()
			var up_button = Button.new()
			var down_button = Button.new()
			up_button.size_flags_horizontal = 2
			down_button.size_flags_horizontal = 2
			label.text = get_filename_from_path(music_path)
			label.custom_minimum_size = Vector2(500,0)
			up_button.text = "↑"
			down_button.text = "↓"
			up_button.connect("pressed", _on_up_button_pressed)
			down_button.connect("pressed", _on_down_button_pressed)
			up_button.focus_mode = 0
			down_button.focus_mode = 0
			node.add_child(label)
			node.add_child(up_button)
			node.add_child(down_button)
			$EditPlaylistDialog/EditPlaylistContainer.add_child(node)
		$EditPlaylistDialog.visible = true
	else:
		print("No songs in playlist. Add songs first, then edit the order!")

func _on_up_button_pressed():
	for hboxcontainer in $EditPlaylistDialog/EditPlaylistContainer.get_children():
		if hboxcontainer.get_child(1).is_pressed(): #up button index is 1 for get_child
			if $EditPlaylistDialog/EditPlaylistContainer.get_child(0) != hboxcontainer:
				$EditPlaylistDialog/EditPlaylistContainer.move_child(hboxcontainer, hboxcontainer.get_index()-1)

func _on_down_button_pressed():
	for hboxcontainer in $EditPlaylistDialog/EditPlaylistContainer.get_children():
		if hboxcontainer.get_child(2).is_pressed(): #down button index is 2 for get_child
			if $EditPlaylistDialog/EditPlaylistContainer.get_child($EditPlaylistDialog/EditPlaylistContainer.get_child_count()-1) != hboxcontainer:
				$EditPlaylistDialog/EditPlaylistContainer.move_child(hboxcontainer, hboxcontainer.get_index()+1)

func _on_create_new_playlist_dialog_confirmed() -> void:
	var playlist_name = %CreatePlaylistTextEdit.text
	add_new_playlist(playlist_name)
	%CreatePlaylistTextEdit.text = ""

func _on_create_new_playlist_dialog_canceled() -> void:
	%CreatePlaylistTextEdit.text = ""

func _on_add_to_playlist_dialog_canceled() -> void:
	song_to_add_to_playlist = ""
	for node in $AddToPlaylistDialog/AddToPlaylistContainer.get_children():
		node.button_pressed = false

func _on_add_to_playlist_dialog_confirmed() -> void:
	for node in $AddToPlaylistDialog/AddToPlaylistContainer.get_children():
		if node.button_pressed:
			add_song_to_playlist(node.text)
			node.button_pressed = false
	song_to_add_to_playlist = ""

func add_song_to_playlist(playlist_name: String):
	for playlist in playlist_list:
		if playlist == playlist_name:
			var num = playlist_list[playlist].size()
			playlist_list[playlist].get_or_add(song_to_add_to_playlist)
			for i in playlist_list[playlist].size():
				if playlist_list[playlist].keys()[i] == song_to_add_to_playlist:
					playlist_list[playlist][song_to_add_to_playlist] = {"index":i}
					break
			if num == playlist_list[playlist].size():
				print("This song is already in the playlist.")
			save_music_library()

func _on_edit_playlist_dialog_canceled() -> void:
	for node in $EditPlaylistDialog/EditPlaylistContainer.get_children():
		node.free()

func _on_edit_playlist_dialog_confirmed() -> void:
	var i = 0.0
	for node in $EditPlaylistDialog/EditPlaylistContainer.get_children():
		var key_name = node.editor_description #is set to the filepath 
		var song_dict = {key_name:null} #song_dict has filepath as key
		var index = i
		for key in song_dict.keys(): #have to use this to get access to new_dict[key]
			song_dict[key] = {"index":index} #have to set it equal to, can't use get or add method
		playlist_to_edit.merge(song_dict) #adds the data of the song_dict to the playlist
		i += 1.0 #next index
	playlist_list[playlist_to_edit_name] = playlist_to_edit #set old playlist to edited playlist
	playlist_to_edit = {} #clear playlist to edit
	save_music_library()
	for node in $EditPlaylistDialog/EditPlaylistContainer.get_children():
		node.free() #clears the edit playlist dialog
