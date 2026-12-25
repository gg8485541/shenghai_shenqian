extends RefCounted

var path:String
var volume=80
var fullscreen=false
var shake=true
var auto_graft=true
var mild_gore=false

func _init(file="user://preferences.cfg"):
	path=file
	var cfg=ConfigFile.new()
	if cfg.load(path)==OK:
		volume=clampi(int(cfg.get_value("game","volume",volume)),0,100)
		for key in ["fullscreen","shake","auto_graft","mild_gore"]:
			set(key,bool(cfg.get_value("game",key,get(key))))

func apply_audio():
	AudioServer.set_bus_volume_db(0,linear_to_db(maxf(.001,volume*.01)))
	AudioServer.set_bus_mute(0,volume==0)

func apply_window():
	var mode=DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
	if DisplayServer.window_get_mode()!=mode:
		DisplayServer.window_set_mode(mode)

func save():
	var cfg=ConfigFile.new()
	for key in ["volume","fullscreen","shake","auto_graft","mild_gore"]:
		cfg.set_value("game",key,get(key))
	return cfg.save(path)
