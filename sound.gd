extends Node

const Preferences=preload("res://preferences.gd")
const Registry=preload("res://organ_registry.gd")

const RATE:=24000
const VOICE_COUNT:=20
const MAX_SAME_KEY:=3
const DEFAULT_COOLDOWN_MS:=25
const COOLDOWN_MS:={
	"claw":45,
	"land":45,
	"footstep":45,
	"click":35,
	"link":35,
	"ui_hover":35,
	"spore":50,
	"swarm_burst":50,
	"wound":60,
	"frost":60,
	"arc":60,
	"break":70,
	"limb_break":70,
	"limb_break_flesh":65,
	"limb_break_chitin":65,
	"limb_break_mech":65,
	"limb_break_fungi":65,
	"limb_break_sacred":65,
	"limb_break_corrupted":65,
	"limb_break_abyss":65,
	"shield_break":70,
}

static var _shared_samples:Dictionary={}

var voices:Array=[]
var voice_meta:Array=[]
var samples:Dictionary={}
var index:int=0
var motor:AudioStreamPlayer
var muted:bool=false
var last_key:String=""
var play_history:Array=[]
var _last_play_ms:Dictionary={}

func _ready():
	Preferences.ensure_buses()
	voices.clear()
	voice_meta.clear()
	for i in VOICE_COUNT:
		var a=AudioStreamPlayer2D.new()
		a.bus=&"SFX"
		a.max_distance=20000.0
		a.attenuation=0.0001
		a.panning_strength=0.85
		a.global_position=Vector2(800.0,450.0)
		add_child(a)
		voices.append(a)
		voice_meta.append({"key":"","priority":0,"started_ms":0,"base_vol":-6.0})
	motor=AudioStreamPlayer.new()
	motor.bus=&"SFX"
	add_child(motor)
	if _shared_samples.is_empty():
		_build_default_library()
		_shared_samples=samples.duplicate()
	else:
		samples=_shared_samples.duplicate()
	motor.stream=samples.motor

