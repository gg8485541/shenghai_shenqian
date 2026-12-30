extends SceneTree
# Deterministic fixture. Run via --script so the game never reads or saves the player's lab.
const Lab=preload("res://lab_data.gd")
const Circuit=preload("res://circuit.gd")
const TAKES={
	"red":[-1,"",3,"lance",-1,""],
	"nerve":[-1,"",19,"lance",-1,""],
	"metal":[0,"cleaver",2,"tower",11,"rail"],
	"bio":[1,"gun",22,"scythe",17,"markbow"],
	"vine":[14,"cleaver",3,"lance",14,"storm"],
	"solo":[0,"cleaver",-1,"",-1,""],
	"claw":[1,"gun",-1,"",-1,""],
	"swallow":[-1,"",3,"cleaver",-1,""],
	"auger":[14,"cleaver",-1,"",-1,""],
	"pierce":[14,"lance",-1,"",-1,""]
}
var room
var failures:=0

func _initialize():
	run.call_deferred()

func equip(row:Array):
	var lab=Lab.new("",false)
	if row[4]>=0:lab.equip(lab.add_organ(32))
	for i in 3:
		var slot:int=[0,1,4][i]
		if row[2*i]<0:continue
		if not lab.equip_to_slot(lab.add_organ(row[2*i]),slot) or not lab.set_weapon(slot,row[2*i+1]):
			failures+=1
			printerr("equip failed ",row)
	room.use_loadout(lab)
	room.reset()
	room.body_install.advance(3.)
	room.shake_on=false
	room.paused=false
	room.sound.muted=true

func sample(name:String,row:Array,out:String):
	equip(row)
	var frames:=[-1,0,3,7,12,15,19,26,35,44,48,53,60,68,91,110]
	for tick in frames:
		if tick==0:
			for slot in [0,1,4]:
				if room.parts[slot]>=0:
					var ctx=room.d.root_event(slot)
					room.d.begin(slot,Circuit.NORMAL,ctx)
					room.d.perform(slot,ctx)
		while room.d.clock<tick:room.d.tick()
		room.time=1.+maxi(tick,0)*.01
		room.queue_redraw()
		await RenderingServer.frame_post_draw
		for slot in [0,1,4]:
			if room.parts[slot]<0:continue
			if not room.arm_frames.has(slot) or not room.arm_frames[slot].get("port",Vector2.INF).is_finite():
				failures+=1
				printerr("missing mount ",slot," ",tick)
		if tick in [0,15,48]:print(name," ",tick," ",room.diver.joints," slots=",room.arm_frames.keys())
		var img:=root.get_texture().get_image()
		if img.save_png(out+"/"+name+str(tick)+".png")!=OK:failures+=1

func run():
	var args:=OS.get_cmdline_user_args()
	var name:=args[0] if args.size() else "metal"
	var out:="res://build/fusion/"+(args[1] if args.size()>1 else name)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out))
	room=load("res://engine_room.tscn").instantiate()
	root.add_child(room)
	room.set_process(false)
	room.practice_session=true
	room.training=1
	await sample(name,TAKES[name],out)
	root.get_node("AudioHub").stop_bgm(0.)
	room.sound.stop_all()
	room.queue_free()
	await create_timer(.22).timeout
	print("FUSION ",name," failures=",failures)
	quit(1 if failures else 0)
