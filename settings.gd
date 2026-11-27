extends RefCounted
# Player preferences (presentation only; no battle rule depends on them).
const DEFAULT_PATH:="user://settings.cfg"
const SPEEDS:=[1.0,2.0,3.0]
const HUD_SIZES := [85, 100, 115]
const TEMPOS := ["original", "quick"] # original = decoded FS.exe pacing; quick = compressed presentation
var path:=DEFAULT_PATH
var sfx_volume:=1.0   # 0..1, battle and story sound effects
var music_volume:=1.0 # 0..1, looping story sounds
var speed:=1.0
var tempo:="original"
var grid:=false
var threat:=false
var pixel_zoom := false
var hud_size := 100
var slot:=1

func load_from(file_path:String=DEFAULT_PATH):
	path=file_path
	var config=ConfigFile.new()
	if config.load(path)!=OK:return
	sfx_volume=clampf(float(config.get_value("audio","sfx",1.0)),0,1)
	music_volume=clampf(float(config.get_value("audio","music",1.0)),0,1)
	var stored=float(config.get_value("battle","speed",1.0))
	speed=stored if stored in SPEEDS else 1.0
	tempo=str(config.get_value("battle","tempo","original"))
	if tempo not in TEMPOS:tempo="original"
	grid=bool(config.get_value("view","grid",false))
	threat=bool(config.get_value("view","threat",false))
	pixel_zoom = bool(config.get_value("view", "pixel_zoom", false))
	var saved_hud_size := int(config.get_value("view", "hud_size", 100))
	hud_size = saved_hud_size if saved_hud_size in HUD_SIZES else 100
	slot=clampi(int(config.get_value("save","slot",1)),1,5)

func save() -> bool:
	var config=ConfigFile.new()
	config.set_value("audio","sfx",sfx_volume);config.set_value("audio","music",music_volume)
	config.set_value("battle","speed",speed);config.set_value("battle","tempo",tempo)
	config.set_value("view","grid",grid);config.set_value("view","threat",threat)
	config.set_value("view", "pixel_zoom", pixel_zoom)
	config.set_value("view", "hud_size", hud_size)
	config.set_value("save","slot",slot)
	return config.save(path)==OK

static func ensure_bus(bus_name:String) -> int:
	var index=AudioServer.get_bus_index(bus_name)
	if index==-1:
		AudioServer.add_bus();index=AudioServer.bus_count-1;AudioServer.set_bus_name(index,bus_name);AudioServer.set_bus_send(index,"Master")
	return index

func apply_audio():
	for pair in [["SFX",sfx_volume],["Music",music_volume]]:
		var index=ensure_bus(pair[0])
		AudioServer.set_bus_mute(index,pair[1]<=0.001)
		AudioServer.set_bus_volume_db(index,linear_to_db(maxf(pair[1],0.001)))