func _build_default_library():
	# 既有 15 个核心音效 + 3 个提升为内置的音效
	synth("claw",.21,102,.43,1200,92)
	synth("break",.71,55,.80,703,190)
	synth("attach",.38,83,.31,884,155)
	synth("pierce",1.15,39,.66,164,164)
	synth("reverse",.67,62,.75,910,240)
	synth("block",.64,85,.28,651,168)
	synth("wound",.43,59,.49,133,81)
	synth("click",.098,330,.12,929,89)
	synth("death",1.6,32,.67,93,103)
	synth("pin",.32,162,.21,1367,175)
	synth("motor",1.0,65,.12,260,0)
	synth("loot_pop",.14,520,.06,1080,90)
	synth("loot_bag",.13,660,.04,1320,45)
	synth("loot_rare",.42,340,.05,880,35)
	synth("loot_epic",.62,260,.06,780,22)
	synth("link",.28,448,.01,1344,8)
	synth("spore",.16,193,.28,286,352)
	synth("bell",.38,220,.02,660,18)

	# 战斗 / 破拆 / Boss / 器官多层合成音色
	synth_layers("limb_break",0.78,[
		[0.0,0.44,0.62,115,28,0.34,0.20,0.002,3.4],
		[0.008,0.32,0.54,1780,190,0.88,0.62,0.002,4.2],
		[0.045,0.55,0.24,780,220,0.28,0.30,0.004,3.8],
		[0.14,0.28,0.36,165,44,0.62,0.26,0.004,4.0],
	],58.0,0.16,101)
	# 04 号 §7.3 七类材质差异化断肢音
	synth_layers("limb_break_flesh",0.68,[
		[0.0,0.36,0.62,112,34,0.42,0.20,0.003,3.8],
		[0.015,0.32,0.48,540,145,0.86,0.36,0.004,4.0],
		[0.11,0.22,0.30,190,460,0.64,0.34,0.012,4.8],
	],44.0,0.12,201)
	synth_layers("limb_break_chitin",0.58,[
		[0.0,0.14,0.60,1920,480,0.78,0.74,0.001,6.5],
		[0.025,0.12,0.42,2480,720,0.72,0.76,0.001,6.8],
		[0.095,0.16,0.34,1540,560,0.68,0.66,0.002,5.8],
		[0.18,0.18,0.24,1180,440,0.60,0.60,0.002,5.2],
	],36.0,0.14,202)
	synth_layers("limb_break_mech",0.82,[
		[0.0,0.34,0.60,124,32,0.24,0.18,0.002,3.6],
		[0.006,0.30,0.54,1860,260,0.86,0.68,0.001,4.4],
		[0.02,0.52,0.26,880,620,0.18,0.34,0.003,3.2],
		[0.08,0.56,0.36,2400,680,0.94,0.48,0.018,3.6],
	],62.0,0.18,203)
	synth_layers("limb_break_fungi",0.56,[
		[0.0,0.22,0.52,185,58,0.46,0.26,0.004,4.2],
		[0.02,0.36,0.42,760,240,0.92,0.40,0.008,3.6],
		[0.08,0.26,0.22,1620,880,0.78,0.54,0.006,4.8],
	],46.0,0.14,204)
	synth_layers("limb_break_sacred",0.74,[
		[0.0,0.26,0.48,1320,1260,0.10,0.32,0.002,5.2],
		[0.004,0.22,0.52,2680,920,0.68,0.78,0.001,6.0],
		[0.04,0.42,0.32,1980,1480,0.26,0.64,0.002,4.4],
		[0.12,0.28,0.26,3150,1640,0.72,0.74,0.002,5.4],
	],66.0,0.20,205)
	synth_layers("limb_break_corrupted",0.82,[
		[0.0,0.50,0.62,96,34,0.54,0.22,0.008,2.8],
		[0.02,0.44,0.44,680,180,0.90,0.48,0.006,3.4],
		[0.07,0.34,0.38,1420,380,0.86,0.62,0.003,4.2],
		[0.16,0.30,0.34,152,42,0.58,0.24,0.004,3.8],
	],56.0,0.16,206)
	synth_layers("limb_break_abyss",0.76,[
		[0.0,0.20,0.54,190,480,0.30,0.28,0.006,4.6],
		[0.06,0.48,0.62,92,26,0.34,0.16,0.004,3.0],
		[0.10,0.44,0.30,420,170,0.78,0.30,0.015,3.4],
	],64.0,0.18,207)
	# 移植自 docs/spider-rig-v1/sound.js 与 docs/hound-rig-v1/sound.js
	synth_layers("steam_vent",0.92,[
		[0.0,0.58,0.52,144,24,0.18,0.10,0.010,2.8],
		[0.015,0.82,0.64,480,68,0.98,0.14,0.045,2.6],
		[0.07,0.54,0.26,820,210,0.90,0.44,0.028,3.6],
		[0.08,0.74,0.14,1090,520,0.22,0.32,0.020,3.2],
	],60.0,0.15,208)
	synth_layers("beast_bite",0.46,[
		[0.0,0.34,0.66,136,26,0.44,0.22,0.001,4.0],
		[0.002,0.18,0.58,2420,560,0.90,0.76,0.001,5.6],
		[0.04,0.28,0.40,480,155,0.72,0.46,0.003,4.2],
	],42.0,0.14,209)
	synth_layers("shield_break",0.52,[
		[0.0,0.22,0.52,1950,520,0.72,0.74,0.001,5.2],
		[0.015,0.34,0.44,1260,340,0.38,0.52,0.002,4.0],
		[0.0,0.28,0.42,180,55,0.30,0.22,0.003,4.2],
	],42.0,0.14,102)
	synth_layers("interrupt",0.34,[
		[0.0,0.18,0.46,1420,420,0.18,0.40,0.002,5.5],
		[0.02,0.24,0.36,760,190,0.42,0.36,0.002,4.5],
	],30.0,0.12,103)
	synth_layers("boss_phase",1.10,[
		[0.0,0.95,0.54,84,48,0.22,0.16,0.035,2.2],
		[0.02,0.88,0.34,168,126,0.14,0.22,0.04,2.4],
		[0.05,0.72,0.22,336,248,0.28,0.30,0.03,2.8],
	],72.0,0.20,104)
	synth_layers("hijack",0.72,[
		[0.0,0.45,0.46,240,860,0.55,0.52,0.012,2.8],
		[0.04,0.52,0.34,1180,310,0.78,0.66,0.008,3.6],
		[0.0,0.58,0.32,96,62,0.40,0.22,0.02,2.6],
	],50.0,0.16,105)
	synth_layers("reclaim",0.58,[
		[0.0,0.24,0.48,210,640,0.22,0.32,0.004,3.6],
		[0.08,0.40,0.42,440,880,0.14,0.28,0.005,3.4],
		[0.0,0.20,0.34,140,68,0.45,0.25,0.003,4.4],
	],44.0,0.15,106)
	synth_layers("heal",0.50,[
		[0.0,0.38,0.34,260,390,0.08,0.20,0.02,3.0],
		[0.06,0.38,0.26,520,780,0.06,0.22,0.02,3.2],
	],48.0,0.14,107)
	synth_layers("frost",0.42,[
		[0.0,0.26,0.40,2180,1420,0.26,0.72,0.002,4.8],
		[0.015,0.30,0.32,1480,980,0.58,0.64,0.003,4.2],
		[0.04,0.24,0.22,2920,2100,0.20,0.70,0.002,5.0],
	],36.0,0.15,108)
	synth_layers("arc",0.30,[
		[0.0,0.16,0.48,1850,420,0.76,0.78,0.001,6.0],
		[0.03,0.18,0.38,2600,680,0.82,0.80,0.001,5.6],
		[0.0,0.20,0.28,220,90,0.40,0.30,0.002,4.8],
	],24.0,0.10,109)
	synth_layers("gunshot",0.36,[
		[0.0,0.22,0.62,155,36,0.44,0.24,0.001,4.8],
		[0.002,0.16,0.52,1920,410,0.92,0.74,0.001,6.2],
		[0.02,0.24,0.26,520,160,0.65,0.42,0.002,4.5],
	],38.0,0.13,110)
	synth_layers("whip",0.28,[
		[0.0,0.16,0.44,420,1650,0.78,0.62,0.006,4.2],
		[0.08,0.14,0.52,1950,360,0.86,0.72,0.001,6.4],
	],26.0,0.10,111)
	synth_layers("sonic",0.38,[
		[0.0,0.30,0.42,520,740,0.10,0.28,0.008,3.6],
		[0.02,0.32,0.28,1040,1480,0.16,0.34,0.010,3.8],
	],46.0,0.16,112)
	synth_layers("pool_pulse",0.54,[
		[0.0,0.44,0.44,92,48,0.48,0.22,0.025,2.8],
		[0.05,0.38,0.30,360,180,0.82,0.38,0.02,3.4],
		[0.12,0.26,0.22,220,340,0.35,0.26,0.015,4.0],
	],52.0,0.14,113)
	synth_layers("tide_pulse",0.60,[
		[0.0,0.52,0.40,124,78,0.38,0.24,0.04,2.5],
		[0.04,0.46,0.28,620,280,0.74,0.44,0.03,3.2],
		[0.10,0.36,0.20,940,560,0.52,0.48,0.025,3.6],
	],64.0,0.16,114)
	synth_layers("swarm_burst",0.44,[
		[0.0,0.22,0.44,240,76,0.36,0.26,0.004,4.2],
		[0.03,0.26,0.36,420,190,0.88,0.42,0.004,3.8],
		[0.08,0.18,0.26,1850,820,0.82,0.68,0.002,5.6],
		[0.16,0.16,0.24,2250,940,0.80,0.68,0.002,5.8],
	],34.0,0.12,115)
	synth_layers("ward_up",0.36,[
		[0.0,0.28,0.38,240,460,0.14,0.26,0.012,3.6],
		[0.04,0.24,0.26,720,980,0.22,0.36,0.008,4.2],
	],32.0,0.12,116)
	synth_layers("buff_chime",0.34,[
		[0.0,0.18,0.36,440,554,0.06,0.24,0.004,4.4],
		[0.07,0.24,0.34,660,880,0.06,0.24,0.004,4.0],
	],40.0,0.14,117)
	synth_layers("victory",1.05,[
		[0.0,0.62,0.38,293.66,293.66,0.05,0.20,0.01,2.4],
		[0.11,0.68,0.36,369.99,369.99,0.05,0.20,0.01,2.4],
		[0.22,0.78,0.42,440.0,440.0,0.04,0.22,0.01,2.2],
		[0.22,0.70,0.20,880.0,880.0,0.06,0.24,0.012,2.8],
	],76.0,0.20,118)
	synth_layers("defeat",1.15,[
		[0.0,0.65,0.46,164,92,0.24,0.20,0.015,2.2],
		[0.18,0.85,0.44,110,44,0.36,0.18,0.02,2.0],
		[0.06,0.75,0.24,480,140,0.86,0.34,0.025,2.8],
	],78.0,0.18,119)

	# UI / 实验室 / 下潜流程音色
	synth_layers("ui_hover",0.055,[
		[0.0,0.048,0.22,920,1180,0.10,0.40,0.002,7.5],
	],0.0,0.0,120)
	synth_layers("ui_back",0.11,[
		[0.0,0.095,0.30,420,210,0.16,0.32,0.003,5.5],
	],0.0,0.0,121)
	synth_layers("ui_deny",0.22,[
		[0.0,0.085,0.36,155,115,0.34,0.24,0.003,5.0],
		[0.095,0.10,0.36,125,88,0.38,0.22,0.003,5.0],
	],0.0,0.0,122)
	synth_layers("lab_equip",0.34,[
		[0.0,0.16,0.38,175,85,0.52,0.30,0.005,4.2],
		[0.09,0.20,0.44,740,420,0.28,0.48,0.002,5.0],
		[0.11,0.18,0.28,1280,960,0.18,0.50,0.002,5.6],
	],28.0,0.10,123)
	synth_layers("lab_unequip",0.26,[
		[0.0,0.12,0.34,620,240,0.42,0.44,0.002,5.2],
		[0.04,0.19,0.28,980,320,0.88,0.42,0.01,4.4],
	],22.0,0.08,124)
	synth_layers("lab_upgrade",0.54,[
		[0.0,0.24,0.42,580,870,0.14,0.34,0.002,3.8],
		[0.07,0.40,0.36,880,1320,0.10,0.30,0.004,3.2],
		[0.0,0.18,0.32,190,82,0.38,0.24,0.002,4.6],
	],50.0,0.16,125)
	synth_layers("lab_craft",0.64,[
		[0.0,0.28,0.50,130,46,0.46,0.22,0.003,3.8],
		[0.08,0.32,0.34,540,260,0.72,0.40,0.006,3.8],
		[0.20,0.38,0.36,520,780,0.10,0.28,0.006,3.4],
	],54.0,0.16,126)
	synth_layers("lab_culture",0.48,[
		[0.0,0.34,0.32,160,260,0.42,0.28,0.015,3.2],
		[0.08,0.22,0.28,360,540,0.24,0.32,0.01,4.0],
		[0.18,0.24,0.30,780,620,0.16,0.36,0.006,4.2],
	],46.0,0.14,127)
	synth_layers("lab_collect",0.58,[
		[0.0,0.42,0.34,392,392,0.06,0.24,0.006,3.0],
		[0.09,0.44,0.34,587.3,587.3,0.06,0.24,0.006,2.8],
		[0.0,0.16,0.24,1120,860,0.32,0.48,0.003,5.0],
	],60.0,0.18,128)
	synth_layers("footstep",0.12,[
		[0.0,0.095,0.30,118,52,0.58,0.26,0.002,6.2],
		[0.005,0.065,0.18,680,240,0.84,0.48,0.002,7.2],
	],0.0,0.0,129)
	synth_layers("dive_descend",0.86,[
		[0.0,0.28,0.48,140,48,0.46,0.22,0.004,3.6],
		[0.08,0.72,0.40,196,110,0.12,0.20,0.02,2.4],
		[0.12,0.62,0.24,392,262,0.16,0.24,0.025,2.8],
	],70.0,0.18,130)

