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
	for path in [Art.FOUNDRY_BG,Art.PUMP_ATLAS,"matron/body.png","matron/pump.png"]:
		check(ed.tex(path)!=null,path)
	var sheet=ed.tex(Art.PUMP_ATLAS)
	if not sheet:
		quit(1)
		return
	var bounds=Rect2(Vector2.ZERO,sheet.get_size())
	var regions=[Art.PUMP_BODY]
	check(bounds.encloses(Art.PUMP_BODY),"body bounds")
	for piece in [Art.PUMP_GLAND,Art.MATRON_HEART,Art.PUMP_SOCKET,Art.RUPTURE,Art.FIRE_BUD]:
		check(bounds.encloses(piece.organ) and piece.organ.has_point(piece.pivot),"part region and pivot")
		for region in regions:
			check(not region.intersects(piece.organ),"separate atlas cells")
		regions.append(piece.organ)
	check(Art.chassis_id_for("furnace",3)=="ch_pump_priest","independent priest")
	check(ed.flying_limb_spec("furnace",3).region==Art.PUMP_GLAND.organ,"native gland")
	check(ed.flying_limb_spec("furnace",3,"gland_eye").path=="shared/shared_organs.png","graft priority")
	var scene=load("res://reef.tscn").instantiate()
	root.add_child(scene)
	scene.set_process(false)
	scene.sound.muted=true
	scene.store=Lab.new("",false)
	scene.store.data.furnace_unlocked=true
	scene.store.data.dive_zone="furnace"
	scene.journey=Run.new(scene.store)
	scene.trip=scene.journey.r
	scene.trip.seed=42
	scene.journey.ensure_segment_frozen()
	var snapshot=scene.trip.duplicate(true)
	for key in ["A","B","C","D","F","G"]:
		var unit=scene.map_representative(key)
		check(not unit.is_empty() and unit.species in [0,1,2,3],key+" map unit")
	check(snapshot==scene.trip,"read-only map")
	check(scene.map_representative("G").species==3,"elite map icon")
	scene.enter_room("G")
	var priest=scene.d.creatures.find(3)
	check(priest>=0,"priest in G")
	if priest>=0:
		scene.d.targets[priest].shell=1
		scene.d.hit(priest,1,0,null,50)
		check(scene.d.targets[priest].limbs[0].broken,"gland detaches")
		check(scene.flying_limbs.size()==1 and scene.flying_limbs[0].species==3,"priest flight")
	for part in [4,5]:
		scene.trip.side=9-part
		scene.enter_room("H")
		var p=scene.matron_joint(part)
		check(scene.matron_part_at(p)==part,"pick joint %d"%part)
		check(scene.matron_part_at(Vector2.ZERO)==-1,"miss")
		scene.d.matron_fuse_state="grabbing"
		scene.d.matron_grab_tick=10
		var moved=scene.matron_joint(part)
		check(p.distance_to(moved)>20 and scene.matron_part_at(moved)==part,"moving joint %d"%part)
		scene.d.matron_fuse_state="idle"
		scene.act("target")
		check(scene.d.side==part and scene.d.targets[0].limbs[0].limb_part=="furnace:%d"%part,"selection updates socket")
		scene.d.targets[0].shell=1
		scene.d.hit(0,1,0,null,50)
		var pose=scene.matron_pose()
		check(pose.pump_broken==(part==4) and pose.heart_broken==(part==5),"separate sockets")
		check(scene.d.boss_native_broken_part==part and pose.bud>0,"regrowth starts")
		check(scene.flying_limbs.size()==1,"one fragment")
		if not scene.flying_limbs.is_empty():
			var fl=scene.flying_limbs[0]
			var spec=ed.flying_limb_spec(fl.zone,fl.species,fl.limb_part)
			check(fl.p.is_equal_approx(p) or fl.p.is_equal_approx(scene.matron_joint(part)),"flight origin")
			check(spec.path=="matron/pump.png" if part==4 else spec.path==Art.PUMP_ATLAS and spec.region==Art.MATRON_HEART.organ,"fragment %d"%part)
		scene.act("target")
		check(scene.d.side==part,"lock after break")
		scene.d.boss_regen_tick=scene.d.boss_regen_max-1
		scene.d.tick()
		check(scene.d.boss_bud_active and scene.matron_pose().bud==1.0,"grown bud")
	print("FURNACE_ART_TESTS: checks=%d failures=%d"%[checks,fails])
	quit(1 if fails else 0)
