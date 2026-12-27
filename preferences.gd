extends RefCounted

var path:String
var volume=80
var bgm_volume=75
var sfx_volume=90
var muted=false
var fullscreen=false
var shake=true
var auto_graft=true
var mild_gore=false
var blood_level=2
var damage_detail=1
var debris=true
var screen_flash=true

func _init(file="user://preferences.cfg"):
	path=file
	var cfg=ConfigFile.new()
	if cfg.load(path)==OK:
		volume=clampi(int(cfg.get_value("game","volume",volume)),0,100)
		bgm_volume=clampi(int(cfg.get_value("game","bgm_volume",bgm_volume)),0,100)
		sfx_volume=clampi(int(cfg.get_value("game","sfx_volume",sfx_volume)),0,100)
		for key in ["muted","fullscreen","shake","auto_graft","mild_gore","debris","screen_flash"]:
			set(key,bool(cfg.get_value("game",key,get(key))))
		damage_detail=clampi(int(cfg.get_value("game","damage_detail",1)),0,2)
		if cfg.has_section_key("game","blood_level"):
			blood_level=clampi(int(cfg.get_value("game","blood_level",2)),0,2)
		else:
			blood_level=1 if mild_gore else 2

static func blood_level_label(lvl:int) -> String:
	return ["关闭","少量","完整"][clampi(lvl,0,2)]

static func ensure_buses():
	if AudioServer.get_bus_index("BGM")==-1:
		var idx=AudioServer.bus_count
		AudioServer.add_bus(idx)
		AudioServer.set_bus_name(idx,"BGM")
		AudioServer.set_bus_send(idx,"Master")
	if AudioServer.get_bus_index("SFX")==-1:
		var idx=AudioServer.bus_count
		AudioServer.add_bus(idx)
		AudioServer.set_bus_name(idx,"SFX")
		AudioServer.set_bus_send(idx,"Master")
	var sfx_idx=AudioServer.get_bus_index("SFX")
	if sfx_idx>=0 and AudioServer.get_bus_effect_count(sfx_idx)==0:
		var limiter=AudioEffectLimiter.new()
		limiter.ceiling_db=-1.0
		AudioServer.add_bus_effect(sfx_idx,limiter)

func apply_audio():
	ensure_buses()
	AudioServer.set_bus_volume_db(0,linear_to_db(maxf(.001,volume*.01)))
	AudioServer.set_bus_mute(0,volume==0 or muted)
	var bgm_idx=AudioServer.get_bus_index("BGM")
	if bgm_idx>=0:
		AudioServer.set_bus_volume_db(bgm_idx,linear_to_db(maxf(.001,bgm_volume*.01)))
		AudioServer.set_bus_mute(bgm_idx,bgm_volume==0)
	var sfx_idx=AudioServer.get_bus_index("SFX")
	if sfx_idx>=0:
		AudioServer.set_bus_volume_db(sfx_idx,linear_to_db(maxf(.001,sfx_volume*.01)))
		AudioServer.set_bus_mute(sfx_idx,sfx_volume==0)

func apply_window():
	var mode=DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
	if DisplayServer.window_get_mode()!=mode:
		DisplayServer.window_set_mode(mode)

func save():
	var cfg=ConfigFile.new()
	for key in ["volume","bgm_volume","sfx_volume","muted","fullscreen","shake","auto_graft","mild_gore","blood_level","damage_detail","debris","screen_flash"]:
		cfg.set_value("game",key,get(key))
	return cfg.save(path)