func synth(key,dur,f,noise,metal,drop):
	var w=AudioStreamWAV.new()
	w.format=AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate=RATE
	var data=PackedByteArray()
	var n=int(dur*w.mix_rate)
	data.resize(2*n)
	var smooth=0.0
	var rng=RandomNumberGenerator.new()
	rng.seed=74
	for i in n:
		var t=float(i)/float(RATE)
		var z=t/dur
		var click=rng.randf_range(-1,1)
		smooth=lerp(smooth,click,.16)
		var tone=TAU*(t*f+drop*.04*(1-exp(-25*t)))
		var grit=(smooth*2.2+click*.35)*noise
		var amp=.5*sin(tone)+.19*sin(2*tone)+grit
		if drop:
			amp=amp*exp(-z*5)+(.13*sin(TAU*metal*t)+.09*sin(TAU*metal*1.47*t))*exp(-z*3.6)
		else: amp+=.09*sin(TAU*metal*t)
		data.encode_s16(i*2,int(clampf(amp,-1,1)*24000))
	w.data=data
	if drop==0:
		w.loop_mode=AudioStreamWAV.LOOP_FORWARD
		w.loop_end=n
	samples[key]=w

func synth_layers(key:String,dur:float,layers:Array,echo_ms:float=0.0,echo_gain:float=0.0,seed_val:int=74):
	var n:int=maxi(1,int(dur*RATE))
	var buf:=PackedFloat32Array()
	buf.resize(n)
	var rng=RandomNumberGenerator.new()
	rng.seed=seed_val
	for layer in layers:
		var start_s:float=float(layer[0])
		var l_dur:float=maxf(0.005,float(layer[1]))
		var amp:float=float(layer[2])
		var f0:float=float(layer[3])
		var f1:float=float(layer[4])
		var rough:float=clampf(float(layer[5]),0.0,1.0)
		var lp:float=clampf(float(layer[6]),0.02,1.0)
		var atk:float=maxf(0.0005,float(layer[7]))
		var dec:float=maxf(0.5,float(layer[8]))
		var start_i:int=int(start_s*RATE)
		var count:int=mini(n-start_i,int(l_dur*RATE))
		if count<=0:
			continue
		var noise_v:float=0.0
		var phase:float=0.0
		var atk_samples:float=maxf(1.0,atk*RATE)
		for i in count:
			var u:float=float(i)/float(count)
			var raw:float=rng.randf_range(-1.0,1.0)
			noise_v+=lp*(raw-noise_v)
			var freq:float=f0+(f1-f0)*u
			phase+=TAU*freq/float(RATE)
			var env:float=minf(1.0,float(i)/atk_samples)*exp(-dec*u)*(1.0-u)
			buf[start_i+i]+=amp*env*((1.0-rough)*sin(phase)+rough*noise_v)
	if echo_ms>1.0 and echo_gain>0.0:
		var delay_i:int=int(echo_ms*0.001*RATE)
		if delay_i>0 and delay_i<n:
			for i in range(delay_i,n):
				buf[i]+=buf[i-delay_i]*echo_gain
	var w=AudioStreamWAV.new()
	w.format=AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate=RATE
	var data=PackedByteArray()
	data.resize(2*n)
	for i in n:
		data.encode_s16(i*2,int(clampf(buf[i],-1.0,1.0)*24000.0))
	w.data=data
	samples[key]=w

