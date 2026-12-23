extends SceneTree
const Art=preload("res://enemy_draw.gd")
const Lab=preload("res://lab_data.gd")
const Run=preload("res://reef_run.gd")
const Fight=preload("res://reef_fight.gd")
var checks=0
var failures=0

func check(ok:bool,label:String):
	checks+=1
	if not ok:
		failures+=1
		printerr("FAIL: ",label)

func _init():
	call_deferred("run")

func run():
	var ed=Art.new()
	var sheet=ed.tex(Art.ANGEL_ATLAS)
	check(sheet!=null and ed.tex(Art.CHAMBER_BG)!=null,"chamber textures")
	if not sheet:
		quit(1)
		return
	var bounds=Rect2(Vector2.ZERO,sheet.get_size())
	var regions=[]
	for piece in [Art.ANGEL_BODY,Art.ANGEL_WING,Art.ANGEL_STUMP,Art.ANGEL_HALO]:
		check(bounds.encloses(piece.organ) and piece.organ.has_point(piece.pivot),"region and pivot")
		for region in regions:
			check(not region.intersects(piece.organ),"separate cutouts")
		regions.append(piece.organ)
	var ids={}
	for zone in ["reef","bell","furnace","spire","chamber","endless"]:
		for i in 4:
			var cid=Art.chassis_id_for(zone,i)
			check(Art.CHASSIS_SPECS.has(cid),zone+str(i))
			ids[cid]=true
	check(ids.size()>=17,"17 distinct playable non-boss chassis")
	var spec=Art.CHASSIS_SPECS.ch_fission_angel
	check(Art.chassis_id_for("chamber",0)=="ch_fission_angel" and spec.independent_socket,"independent angel")
	check(spec.socket_type==Fight.socket_for("chamber",0) and spec.stump_local==Art.ANGEL_HINGE,"back socket")
	check(Art.chassis_id_for("endless",0)=="ch_gear_guard","endless unaffected")
	check(ed.flying_limb_spec("endless",0).path==Art.BELL_ATLAS,"endless flight")
	var scene=load("res://reef.tscn").instantiate()
	root.add_child(scene)
	scene.set_process(false)
	scene.sound.muted=true
	scene.store=Lab.new("",false)
	scene.store.data.boss_wins=4
	scene.store.data.chamber_unlocked=true
	scene.store.data.dive_zone="chamber"
	scene.journey=Run.new(scene.store)
	scene.trip=scene.journey.r
	scene.trip.seed=1
	scene.trip.visited="A"
	scene.trip.phase="fork"
	scene.journey.ensure_segment_frozen()
	var before=scene.trip.duplicate(true)
	for key in ["A","B","C","D","F","G"]:
		var unit=scene.map_representative(key)
		check(not unit.is_empty() and int(unit.species) in [0,1,2,3],key+" frozen map unit")
	check(scene.map_representative("B").species==0,"native angel on map")
	check(scene.map_representative("G").species==3,"elite on map")
	check(before==scene.trip,"read-only map")
	for room in ["B","G"]:
		scene.enter_room(room)
		var i=scene.d.creatures.find(0)
		check(i>=0,"seed 1 angel in "+room)
		if i<0:continue
		var u=scene.d.targets[i]
		var grafted=room=="G"
		check(u.limbs[0].grafted==grafted,"graft state")
		check("裂变天使" in scene._unit_display_name(i),"host name survives graft")
		var socket=Art.angel_transform(scene.point(i),.9,.7,0,.8)*Art.ANGEL_HINGE
		scene.angel_joints[i]=socket
		u.shell=1
		scene.d.hit(i,1,0,null,50)
		check(u.limbs[0].broken and not scene._is_unit_grafted(i),"detached")
		check(scene.flying_limbs.size()==1,"one fragment")
		if scene.flying_limbs.size()!=1:continue
		var fl=scene.flying_limbs[0]
		check(fl.p.is_equal_approx(socket),"moves with shoulder")
		var fs=ed.flying_limb_spec(fl.zone,fl.species,fl.limb_part)
		if grafted:
			check(fs.path=="crab/hive.png","graft takes priority")
		else:
			check(fs.path==Art.ANGEL_ATLAS and fs.region==Art.ANGEL_WING.organ,"native wing flight")
	scene.enter_room("H")
	var boss=scene.d.targets[0]
	boss.hp=boss.maximum/2
	scene.d._step_boss_mechanics()
	boss.hp=boss.maximum/4
	scene.d._step_boss_mechanics()
	check(scene.d.hijack_active and not scene.d.hijack_reversed,"outbound signal")
	scene.d._reverse_surge()
	check(scene.d.hijack_reversed and scene.flash("reverse_surge",1.45)>0,"reverse signal")
	test_creator(scene,ed)
	print("CHAMBER_ART_TESTS: chassis=%d checks=%d failures=%d"%[ids.size(),checks,failures])
	quit(1 if failures else 0)

