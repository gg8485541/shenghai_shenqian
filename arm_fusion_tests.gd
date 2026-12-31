extends SceneTree
const Fusion=preload("res://arm_fusion.gd")
const Weapons=preload("res://arm_weapons.gd")
const Lab=preload("res://lab_data.gd")
const Circuit=preload("res://circuit.gd")

const ALL_SLOT0:=[0,1,10,11,12,13,14,15,16,17,38,39]
const ALL_SLOT1:=[2,3,18,19,20,21,22,40,41,42,43,44]
const NON_ARMS:=[-1,4,5,6,7,8,9,32]
const VOLLEYS={
	"markbow":[[14],[30]],
	"viper":[[8],[30]],
	"volley":[[10,14,18],[28,32,36]],
	"leech":[[12],[30]],
	"evo_bonewing_bow":[[10,24],[30,44]],
	"evo_rail_crossbow":[[16],[26]],
	"scatter":[[4,6,8],[20,22,24]],
	"mortar":[[16],[60]],
	"harpoon":[[14],[32]],
	"evo_ocular_rifle":[[4,13,22],[22,31,40]]
}
const RITUAL_HITS={"hunt":[32],"halo":[34],"silence":[18],"seasons":[30,44],"evo_phase_rift":[24,38],"sun":[30],"frost":[35],"evo_singularity":[30],"split":[30,44],"disc":[34,62]}
const TAKES:={
	"hunt":[10,"hunt",-1,"",-1,""],
	"halo":[-1,"",22,"halo",-1,""],
	"silence":[38,"silence",-1,"",-1,""],
	"seasons":[-1,"",22,"seasons",-1,""],
	"evo_phase_rift":[10,"evo_phase_rift",-1,"",-1,""],
	"b8_mix":[10,"seasons",22,"halo",38,"evo_phase_rift"],
	"sun":[10,"sun",-1,"",-1,""],
	"frost":[-1,"",22,"frost",-1,""],
	"evo_singularity":[38,"evo_singularity",-1,"",-1,""],
	"disc":[-1,"",22,"disc",-1,""],
	"split":[10,"split",-1,"",-1,""],
	"b7_mix":[10,"sun",22,"disc",38,"frost"],
	"markbow":[10,"markbow",-1,"",-1,""],
	"viper":[-1,"",22,"viper",-1,""],
	"volley":[17,"volley",-1,"",-1,""],
	"leech":[-1,"",22,"leech",-1,""],
	"evo_bonewing_bow":[10,"evo_bonewing_bow",-1,"",-1,""],
	"evo_rail_crossbow":[38,"evo_rail_crossbow",-1,"",-1,""],
	"b6_mix":[10,"evo_bonewing_bow",22,"viper",38,"volley"],
	"scatter":[11,"scatter",-1,"",-1,""],
	"mortar":[10,"mortar",-1,"",-1,""],
	"harpoon":[-1,"",22,"harpoon",-1,""],
	"evo_ocular_rifle":[38,"evo_ocular_rifle",-1,"",-1,""],
	"b5_mix":[10,"mortar",22,"harpoon",38,"evo_ocular_rifle"],
	"bore":[0,"lance",-1,"",-1,""],
	"torch":[10,"flamer",-1,"",-1,""],
	"press":[11,"maul",-1,"",-1,""],
	"carapace":[-1,"",22,"ram",-1,""],
	"combined":[10,"flamer",22,"ram",11,"maul"],
	"volt":[-1,"",19,"repeater",-1,""],
	"porcelain":[-1,"",21,"aegis",-1,""],
	"optic":[12,"rail",-1,"",-1,""],
	"briar":[-1,"",3,"thorn",-1,""],
	"b3_mix":[12,"rail",19,"repeater",12,"rail"],
	"red":[-1,"",3,"lance",-1,""],
	"nerve":[-1,"",19,"lance",-1,""],
	"metal":[0,"cleaver",2,"tower",11,"rail"],
	"bio":[1,"gun",22,"scythe",17,"markbow"],
	"vine":[14,"cleaver",3,"lance",14,"storm"],
	"claw":[1,"gun",-1,"",-1,""],
	"swallow":[-1,"",3,"cleaver",-1,""],
	"generic":[14,"cleaver",20,"gun",10,"swords"],
	"auger":[14,"cleaver",-1,"",-1,""],
	"pierce":[14,"lance",-1,"",-1,""]
}