static func organ_cast_cue(part_id:int) -> Dictionary:
	# 保留早期经典器官的辨识度
	match part_id:
		0:return {"key":"pierce","vol":-9.0,"pitch":1.34}
		1:return {"key":"claw","vol":-9.0,"pitch":1.34}
		2:return {"key":"attach","vol":-15.0,"pitch":1.50}
		3:return {"key":"whip","vol":-10.0,"pitch":0.92}
		6:return {"key":"pin","vol":-14.0,"pitch":1.43}
		8,9:return {"key":"wound","vol":-8.0,"pitch":0.81}
	var def:Dictionary=Registry.DEFINITIONS.get(part_id,{})
	if def.is_empty():
		return {"key":"claw","vol":-9.0,"pitch":1.12}
	var tags:Array=def.get("tags",[])
	var race:String=str(def.get("race",""))
	var slot:int=int(def.get("slot",0))
	if "frost" in tags or "shatter" in tags:
		return {"key":"frost","vol":-8.5,"pitch":1.02 if slot==0 else 1.12}
	if "arc" in tags or "stasis" in tags:
		return {"key":"arc","vol":-8.5,"pitch":1.04 if slot==0 else 1.15}
	if "projectile" in tags or "bounce" in tags:
		return {"key":"gunshot","vol":-8.5,"pitch":0.96 if "aoe" in tags else 1.10}
	if "heal" in tags or "cleanse" in tags or "steal_heal" in tags:
		return {"key":"heal","vol":-9.5,"pitch":1.05}
	if "defense" in tags or "ward" in tags or "reflect" in tags or "decoy" in tags:
		return {"key":"ward_up","vol":-9.5,"pitch":1.00}
	if "interrupt" in tags or "brand_judge" in tags or "brand_hex" in tags or "borrow_echo" in tags or "mark" in tags:
		return {"key":"sonic","vol":-9.0,"pitch":1.06}
	if "blight" in tags or "summon" in tags or "brood" in tags:
		if "attack" in tags and (race=="fungi" or "bleed" in tags):
			return {"key":"whip","vol":-9.0,"pitch":1.02}
		return {"key":"spore","vol":-9.5,"pitch":0.96}
	if "heavy_break" in tags or "pierce" in tags or "displace" in tags or "true_dmg" in tags:
		return {"key":"pierce","vol":-8.5,"pitch":1.16}
	if "multihit" in tags or "bleed" in tags or "reap" in tags or "attack" in tags:
		if race=="beast":
			return {"key":"beast_bite","vol":-8.5,"pitch":1.04}
		return {"key":"claw","vol":-9.0,"pitch":1.18 if slot==0 else 1.05}
	if "overclock" in tags or "cdr" in tags or "broadcast" in tags or "pressure" in tags or "support" in tags:
		return {"key":"buff_chime","vol":-10.0,"pitch":1.04}
	match slot:
		0:return {"key":"claw","vol":-9.0,"pitch":1.15}
		1:return {"key":"attach","vol":-11.0,"pitch":1.20}
		2:return {"key":"ward_up","vol":-10.0,"pitch":0.96}
		3:return {"key":"sonic","vol":-10.0,"pitch":1.08}
		4:return {"key":"spore","vol":-10.0,"pitch":1.00}
		_:return {"key":"wound","vol":-9.0,"pitch":0.86}

