extends Node

const Preferences=preload("res://preferences.gd")

const BGM_TRACKS:={
	"menu":"res://audio/bgm/menu.wav",
	"lab":"res://audio/bgm/lab.wav",
	"reef":"res://audio/bgm/reef.wav",
	"bell":"res://audio/bgm/bell.wav",
	"furnace":"res://audio/bgm/furnace.wav",
	"spire":"res://audio/bgm/spire.wav",
	"chamber":"res://audio/bgm/chamber.wav",
	"endless":"res://audio/bgm/endless.wav",
	"boss":"res://audio/bgm/boss.wav",
	"ending":"res://audio/bgm/ending.wav",
}

var prefs
var bgm_a:AudioStreamPlayer
var bgm_b:AudioStreamPlayer
var active_bgm:AudioStreamPlayer
var bgm_base_db:float=-7.0
var current_track:String=""
var paused_duck:bool=false
var _bgm_cache:Dictionary={}
var _bgm_tween:Tween
var _duck_tween:Tween

static func is_headless_script() -> bool:
	var args=OS.get_cmdline_args()
	return "--script" in args or "-s" in args

func _ready():
	Preferences.ensure_buses()
	bgm_a=AudioStreamPlayer.new()
	bgm_a.bus=&"BGM"
	add_child(bgm_a)
	bgm_b=AudioStreamPlayer.new()
	bgm_b.bus=&"BGM"
	add_child(bgm_b)
	active_bgm=bgm_a
	if not is_headless_script():
		prefs=Preferences.new()
		prefs.apply_audio()

func _ensure_prefs():
	if prefs==null:
		prefs=Preferences.new()

func is_muted() -> bool:
	if prefs!=null:
		return bool(prefs.muted) or int(prefs.volume)==0
	return AudioServer.is_bus_mute(0)

func toggle_mute(persist:bool=true) -> bool:
	_ensure_prefs()
	prefs.muted=not bool(prefs.muted)
	prefs.apply_audio()
	if persist and not is_headless_script():
		prefs.save()
	return bool(prefs.muted)

func set_volumes(master_v:int, bgm_v:int, sfx_v:int, persist:bool=true):
	_ensure_prefs()
	prefs.volume=clampi(master_v,0,100)
	prefs.bgm_volume=clampi(bgm_v,0,100)
	prefs.sfx_volume=clampi(sfx_v,0,100)
	prefs.apply_audio()
	if persist and not is_headless_script():
		prefs.save()

static func _parse_wav_bytes(bytes:PackedByteArray) -> AudioStreamWAV:
	if bytes.size()<44:
		return null
	if bytes.slice(0,4).get_string_from_ascii()!="RIFF" or bytes.slice(8,12).get_string_from_ascii()!="WAVE":
		return null
	var channels:int=2
	var sample_rate:int=24000
	var bits_per_sample:int=16
	var pcm_data:=PackedByteArray()
	var offset:int=12
	while offset+8<=bytes.size():
		var chunk_id:String=bytes.slice(offset,offset+4).get_string_from_ascii()
		var chunk_size:int=int(bytes.decode_u32(offset+4))
		var data_start:int=offset+8
		if chunk_id=="fmt " and data_start+16<=bytes.size():
			channels=int(bytes.decode_u16(data_start+2))
			sample_rate=int(bytes.decode_u32(data_start+4))
			bits_per_sample=int(bytes.decode_u16(data_start+14))
		elif chunk_id=="data":
			pcm_data=bytes.slice(data_start,mini(bytes.size(),data_start+chunk_size))
		offset=data_start+chunk_size+(chunk_size&1)
	if pcm_data.is_empty():
		return null
	var w:=AudioStreamWAV.new()
	w.format=AudioStreamWAV.FORMAT_16_BITS if bits_per_sample==16 else AudioStreamWAV.FORMAT_8_BITS
	w.stereo=(channels==2)
	w.mix_rate=sample_rate
	w.data=pcm_data
	var bpf:int=maxi(1,channels*maxi(1,int(bits_per_sample/8)))
	w.loop_mode=AudioStreamWAV.LOOP_FORWARD
	w.loop_begin=0
	w.loop_end=int(pcm_data.size()/bpf)
	return w

func _resolve_track_path(track_id:String) -> String:
	if not BGM_TRACKS.has(track_id):
		return ""
	var default_path:String=str(BGM_TRACKS[track_id])
	var base:String=default_path.get_basename()
	for ext in [".ogg",".mp3",".wav"]:
		var cand:String=base+ext
		if FileAccess.file_exists(cand):
			return cand
	return default_path if FileAccess.file_exists(default_path) else ""

