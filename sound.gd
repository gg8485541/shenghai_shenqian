extends Node
var voices=[]
var samples={}
var index=0
var motor:AudioStreamPlayer
var muted=false
func _ready():
	for i in 14:
		var a=AudioStreamPlayer.new()
		add_child(a)
		voices.append(a)
	motor=AudioStreamPlayer.new()
	add_child(motor)
	# duration, bass, transient, metal, pitch drop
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
	motor.stream=samples.motor
func synth(key,dur,f,noise,metal,drop):
	var w=AudioStreamWAV.new()
	w.format=AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate=24000
	var data=PackedByteArray()
	var n=int(dur*w.mix_rate)
	data.resize(2*n)
	var smooth=0.0
	var rng=RandomNumberGenerator.new()
	rng.seed=74
	for i in n:
		var t=float(i)/24000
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
func play(key,vol=-6.0,pitch=1.0):
	if muted or not samples.has(key): return
	var a=voices[index]
	index=(index+1)%voices.size()
	a.stream=samples[key]
	a.volume_db=vol
	a.pitch_scale=pitch
	a.play()
func stop_all():
	if motor:motor.stop()
	for a in voices:a.stop()
func _exit_tree():
	stop_all()
func spin(level):
	if level<0 or muted:
		motor.stop()
		return
	if not motor.playing: motor.play()
	motor.pitch_scale=.72+level*1.28
	motor.volume_db=-22+level*10