func _pick_voice(key:String, priority:int) -> int:
	var n:int=voices.size()
	if n==0:
		return -1
	if priority<2:
		var same_playing:int=0
		var oldest_same:int=-1
		var oldest_same_ms:int=9223372036854775807
		for i in n:
			if voices[i].playing and voice_meta[i].key==key:
				same_playing+=1
				if int(voice_meta[i].started_ms)<oldest_same_ms:
					oldest_same_ms=int(voice_meta[i].started_ms)
					oldest_same=i
		if same_playing>=MAX_SAME_KEY and oldest_same>=0:
			return oldest_same
	for offset in n:
		var idx:int=(index+offset)%n
		if not voices[idx].playing:
			index=(idx+1)%n
			return idx
	var victim:int=-1
	var best_prio:int=priority+1
	var oldest_ms:int=9223372036854775807
	for i in n:
		var p:int=int(voice_meta[i].priority)
		var ms:int=int(voice_meta[i].started_ms)
		if p<=priority and (p<best_prio or (p==best_prio and ms<oldest_ms)):
			best_prio=p
			oldest_ms=ms
			victim=i
	if victim>=0:
		index=(victim+1)%n
	return victim

func _apply_ducking():
	for i in voices.size():
		if voices[i].playing and int(voice_meta[i].priority)==0:
			voices[i].volume_db=float(voice_meta[i].base_vol)-5.0
	var tree=Engine.get_main_loop()
	if tree is SceneTree and tree.root!=null:
		var hub=tree.root.get_node_or_null("AudioHub")
		if hub!=null and hub.has_method("duck_bgm"):
			hub.duck_bgm(-4.5,0.2,0.35)