func load_bgm_stream(track_id:String) -> AudioStream:
	if _bgm_cache.has(track_id):
		return _bgm_cache[track_id]
	var path:String=_resolve_track_path(track_id)
	if path=="":
		return null
	var bytes:PackedByteArray=FileAccess.get_file_as_bytes(path)
	if bytes.is_empty():
		return null
	var stream:AudioStream=null
	if path.ends_with(".wav"):
		stream=_parse_wav_bytes(bytes)
	elif path.ends_with(".ogg"):
		var ogg=AudioStreamOggVorbis.load_from_buffer(bytes)
		if ogg!=null:
			ogg.loop=true
			stream=ogg
	elif path.ends_with(".mp3"):
		var mp3:=AudioStreamMP3.new()
		mp3.data=bytes
		mp3.loop=true
		stream=mp3
	if stream!=null:
		_bgm_cache[track_id]=stream
	return stream

func _effective_bgm_db() -> float:
	return bgm_base_db+(-6.0 if paused_duck else 0.0)

func play_bgm_track(track_id:String, fade:float=0.85, target_db:float=-7.0) -> bool:
	if track_id=="":
		stop_bgm(fade)
		current_track=""
		return false
	if track_id==current_track and active_bgm!=null and active_bgm.playing:
		bgm_base_db=target_db
		var want_db:float=_effective_bgm_db()
		if _bgm_tween!=null and _bgm_tween.is_valid():
			_bgm_tween.kill()
		if fade<=0.01:
			active_bgm.volume_db=want_db
		else:
			_bgm_tween=create_tween()
			_bgm_tween.tween_property(active_bgm,"volume_db",want_db,fade)
		return true
	var stream:AudioStream=load_bgm_stream(track_id)
	if stream==null:
		return false
	current_track=track_id
	play_bgm(stream,fade,target_db)
	return true

func set_paused_duck(is_paused:bool):
	if paused_duck==is_paused:
		return
	paused_duck=is_paused
	if active_bgm==null or not active_bgm.playing:
		return
	if _duck_tween!=null and _duck_tween.is_valid():
		_duck_tween.kill()
	_duck_tween=create_tween()
	_duck_tween.tween_property(active_bgm,"volume_db",_effective_bgm_db(),0.20)

func play_bgm(stream:AudioStream, fade:float=0.8, target_db:float=-7.0):
	if stream==null:
		stop_bgm(fade)
		return
	if active_bgm!=null and active_bgm.playing and active_bgm.stream==stream:
		return
	bgm_base_db=target_db
	var final_db:float=_effective_bgm_db()
	var incoming:AudioStreamPlayer=bgm_b if active_bgm==bgm_a else bgm_a
	var outgoing:AudioStreamPlayer=active_bgm
	active_bgm=incoming
	incoming.stream=stream
	incoming.volume_db=-40.0 if fade>0.01 else final_db
	incoming.play()
	if _bgm_tween!=null and _bgm_tween.is_valid():
		_bgm_tween.kill()
	if fade<=0.01:
		if outgoing!=null:
			outgoing.stop()
		return
	_bgm_tween=create_tween().set_parallel(true)
	_bgm_tween.tween_property(incoming,"volume_db",final_db,fade)
	if outgoing!=null and outgoing.playing:
		_bgm_tween.tween_property(outgoing,"volume_db",-45.0,fade)
		_bgm_tween.chain().tween_callback(outgoing.stop)

func stop_bgm(fade:float=0.6):
	current_track=""
	if _bgm_tween!=null and _bgm_tween.is_valid():
		_bgm_tween.kill()
	if fade<=0.01:
		if bgm_a:bgm_a.stop()
		if bgm_b:bgm_b.stop()
		return
	_bgm_tween=create_tween().set_parallel(true)
	for p in [bgm_a,bgm_b]:
		if p!=null and p.playing:
			_bgm_tween.tween_property(p,"volume_db",-45.0,fade)
	_bgm_tween.chain().tween_callback(func():
		if bgm_a:bgm_a.stop()
		if bgm_b:bgm_b.stop()
	)

func duck_bgm(db_offset:float=-6.0, hold:float=0.25, release:float=0.45):
	if active_bgm==null or not active_bgm.playing:
		return
	if _duck_tween!=null and _duck_tween.is_valid():
		_duck_tween.kill()
	var base:float=_effective_bgm_db()
	var ducked:float=base+db_offset
	_duck_tween=create_tween()
	_duck_tween.tween_property(active_bgm,"volume_db",ducked,0.04)
	if hold>0.0:
		_duck_tween.tween_interval(hold)
	_duck_tween.tween_property(active_bgm,"volume_db",base,maxf(0.05,release))
