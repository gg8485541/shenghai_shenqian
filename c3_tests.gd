extends SceneTree
const Lab=preload("res://lab_data.gd")
const Run=preload("res://reef_run.gd")
const Fight=preload("res://reef_fight.gd")
const Circuit=preload("res://circuit.gd")

var fails=0
var passed=0

func ok(cond, msg):
	if cond:
		passed+=1
	else:
		fails+=1
		print("FAIL: ", msg)

func _sim_fight(f:Fight, max_cs:=22000):
	var steps=0
	while not f.over() and steps<max_cs:
		f.tick()
		steps+=1
	return f.hp>0 and f.over()

func _init():
	# 1. Data layer: 7 Hearts, 12 Gene-Seeds, 6 Factions (+wild), 7 Traits, 3 Relic Powers, +10 cap
	var path="user://test_c3_save.json"
	if FileAccess.file_exists(path):DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	var s=Lab.new(path,false)
	s.load_save()
	ok(Lab.HEARTS.size()==7, "HEARTS should have 7 endgame hearts")
	ok(Lab.GENE_SEEDS.size()==12, "GENE_SEEDS should have all 12 gene seeds")
	ok(Lab.FACTION_VARIANTS.size()==7, "FACTION_VARIANTS should have wild + 6 factions")
	ok(Lab.TRAITS.size()==7, "TRAITS should have 7 innate traits")
	ok(Lab.RELIC_POWERS.size()==3, "RELIC_POWERS should have 3 unique-max-tier relics")
	s.data.boss_wins=1
	s.data.bell_wins=1
	s.data.furnace_unlocked=true
	s.data.furnace_wins=1
	s.data.spire_unlocked=true
	s.data.spire_wins=1
	ok(s.tier_cap()==10, "tier_cap rises to 10 after spire win")
	ok(s.set_dive_zone("spire"), "set_dive_zone accepts spire when unlocked")
	ok(s.heart_unlocked("heart_ichor") and s.heart_unlocked("heart_abyss") and s.heart_unlocked("heart_mimic"), "all 3 endgame hearts unlock")
	ok(s.seed_unlocked("seed_fetal_coil") and s.seed_unlocked("seed_vent_spines") and s.seed_unlocked("seed_sacred_porcelain") and s.seed_unlocked("seed_ocular_node") and s.seed_unlocked("seed_leech_nest"), "all 5 new gene seeds unlock")

	# 2. Endgame Hearts: heart_ichor, heart_abyss, heart_mimic
	var f_ich=Circuit.new(Circuit.FIRE,true,true,0,0,true,{},{},"heart_ichor")
	f_ich.cd[0]=200
	f_ich.targets[0].hp=1000
	f_ich.targets[0].maximum=1000
	f_ich.apply_status(0,"brand_hex",1,400)
	f_ich.targets[0].brand_hex=30.0
	var hp_before=f_ich.targets[0].hp
	f_ich.add_ichor(80.0)
	ok(f_ich.cd[0]<=100, "heart_ichor judgment reduces slot 0 CD by 1.0s")
	ok(hp_before-f_ich.targets[0].hp>=120, "净血祝圣 boosts ichor judgment vs brand_hex by +35%% (dmg=%d)"%(hp_before-f_ich.targets[0].hp))

	var f_aby=Circuit.new(Circuit.FIRE,true,true,0,0,true,{},{},"heart_abyss")
	ok(absf(f_aby.current_haste()-0.90)<0.01, "heart_abyss lowers base haste to 0.90x")
	f_aby.apply_status(0,"stasis",1,500)
	ok(int(f_aby.targets[0].stasis_end)>=f_aby.clock+695, "heart_abyss extends stasis duration by +40%%")

	var f_mim=Circuit.new(Circuit.FIRE,true,true,0,0,true,{},{},"heart_mimic")
	f_mim.targets[0].shell=10
	f_mim.hit(0,20,0,null,20)
	ok(f_mim.mimic_stacks>=1 and f_mim.overclock_end>f_mim.clock, "heart_mimic grants overclock + mimic stack on break")

	# 3. 5 New Gene-Seeds
	var f_fet=Circuit.new(Circuit.FIRE,true,true,0,0,true,{},{"frame":"seed_fetal_coil"},"heart_embryo")
	f_fet.hp=100
	f_fet.take_player_damage(20.0,true)
	ok(f_fet.hp==84, "seed_fetal_coil reduces multi-hit damage by 20%% (hp=%d)"%f_fet.hp)

	var f_vnt=Circuit.new(Circuit.FIRE,true,true,0,0,true,{},{"dermal":"seed_vent_spines"},"heart_embryo")
	f_vnt.pressure=100
	f_vnt.discharge()
	ok(f_vnt.until==f_vnt.clock+750, "seed_vent_spines extends discharge overdrive by +1.5s")

	var f_prc=Circuit.new(Circuit.FIRE,true,true,0,0,true,{},{"dermal":"seed_sacred_porcelain"},"heart_embryo")
	for _k in 205:f_prc.tick()
	ok(f_prc.ward>=1.9 and f_prc.ichor_enabled, "seed_sacred_porcelain generates ward every 2s and enables ichor")

	# 4. Cross-lineage Resonance ⑤: 神经截停 (debuff spread on break + 40% borrow boost)
	var f_int=Circuit.new(Circuit.FIRE,true,true,0,0,true,{},{},"heart_embryo")
	f_int.targets[0].shell=10
	f_int.apply_status(0,"stasis",2,500)
	f_int.apply_status(0,"blight",2,500)
	f_int.hit(0,15,0,null,20)
	ok(f_int.neural_intercept_bonus and int(f_int.targets[1].get("blight",0))>=2, "神经截停 spreads debuffs to ally and arms +40%% borrow")

	# 5. Unique-max-tier Relic Powers (同名取高，不累加)
	var relic_load={
		0:{"part":Circuit.FIRE[0],"tier":5,"branch":"","branch5":"","innate":"payback","instinct":"","faction_variant":"bone_court","relic_power":"relic_dual_port","relic_tier":1},
		1:{"part":Circuit.FIRE[1],"tier":5,"branch":"","branch5":"","innate":"shatter_ward","instinct":"","faction_variant":"rot_garden","relic_power":"relic_dual_port","relic_tier":3},
		2:{"part":Circuit.FIRE[2],"tier":5,"branch":"","branch5":"","innate":"ember_echo","instinct":"","faction_variant":"deep_abyss","relic_power":"relic_ichor_leech","relic_tier":2},
	}
	var f_rel=Circuit.new(Circuit.FIRE,true,true,0,0,true,relic_load,{},"heart_embryo")
	ok(int(f_rel.relic_tiers.get("relic_dual_port",0))==3 and f_rel.max_hops==6, "relic_dual_port takes max tier 3 (+2 hops -> 6, not additive)")
	ok(f_rel.ichor_enabled, "relic_ichor_leech / bone_court enables ichor")

	# 6. 10 Enemy Traits + Mutex Rules (200-seed deterministic stress test)
	ok(Fight.ENEMY_TRAITS.size()==10, "ENEMY_TRAITS has all 10 three-tier traits")
	var mutex_ok=true
	for seed_i in 200:
		var rng=RandomNumberGenerator.new()
		rng.seed=1000+seed_i
		var units=[]
		for _u in 4:units.append({"shell_dr":0.08,"traits":{},"summon":false})
		Fight.assign_enemy_traits(units,rng,3,2)
		var wave_lr=0
		for u in units:
			var tm:Dictionary=u.traits
			if tm.has("tr_thorns_shell") and tm.has("tr_carapace_molt"):mutex_ok=false
			if tm.has("tr_ward_crush") and tm.has("tr_fast_windup"):mutex_ok=false
			if tm.has("tr_link_shield") or tm.has("tr_limb_regen"):wave_lr+=1
		if wave_lr>1:mutex_ok=false
	ok(mutex_ok, "200-seed stress test: 0 mutex violations in enemy trait generator")

	# 7. Layer IV Spire: Spore-Neural Tide reversal + Boss 盲眼司祭 + Full route balance (FIRE & BROOD)
	var r_sp=Run.new(s)
	r_sp.r.zone="spire"
	r_sp.r.depth=1
	r_sp.r.room="A"
	var f_tide=Fight.new(Circuit.FIRE,true,true,50,0,true,{},{},"heart_ichor")
	f_tide.enter(r_sp.r)
	f_tide.tide_break_armed=true
	f_tide.apply_player_status("blight",2,500)
	f_tide.next_tide=f_tide.clock+1
	f_tide.tick()
	ok(f_tide.tide_reversals>=1 and int(f_tide.player_statuses.get("blight",0))==0, "Spire tide reversal cleanses player blight and shocks enemies")

	# Full Spire normal route balance check (FIRE + BROOD with endgame loadout)
	for build in [
		["FIRE",Circuit.FIRE,"heart_ichor",{"frame":"seed_ossmodula","dermal":"seed_sacred_porcelain","gland":"seed_ocular_node"}],
		["BROOD",Circuit.BROOD,"heart_mimic",{"frame":"seed_ossmodula","dermal":"seed_vent_spines","gland":"seed_leech_nest"}],
	]:
		var boost={}
		for sl in 6:
			boost[sl]={"part":build[1][sl],"tier":8,"branch":"","branch5":"","innate":"payback" if sl==0 else "","instinct":"","faction_variant":"bone_court" if sl==0 else ("deep_abyss" if sl==1 else "rot_garden"),"relic_power":"relic_ichor_leech" if sl==0 else "","relic_tier":2 if sl==0 else 0,"sub_action":""}
		var s2=Lab.new("user://test_c3_bal.json",false)
		s2.load_save()
		s2.data.spire_unlocked=true
		s2.set_dive_zone("spire")
		var r2=Run.new(s2)
		var route_ok=true
		for rm in ["A","B","D","E","G","H"]:
			if rm=="E":
				r2.r.hp=mini(100,r2.r.hp+25)
				continue
			r2.r.room=rm
			var fm=Fight.new(build[1],true,true,50 if build[1][0]==0 else 0,0,true,boost,build[3],build[2])
			fm.enter(r2.r)
			if not _sim_fight(fm):
				route_ok=false
				print("  Spire balance fail on ", build[0], " room ", rm, " hp=", fm.hp, " clock=", fm.clock)
				break
			r2.r.hp=maxi(1,int(round(fm.hp*100.0/fm.max_hp)))
		ok(route_ok, "Spire normal route clearable with %s (endgame build)"%build[0])

	if FileAccess.file_exists(path):DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	print("C3_TESTS: passed=", passed, " failed=", fails)
	quit(1 if fails>0 else 0)