func play(key:String, vol:float=-6.0, pitch:float=1.0, pan:float=0.0, priority:int=1) -> bool:
	if muted or not samples.has(key) or voices.is_empty():
		return false
	var now_ms:int=Time.get_ticks_msec()
	var cd:int=int(COOLDOWN_MS.get(key,DEFAULT_COOLDOWN_MS))
	if priority<2 and _last_play_ms.has(key) and now_ms-int(_last_play_ms[key])<cd:
		return false
	var slot:int=_pick_voice(key,priority)
	if slot<0:
		return false
	if priority>=2:
		_apply_ducking()
	var a:AudioStreamPlayer2D=voices[slot]
	a.stream=samples[key]
	a.volume_db=vol
	a.pitch_scale=pitch
	a.global_position=Vector2(800.0+clampf(pan,-1.0,1.0)*650.0,450.0)
	a.play()
	voice_meta[slot]={"key":key,"priority":priority,"started_ms":now_ms,"base_vol":vol}
	_last_play_ms[key]=now_ms
	last_key=key
	play_history.append(key)
	if play_history.size()>32:
		play_history.pop_front()
	return true

func play_at(key:String, screen_x:float, vol:float=-6.0, pitch:float=1.0, priority:int=1) -> bool:
	var pan:float=clampf((screen_x-800.0)/700.0,-0.85,0.85)
	return play(key,vol,pitch,pan,priority)