var checks:=0
var failures:=0

func _initialize():
	call_deferred("run")

func check(ok:bool,label:String):
	checks+=1
	if not ok:
		failures+=1
		if failures<=20:printerr("FAIL ",label)

func test_modes():
	for part in ALL_SLOT0:
		check(Fusion.mode(part) in ["metal","bio","vine"],"slot0 mode %d"%part)
	for part in ALL_SLOT1:
		check(Fusion.mode(part) in ["metal","bio","vine"],"slot1 mode %d"%part)
	for part in NON_ARMS:
		check(Fusion.mode(part)=="","non-arm mode %d"%part)
	check(Fusion.mode(40)=="metal","part 40 is metal")
	check(Fusion.mode(1)=="bio" and Fusion.mode(22)=="bio" and Fusion.mode(17)=="bio","bio parts")
	check(Fusion.mode(3)=="vine" and Fusion.mode(14)=="vine" and Fusion.mode(19)=="vine","vine parts")

func test_profiles():
	check(Weapons.Raven.applies({"weapon":"volley"}),"standard storm raven")
	check(Weapons.Raven.applies({"weapon":"volley","shape":"raven","mastery":{}}),"awakened raven")
	for shape in ["rain","hunter"]:
		check(not Weapons.Raven.applies({"weapon":"volley","shape":shape,"mastery":{}}),"preserve "+shape)
	check(not Weapons.Raven.applies({"weapon":"volley","evolution":"extra"}),"preserve evolution")
	for pair in [[0,0],[1,0],[14,0],[2,1],[22,1],[3,1],[11,4],[17,4],[14,4]]:
		var part:int=pair[0]
		var slot:int=pair[1]
		for id in Weapons.LIST:
			var fam:String=Weapons.family_of(id)
			var f:Dictionary=Fusion.profile(slot,part,id,fam,0.16,12)
			var ok:bool=f.offset.is_finite() and is_finite(f.angle) and is_finite(f.scale) and is_finite(f.length) and is_finite(f.stow)
			check(ok,"finite profile p=%d s=%d w=%s"%[part,slot,id])

	# Bio action priority: tucked during active slash, no fighting swing.
	for pair in [[0,1,"gun"],[1,22,"scythe"],[4,17,"markbow"]]:
		var f_slash:Dictionary=Fusion.profile(pair[0],pair[1],pair[2],Weapons.family_of(pair[2]),0.14,14)
		check(f_slash.stow>0.9 and f_slash.swing<0.05,"bio tuck priority p=%d w=%s stow=%.3f swing=%.3f"%[pair[1],pair[2],f_slash.stow,f_slash.swing])
		var f_idle:Dictionary=Fusion.profile(pair[0],pair[1],pair[2],Weapons.family_of(pair[2]),-1.0,14)
		check(f_idle.stow==0.0 and f_idle.swing>0.5,"bio idle weapon active p=%d w=%s"%[pair[1],pair[2]])

	# Vine swallow: cleaver hidden during launch/growth, visible at rest, never double-exposed.
	for pair in [[0,14,"cleaver"],[1,3,"cleaver"]]:
		var fam:String=Weapons.family_of(pair[2])
		var f_rest0:Dictionary=Fusion.profile(pair[0],pair[1],pair[2],fam,-1.0,-100)
		var f_rest1:Dictionary=Fusion.profile(pair[0],pair[1],pair[2],fam,0.85,85)
		check(f_rest0.cover==0.0 and f_rest0.growth==0.0 and f_rest1.cover==0.0 and f_rest1.growth==0.0,"vine swallow rest %s"%pair[2])
		var f_peak:Dictionary=Fusion.profile(pair[0],pair[1],pair[2],fam,0.24,24)
		check(f_peak.cover>=0.99 and f_peak.growth>=0.99 and f_peak.launch>=0.95,"vine swallow peak %s"%pair[2])
		var double_exposed:=false
		for k in 91:
			var age:float=float(k)*0.01
			var fk:Dictionary=Fusion.profile(pair[0],pair[1],pair[2],fam,age,k)
			if age>=0.11 and age<=0.46 and fk.cover<0.99:
				check(false,"vine swallow uncovered at %.2f %s"%[age,pair[2]])
			if fk.cover<0.92 and fk.growth>0.15:
				double_exposed=true
		check(not double_exposed,"vine swallow no double exposure %s"%pair[2])

	# Vine pierce: lance stays visible, no swallow/auger, full launch at peak.
	for pair in [[0,14,"lance"],[1,3,"lance"]]:
		var fp:Dictionary=Fusion.profile(pair[0],pair[1],pair[2],"冷兵器",0.22,22)
		check(fp.pierce and fp.cover==0.0 and fp.growth==0.0 and fp.launch>=0.95,"vine pierce %d"%pair[1])

	# Metal rotor preserved.
	var fr_peak:Dictionary=Fusion.profile(0,0,"cleaver","冷兵器",0.25,25)
	var fr_rest:Dictionary=Fusion.profile(0,0,"cleaver","冷兵器",-1.0,-100)
	check(fr_peak.rotor and fr_peak.split>0.9 and fr_rest.split==0.0,"metal rotor")

	# A coincident cast must keep wrist travel without driving a second shoulder.
	for pair in [[0,10,"maul",26],[0,10,"evo_magma_axe",15],[1,22,"scythe",18]]:
		var t:int=pair[3]
		var solo:=Fusion.profile(pair[0],pair[1],pair[2],"冷兵器",-1.,t)
		var both:=Fusion.profile(pair[0],pair[1],pair[2],"冷兵器",t*.01,t)
		var organ:=Fusion.profile(pair[0],pair[1],pair[2],"冷兵器",t*.01,1000)
		check(both.wep_drive>=.9*solo.wep_drive and both.wep_drive>.8,"simultaneous drive "+pair[2])
		check(organ.wep_drive==0. and both.body_mul<.2,"shoulder isolation "+pair[2])
		check(absf(both.angle-organ.angle)>.6 and both.offset.x>60.,"wrist clearance "+pair[2])
	# Batch 4: force_style covers all 48 weapons & heavy melee kinematics peak at expected ticks.
	for id in Weapons.LIST:
		var st:String=Fusion.force_style(id,Weapons.family_of(id))
		check(st!="","force_style non-empty "+id)
	var maul_wind:Dictionary=Fusion.profile(0,10,"maul","冷兵器",-1.0,10)
	var maul_hit:Dictionary=Fusion.profile(0,10,"maul","冷兵器",-1.0,26)
	var maul_rec:Dictionary=Fusion.profile(0,10,"maul","冷兵器",-1.0,42)
	check(maul_wind.wep_wind>0.5 and maul_hit.wep_drive>0.8 and maul_rec.wep_recoil>0.2,"maul heavy weight curve")
	var scythe_wind:Dictionary=Fusion.profile(1,22,"scythe","冷兵器",-1.0,8)
	var scythe_reap:Dictionary=Fusion.profile(1,22,"scythe","冷兵器",-1.0,19)
	check(scythe_wind.kin.shift.x>10. and scythe_reap.kin.shift.x<0.,"scythe inward reap shift")
	check(Fusion.handles_flight(maul_hit,{"weapon":"maul","index":0}),"maul suppresses floating icon")
	check(not Fusion.handles_flight(maul_hit,{"weapon":"maul","index":0,"evolution":"x"}),"evo flight not suppressed")
	var ven_f:Dictionary=Fusion.profile(0,12,"venom","魔法",-1.0,15)
	check(not Fusion.handles_flight(ven_f,{"weapon":"venom","index":0}),"venom keeps InkFX Trio")
	var storm_f:Dictionary=Fusion.profile(0,12,"storm","魔法",-1.0,15)
	check(Fusion.handles_flight(storm_f,{"weapon":"storm","index":0}),"storm uses sky-strike manifestation")

