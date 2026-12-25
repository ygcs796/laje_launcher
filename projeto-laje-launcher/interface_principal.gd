extends Control

@onready var grid_container = $HFlowContainer
var base_dir := OS.get_executable_path().get_base_dir()
var pid := -1

func _ready():
	if OS.has_feature("editor"):
		base_dir = ProjectSettings.globalize_path("res://")  # teste no editor: JSON na raiz do projeto
	else:
		base_dir = OS.get_executable_path().get_base_dir()

	var games := _scan_games()
	if games.is_empty():
		_show_error("Nenhum jogo encontrado em games/")
		return

	for g in games:
		var btn := Button.new()
		btn.text = g.name
		btn.custom_minimum_size = Vector2(300, 300)
		btn.expand_icon = true
		btn.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		btn.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP

		var img := Image.load_from_file(g.icon)
		if img:
			btn.icon = ImageTexture.create_from_image(img)
		else:
			btn.text += "\n(ícone não encontrado)"

		btn.pressed.connect(_launch.bind(g.exe))
		grid_container.add_child(btn)

	if grid_container.get_child_count() > 0:
		grid_container.get_child(0).grab_focus()

func _show_error(msg: String):
	var l := Label.new()
	l.text = msg
	l.add_theme_font_size_override("font_size", 28)
	grid_container.add_child(l)

func _scan_games() -> Array:
	var result: Array = []
	var games_dir := base_dir.path_join("games")
	
	if not DirAccess.dir_exists_absolute(games_dir):
		_show_error("Pasta 'games' não encontrada em:\n" + games_dir)
		return result
		
	var folders := DirAccess.get_directories_at(games_dir) # lista de todas as pastas dentro de games/
	folders.sort() # colocando as pastas em ordem alfabética
	
	for folder in folders:
		var game_path := games_dir.path_join(folder)
		var json_path := game_path.path_join("laje.json")

		if not FileAccess.file_exists(json_path):
			continue # ignorando pastas que não tem o arquivo 'laje.json'
		
		var data = JSON.parse_string(FileAccess.get_file_as_string(json_path))
		# verificação do formato do arquivo json.
		if typeof(data) != TYPE_DICTIONARY or not data.has("name") or not data.has("exe"):
			push_warning("laje.json invalido em: " + json_path)
			continue
		
		# se tudo der certo, colocar as informações do jogo no array
		result.append({
			"name": data.name,
			"exe": game_path.path_join(data.exe),
			"icon": game_path.path_join(data.icon)
		})
	
	return result 

func _launch(exe: String):
	if not FileAccess.file_exists(exe):
		_show_error("Não achei: " + exe)
		return
	var dir = exe.get_base_dir().replace("/", "\\")
	var file = exe.get_file()
	pid = OS.create_process("cmd.exe", ["/c", "cd /d \"%s\" && \"%s\"" % [dir, file]])
	if pid > 0:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_MINIMIZED)

func _process(_delta):
	if pid > 0 and not OS.is_process_running(pid):
		pid = -1
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