static func enemy_limb_material(zone:String, species:int, limb_part:String="", faction_variant:String="wild") -> Dictionary:
	const ZONE_MATS:={
		"reef":[["chitin","flesh"],["chitin","abyss"],["flesh","fungi"],["flesh","chitin"],["mech","flesh"]],
		"bell":[["mech","chitin"],["mech","flesh"],["chitin","flesh"],["mech","chitin"],["mech","sacred"]],
		"furnace":[["flesh","corrupted"],["mech","corrupted"],["chitin","mech"],["flesh","mech"],["corrupted","flesh"]],
		"spire":[["fungi","chitin"],["abyss","flesh"],["sacred","chitin"],["fungi","abyss"],["sacred","fungi"]],
		"chamber":[["sacred","mech"],["mech","sacred"],["corrupted","flesh"],["sacred","corrupted"],["sacred","mech"]],
		"endless":[["abyss","corrupted"],["abyss","chitin"],["corrupted","fungi"],["corrupted","mech"],["abyss","corrupted"]],
	}
	const FACTION_SEC:={
		"rot_garden":"fungi",
		"deep_abyss":"abyss",
		"brass_order":"mech",
		"heretic_lab":"corrupted",
		"bone_court":"sacred",
		"brood_hive":"chitin",
	}
	var table:Array=ZONE_MATS.get(zone,ZONE_MATS["reef"])
	var pair:Array=table[clampi(species,0,table.size()-1)]
	var primary:String=str(pair[0])
	var secondary:String=str(pair[1])
	if limb_part=="shoulder_jaw":
		primary="flesh"
		secondary="corrupted"
	elif limb_part.begins_with("chamber:"):
		if "flesh" in limb_part or "hive" in limb_part:
			primary="flesh"
			secondary="sacred"
		elif "abyss" in limb_part:
			primary="abyss"
			secondary="sacred"
	if faction_variant!="" and faction_variant!="wild" and FACTION_SEC.has(faction_variant):
		var fmat:String=str(FACTION_SEC[faction_variant])
		if fmat!=primary:
			secondary=fmat
	return {"primary":primary,"secondary":secondary}

func play_limb_break(screen_x:float, primary_mat:String, secondary_mat:String="") -> bool:
	var p_key:String="limb_break_"+primary_mat
	if not samples.has(p_key):
		p_key="limb_break"
	var played:bool=play_at(p_key,screen_x,-2.0,randf_range(0.93,1.07),2)
	if played and secondary_mat!="" and secondary_mat!=primary_mat:
		var s_key:String="limb_break_"+secondary_mat
		if samples.has(s_key):
			play_at(s_key,screen_x,-11.5,randf_range(1.04,1.14),1)
	return played

func stop_all():
	if motor:motor.stop()
	for a in voices:a.stop()

func _exit_tree():
	stop_all()

func spin(level):
	if level<0 or muted:
		if motor:motor.stop()
		return
	if motor==null:
		return
	if not motor.playing: motor.play()
	motor.pitch_scale=.72+level*1.28
	motor.volume_db=-22+level*10