func test_live_room():
	var gpu:=DisplayServer.get_name()!="headless"
	var room=load("res://engine_room.tscn").instantiate()
	root.add_child(room)
	room.set_process(false)
	room.practice_session=true
	room.training=1
	room.shake_on=false
	room.paused=false
	room.sound.muted=true

	for name in TAKES:
		room.training=3 if name in ["volley","b6_mix","split","b7_mix","hunt","evo_phase_rift","b8_mix"] else 1
		var row:Array=TAKES[name]
		var lab=Lab.new("",false)
		if row[4]>=0:lab.equip(lab.add_organ(32))
		for i in 3:
			var slot:int=[0,1,4][i]
			if row[2*i]<0:continue
			check(lab.equip_to_slot(lab.add_organ(row[2*i]),slot) and lab.set_weapon(slot,row[2*i+1]),"equip %s slot %d"%[name,slot])
		if name=="generic":check(lab.toggle_arm_visual(0),"generic toggle")
		room.use_loadout(lab)
		room.reset()
		room.body_install.advance(3.)
		room.mild_gore=false
		var sampled:={}
		var times:=[-1,0,15,26,35,48,53,62,68,73]
		if name in RITUAL_HITS or name in ["b7_mix","b8_mix"]:
			times=[-1,0,7,8,11,12,13,14,17,18,20,23,24,29,30,31,32,33,34,35,37,38,40,43,44,48,54,61,62,72,81,82]
		elif name in Fusion.Bows.COLORS or name=="b6_mix":
			times=[-1,0,7,8,9,10,11,12,13,14,15,16,17,18,23,24,25,26,27,28,29,30,31,32,35,36,43,44,60]
		elif name in VOLLEYS or name in ["b5_mix","bio"]:
			times=[-1,0,3,4,6,8,13,14,15,16,19,20,22,24,30,31,32,40,59,60,80]
		for tick in times:
			if tick==0:
				for slot in [0,1,4]:
					if room.parts[slot]>=0:
						var ctx=room.d.root_event(slot)
						room.d.begin(slot,Circuit.NORMAL,ctx)
						room.d.perform(slot,ctx)
			while room.d.clock<tick:room.d.tick()
			room.time=1.+maxi(tick,0)*.01
			room.queue_redraw()
			if gpu:await RenderingServer.frame_post_draw
			else:await process_frame
			for slot in [0,1,4]:
				if room.parts[slot]<0:continue
				check(room.arm_frames.has(slot),"frame present %s s=%d t=%d"%[name,slot,tick])
				if room.arm_frames.has(slot):
					var f:Dictionary=room.arm_frames[slot]
					var has_pts:bool=f.get("anchor",Vector2.INF).is_finite() and f.get("mount",Vector2.INF).is_finite() and f.get("port",Vector2.INF).is_finite()
					check(has_pts,"finite draw pts %s s=%d t=%d"%[name,slot,tick])
					if f.id in RITUAL_HITS:
						var hits:Array=RITUAL_HITS[f.id]
						for wave in hits.size():
							if tick>hits[wave]:continue
							var count:=0
							for fx in room.skill_vfx:
								if fx.src_slot==slot and fx.meta.get("ritual",false) and fx.meta.wave==wave:
									count+=1
									check(fx.dst_pos.distance_to(room.point(fx.follow))<1.,"confirmed target "+f.id)
							check(count==int(tick==hits[wave]),"actual ritual contact "+str([name,tick,wave]))
						if f.id in ["sun","disc"]:
							var release:=8 if f.id=="disc" else 12
							var key:=[slot,f.id,0,0,0,hits[0]]
							var live:Dictionary=room.events.get("flight_ports",{})
							check(live.has(key)==(tick>=release and tick<hits[0]),"release "+str([name,tick]))
							if tick==release:sampled[key]=f.port
							if live.has(key):check(live[key]==sampled[key],"fixed origin "+f.id)
						if f.id=="disc":
							var lock:Dictionary=room.events.get("fusion_target"+str(slot),{})
							check(f.thrown==(tick>=8 and tick<82),"single disc body")
							check(lock.has("disc_turn")==(tick>=34) and lock.has("return_from")==(tick>=62),"disc handoff "+str(tick))
					if f.id in VOLLEYS:
						if f.id=="harpoon":
							check((Fusion.rail_fraction(f)<1.)==(tick>=14 and tick<50),"harpoon unload and reload")
						var windows:Array=VOLLEYS[f.id]
						var live:Dictionary=room.events.get("flight_ports",{})
						for j in windows[0].size():
							var start:int=windows[0][j]
							var key:=[slot,f.id,0,j,j,windows[1][j]]
							var flying:bool=tick>=start and tick<windows[1][j]
							if f.id=="volley" and tick<=windows[1][j]:
								var strikes:=0
								for fx in room.skill_vfx:
									if fx.src_slot==slot and fx.meta.get("raven",false) and fx.meta.wave==j:
										strikes+=1
										check(fx.dur==Weapons.Raven.LIFE and fx.dst_pos.is_finite(),"raven strike anchor")
								check(strikes==int(tick==windows[1][j]),"no early or duplicate raven strike "+str(key))
							check(live.has(key)==flying,"release window "+str([name,key,tick]))
							if not live.has(key):continue
							if tick==start:
								var launch_port:Vector2=f.ports[j%f.ports.size()] if f.has("ports") else f.port
								check(launch_port.distance_to(live[key])<.01,"actual muzzle "+str(key))
								sampled[key]=live[key]
							check(sampled.get(key,Vector2.INF)==live[key],"frozen origin "+str(key))
					if name in ["bore","torch","press","carapace","volt","porcelain","optic","briar"]:
						check(f.coupled and f.binding.visual==name and f.port.x>f.anchor.x,"coupled outlet "+name)
					if name=="press" and tick==26:check(f.wave_tip.distance_to(f.target)<.1,"press arrival at maul impact")
					if name=="b3_mix" and slot==4:check(f.eye_port.y<room.diver.joints[4].y-70.,"back eye above spine")
					if name=="volt":
						check(f.get("ports",PackedVector2Array()).size()==2 and f.ports[0].distance_to(f.ports[1])>5.,"volt dual rails")
					if name=="optic":
						check(f.port.distance_to(f.anchor)>40.,"optic calibrated muzzle")
					if name in ["combined","b3_mix"]:check(f.coupled==(slot!=4),"spine fallback "+name)
					if name=="generic":
						if slot==0:check(not f.has("action") and f.growth==0.,"no exclusive")
						if slot==1:check(f.ports.size()==3 and f.binding.socket=="grip","grip barrels")
						if slot==4:check(f.binding.socket=="levitate","back orbit")
					if name in ["red","nerve","pierce","swallow","auger"]:
						check(f.has("action") and f.action.strain==room.parts[slot],"vine skin matches slot")
						if tick==26:check(f.port.x>f.target.x+200.,"exit beyond target "+name)
					if name=="claw":
						check(room.hero_feet.distance_to(room.HERO)<.01,"no dash during sickle swing")
						if tick==53:check(f.action.tucked==1. and f.edge.x<650.,"release at wrist")
						if tick==62:check(f.wave_tip.x>f.edge.x and f.wave_tip.x<f.target.x,"wave is airborne")
						if tick==73:
							check(f.wave_tip.distance_to(f.target)<1.,"wave reaches torso")
							check(room.arm_actions.recoil(room)>.95,"local target recoil")
							room.arm_actions.feedback(room)
							check(room.events.has("sickle_cut"),"contact feedback")
					if name=="metal" and slot==0 and tick==26:
						check(f.port.x>f.target.x and f.action.split>.99,"extended twin rotor")

	# Verify real guard counter for F12 briar and real ward absorption for F10 porcelain.
	for special in [["briar",3,"thorn"],["porcelain",21,"aegis"]]:
		var lab_s=Lab.new("",false)
		lab_s.equip_to_slot(lab_s.add_organ(special[1]),1)
		lab_s.set_weapon(1,special[2])
		room.use_loadout(lab_s)
		room.reset()
		room.body_install.advance(3.)
		if special[0]=="porcelain":
			room.d.add_ward(5.,"unrelated",300)
			room.d.dummy=false
			room.d.take_player_damage(2.)
			room.d.dummy=true
			room.events.guard=room.time
			room.queue_redraw()
			if gpu:await RenderingServer.frame_post_draw
			else:await process_frame
			var idle_guard:Dictionary=room.arm_frames.get(1,{})
			check(not idle_guard.get("ward_active",true) and idle_guard.get("block_flash",1.)==0.,"unrelated barrier must not flash F10")
		var ctx_s=room.d.root_event(1)
		room.d.begin(1,Circuit.NORMAL,ctx_s)
		room.d.perform(1,ctx_s)
		while room.d.clock<10:room.d.tick()
		var prev_dummy:bool=room.d.dummy
		room.d.dummy=false
		room.d.take_player_damage(12.0)
		room.d.dummy=prev_dummy
		while room.d.clock<16:room.d.tick()
		room.time=1.16
		room.queue_redraw()
		if gpu:await RenderingServer.frame_post_draw
		else:await process_frame
		var fs:Dictionary=room.arm_frames.get(1,{})
		check(fs.get("coupled",false) and fs.get("port",Vector2.INF).is_finite(),"real event "+special[0])
		if special[0]=="porcelain":check(fs.get("block_flash",0.)>.5,"porcelain actual ward absorption")
		if special[0]=="briar":check(bool(fs.get("counter",false)),"briar real guard counter")

	# Verify rear-target alignment in multi-enemy training=3 for F09 volt and F11 optic.
	room.training=3
	for rear_case in [[0,12,"rail"],[1,19,"repeater"]]:
		var lab_r=Lab.new("",false)
		lab_r.equip_to_slot(lab_r.add_organ(rear_case[1]),rear_case[0])
		lab_r.set_weapon(rear_case[0],rear_case[2])
		room.use_loadout(lab_r)
		room.reset()
		room.body_install.advance(3.)
		room.time=1.10
		room.queue_redraw()
		if gpu:await RenderingServer.frame_post_draw
		else:await process_frame
		var fr:Dictionary=room.arm_frames.get(rear_case[0],{})
		check(fr.get("coupled",false) and fr.target.distance_to(room.point(room.d.rear()))<1.,"rear target "+rear_case[2])
		# A rear target can die before the projectile arrives. Follow the fallback,
		# then keep the actual contact point through the recovery.
		Weapons.fire(room.d,rear_case[0])
		var first:int=room.d.rear()
		room.d.targets[first].hp=0
		room.d.focus=0
		var impact_tick:=20 if rear_case[2]=="rail" else 30
		# Dummy tick restores defeated dummies. Resolve the queued impact directly.
		room.d.clock=impact_tick
		room.d.impacts()
		room.d.focus=1
		room.queue_redraw()
		if gpu:await RenderingServer.frame_post_draw
		else:await process_frame
		check(room.arm_frames[rear_case[0]].target.distance_to(room.point(0))<1.,"retargeted shot "+rear_case[2])
	room.training=1

	# Verify mild_gore path renders cleanly on vine, bio, Batch 2 & Batch 3.
	for name in ["bio","vine","torch","carapace","volt","briar","leech","b6_mix","b7_mix","split","evo_singularity"]:
		var row:Array=TAKES[name]
		var lab=Lab.new("",false)
		if row[4]>=0:lab.equip(lab.add_organ(32))
		for i in 3:
			var slot:int=[0,1,4][i]
			if row[2*i]<0:continue
			lab.equip_to_slot(lab.add_organ(row[2*i]),slot)
			lab.set_weapon(slot,row[2*i+1])
		room.use_loadout(lab)
		room.reset()
		room.body_install.advance(3.)
		room.mild_gore=true
		for slot in [0,1,4]:
			if room.parts[slot]>=0:
				var ctx=room.d.root_event(slot)
				room.d.begin(slot,Circuit.NORMAL,ctx)
				room.d.perform(slot,ctx)
		while room.d.clock<19:room.d.tick()
		room.time=1.19
		room.queue_redraw()
		if gpu:await RenderingServer.frame_post_draw
		else:await process_frame
		for slot in [0,1,4]:
			if room.parts[slot]>=0:
				check(room.arm_frames.has(slot) and room.arm_frames[slot].get("port",Vector2.INF).is_finite(),"mild_gore %s s=%d"%[name,slot])

	# Batch 4: multi-arm hierarchy (primary / secondary / support) & bio deformation live room checks.
	var lab_m=Lab.new("",false)
	lab_m.equip(lab_m.add_organ(32))
	lab_m.equip_to_slot(lab_m.add_organ(10),0)
	lab_m.set_weapon(0,"evo_magma_axe")
	lab_m.equip_to_slot(lab_m.add_organ(22),1)
	lab_m.set_weapon(1,"scythe")
	lab_m.equip_to_slot(lab_m.add_organ(12),4)
	lab_m.set_weapon(4,"storm")
	room.use_loadout(lab_m)
	room.reset()
	room.body_install.advance(3.)
	room.mild_gore=false
	for slot in [0,1,4]:
		var ctx_m=room.d.root_event(slot)
		room.d.begin(slot,Circuit.NORMAL,ctx_m)
		room.d.perform(slot,ctx_m)
	while room.d.clock<16:room.d.tick()
	room.time=1.16
	room.queue_redraw()
	if gpu:await RenderingServer.frame_post_draw
	else:await process_frame
	var roles:={}
	for slot in [0,1,4]:
		var fm:Dictionary=room.arm_frames.get(slot,{})
		check(not fm.is_empty() and fm.get("port",Vector2.INF).is_finite(),"b4 3-arm finite s=%d"%slot)
		roles[fm.get("role","")]=slot
	check(roles.has("primary") and roles.has("secondary") and roles.has("support"),"b4 3-arm distinct roles "+str(roles))
	var p_slot:int=int(roles.get("primary",0))
	var s_slot:int=int(roles.get("secondary",1))
	var u_slot:int=int(roles.get("support",4))
	check(room.arm_frames[p_slot].vfx_gain>room.arm_frames[s_slot].vfx_gain and room.arm_frames[s_slot].vfx_gain>room.arm_frames[u_slot].vfx_gain,"b4 monotonic vfx_gain")
	check(room.arm_frames[p_slot].depth_order>room.arm_frames[s_slot].depth_order and room.arm_frames[s_slot].depth_order>=room.arm_frames[u_slot].depth_order,"b4 monotonic depth_order")

	check(room.arm_frames[0].confirmed and not room.arm_frames[1].confirmed and not room.arm_frames[4].confirmed,"axe precedes sickle and lightning")
	for t in [18,29,30]:
		while room.d.clock<t:room.d.tick()
		room.time=1.+t*.01
		room.queue_redraw()
		if gpu:await RenderingServer.frame_post_draw
		else:await process_frame
		check(room.arm_frames[1].confirmed and room.arm_frames[4].confirmed==(t>=30),"impact timing "+str(t))
	# Single active off-hand bio arm becomes primary when slot 0 is idle.
	var lab_o=Lab.new("",false)
	lab_o.equip_to_slot(lab_o.add_organ(18),1)
	lab_o.set_weapon(1,"blood")
	room.use_loadout(lab_o)
	room.reset()
	room.body_install.advance(3.)
	var ctx_o=room.d.root_event(1)
	room.d.begin(1,Circuit.NORMAL,ctx_o)
	room.d.perform(1,ctx_o)
	while room.d.clock<18:room.d.tick()
	room.time=1.18
	room.queue_redraw()
	if gpu:await RenderingServer.frame_post_draw
	else:await process_frame
	check(room.arm_frames.get(1,{}).get("role","")=="primary","single active off-hand is primary")

	check(not room.arm_frames[1].confirmed,"no early siphon")
	while room.d.clock<30:room.d.tick()
	room.time=1.30
	room.queue_redraw()
	if gpu:await RenderingServer.frame_post_draw
	else:await process_frame
	check(room.arm_frames[1].confirmed,"siphon after hit")

	# Verify modern room stage & targets in training=1, 3, and 0 modes.
	check(room._room_enemy!=null and room._room_stage!=null,"room enemy & stage initialized")
	if gpu:check(room._room_bg!=null,"room 2.5D depth bg mounted on GPU")
	for mode_t in [1,3,0]:
		room.training=mode_t
		room.reset()
		room.body_install.advance(3.)
		room.queue_redraw()
		if gpu:await RenderingServer.frame_post_draw
		else:await process_frame
		check(room.d.targets.size()>=(3 if mode_t==3 else 1),"room targets mode %d"%mode_t)

	root.get_node("AudioHub").stop_bgm(0.)
	room.sound.stop_all()
	room.queue_free()
	await create_timer(.12).timeout

func run():
	test_modes()
	test_profiles()
	await test_live_room()
	print("ARM_FUSION_TESTS gpu=",DisplayServer.get_name()!="headless"," checks=",checks," failures=",failures)
	quit(1 if failures else 0)
