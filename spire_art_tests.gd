extends SceneTree
const Art = preload("res://enemy_draw.gd")
const Lab = preload("res://lab_data.gd")
const Run = preload("res://reef_run.gd")
var checks=0
var fails=0

func check(ok:bool, label:String):
	checks+=1
	if not ok:
		fails+=1
		printerr("FAIL: ",label)

func _init():
	call_deferred("run")

func run():
	var ed=Art.new()
	for path in [Art.SPIRE_BG,Art.SPIRE_ATLAS,Art.PRIEST_BODY,Art.PRIEST_CROWN,Art.PRIEST_LUNG,Art.PRIEST_BUD]:
		check(ed.tex(path)!=null,path)
	var bounds=Rect2(Vector2.ZERO,ed.tex(Art.SPIRE_ATLAS).get_size())
	var used=[]
	for i in 4:
		var rig:Dictionary=Art.SPIRE_RIGS[i]
		var cid=Art.chassis_id_for("spire",i)
		check(Art.CHASSIS_SPECS[cid].body_asset==Art.SPIRE_ATLAS and not cid in used,cid)
		used.append(cid)
		check(bounds.encloses(rig.body) and bounds.encloses(rig.organ) and not rig.body.intersects(rig.organ),cid+" regions")
		check(rig.organ.has_point(rig.pivot) and rig.body.has_point(rig.center),cid+" joints")
		var fs=ed.flying_limb_spec("spire",i)
		check(fs.path==Art.SPIRE_ATLAS and fs.region==rig.organ,cid+" flying limb")
		check(ed.flying_limb_spec("spire",i,"back_hive").path=="crab/hive.png",cid+" graft")
	var scene=load("res://reef.tscn").instantiate()
	root.add_child(scene)
	scene.set_process(false)
	scene.sound.muted=true
	scene.store=Lab.new("",false)
	scene.store.data.spire_unlocked=true
	scene.store.data.dive_zone="spire"
	scene.journey=Run.new(scene.store)
	scene.trip=scene.journey.r
	scene.trip.seed=42
	scene.journey.ensure_segment_frozen()
	var snapshot=scene.trip.duplicate(true)
	for key in ["A","B","C","D","F","G"]:
		var unit=scene.map_representative(key)
		check(not unit.is_empty() and unit.species in [0,1,2,3],key+" map unit")
	check(snapshot==scene.trip,"read-only map")
	for part in [4,5]:
		scene.trip.side=9-part
		scene.enter_room("H")
		var p=scene.SPIRE_FEET+Art.PRIEST_JOINTS[part-4]
		check(scene.spire_part_at(p)==part,"pick joint %d"%part)
		scene.act("target")
		check(scene.d.side==part and scene.d.targets[0].limbs[0].limb_part=="spire:%d"%part,"selection updates socket")
		scene.d.targets[0].shell=1
		scene.d.hit(0,1,0,null,50)
		check(scene.d.boss_native_broken_part==part and scene.d.boss_regen_tick>0,"break %d"%part)
		check(scene.flying_limbs.size()==1,"one flying limb")
		if not scene.flying_limbs.is_empty():
			var fl=scene.flying_limbs[0]
			var spec=ed.flying_limb_spec(fl.zone,fl.species,fl.limb_part)
			check(fl.p==p and spec.path==[Art.PRIEST_CROWN,Art.PRIEST_LUNG][part-4],"boss fragment %d"%part)
		scene.act("target")
		check(scene.d.side==part,"lock after break")
	print("SPIRE_ART_TESTS: checks=%d failures=%d"%[checks,fails])
	quit(1 if fails else 0)