func test_creator(scene,ed):
	var atlas=ed.tex(Art.CREATOR_ATLAS)
	check(atlas!=null and ed.tex(Art.CREATOR_BODY)!=null,"creator textures")
	if not atlas:return
	var bounds=Rect2(Vector2.ZERO,atlas.get_size())
	var used=[]
	for piece in Art.CREATOR_ARMS.values()+[Art.CREATOR_HEART]:
		check(bounds.encloses(piece.organ) and piece.organ.has_point(piece.pivot),"creator pivot")
		for region in used:check(not region.intersects(piece.organ),"separate creator parts")
		used.append(piece.organ)
	scene.enter_room("H")
	var f=scene.d
	var b=f.targets[0]
	check(f.select_boss_side(4) and f.boss_swap_kind=="mech","start with mechanical arm")
	check(scene.creator_part_at(Vector2.ZERO)==-1,"miss outside boss")
	for id in [4,5]:
		check(scene.creator_part_at(scene.creator_joint(id))==id,"pick creator joint %d"%id)
	f._start_windup(0,230,"creator_barrage","造物主武装蓄力")
	var rest=scene.creator_joint(4)
	b.windup=8
	var raised=scene.creator_joint(4)
	check(raised.distance_to(rest)>45 and scene.creator_part_at(raised)==4,"raised cannon moves hit area")
	for next in ["bio","sacred"]:
		var old=f.boss_swap_kind
		b.shell=1
		f.hit(0,1,1,null,50)
		check(scene.flying_limbs.size()==1,"one detached "+old)
		if not scene.flying_limbs.is_empty():
			var fl=scene.flying_limbs[0]
			var piece=ed.flying_limb_spec(fl.zone,fl.species,fl.limb_part)
			check(piece.path==Art.CREATOR_ATLAS and piece.region==Art.CREATOR_ARMS[old].organ,"correct flight "+old)
		f.tick()
		check(f.boss_swap_kind==next and b.shell>0 and not (4 in f.torn),"swap to "+next)
		check(f.broken_limbs.size()==1 and f.boss_native_broken_part==4 and not f.select_boss_side(5),"single native loot lock")
		scene.time+=1.1
		scene._advance_visuals(1.1)
		check(scene.creator_pose().attach==1.0,"replacement attached")
	b.shell=1
	f.hit(0,1,1,null,50)
	f.tick()
	check(f.boss_swap_count==2 and f.broken_limbs.size()==1 and scene.flying_limbs.is_empty(),"no third swap or extra loot")
	scene.enter_room("H")
	f=scene.d
	f.select_boss_side(5)
	f.targets[0].shell=1
	f.hit(0,1,1,null,50)
	f.tick()
	check(scene.creator_pose().heart_broken and not scene.creator_pose().arm_broken and f.boss_swap_count==0,"heart independent")
	if not scene.flying_limbs.is_empty():
		var fl=scene.flying_limbs[0]
		check(ed.flying_limb_spec(fl.zone,fl.species,fl.limb_part).region==Art.CREATOR_HEART.organ,"heart flight")
	else:check(false,"missing heart")
	for arm in [-1,0,1]:
		if arm<0:scene.store.unequip(0)
		else:scene.store.equip(scene.store.add_organ(arm))
		scene.enter_room("H")
		f=scene.d
		b=f.targets[0]
		b.hp=b.maximum/2
		f._step_boss_mechanics()
		check(f.grafted_part==arm and scene.main_arm_detached() and not f.ready(0),"steal actual arm %d"%arm)
		scene.time+=.7
		f.pressure=80 if arm==0 else 0
		f.grafted_atk_cd=1
		f._step_boss_mechanics()
		check(scene.ago("graft_backfire" if arm==0 else "graft_strike")==0,"counter or backfire")
		if arm==1:
			b.hp=b.maximum/4
			f._step_boss_mechanics()
		else:
			f.hit(0,1,1,null,60)
		check(f.grafted_reclaimed and not f.locked_slots.get(0,false),"returns and unlocks")
		scene.time+=.5
		check(not scene.main_arm_detached() and scene.store.circuit_parts()[0]==arm,"restored pose and equipment")
