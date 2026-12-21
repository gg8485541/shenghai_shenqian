extends SceneTree
const Lab=preload("res://lab_data.gd")
const Run=preload("res://reef_run.gd")
const Fight=preload("res://reef_fight.gd")
const Circuit=preload("res://circuit.gd")
const OrganGen=preload("res://organ_gen.gd")

var fails=0
var passed=0

func ok(cond, msg):
	if cond:
		passed+=1
	else:
		fails+=1
		print("FAIL: ", msg)

func _sim_fight(f:Fight, max_cs:=18000):
	var steps=0
	while not f.over() and steps<max_cs:
		f.tick()
		steps+=1
	return f.hp>0 and f.over()

func _init():
	# 1. Data layer: Hearts, Gene-Seeds, Heretic variant, 6-way Umbilicals, +8 cap
	var path="user://test_c2_save.json"
	if FileAccess.file_exists(path):DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	var s=Lab.new(path,false)
	s.load_save()
	ok(Lab.HEARTS.size()>=4, "HEARTS should have at least 4 entries")
	ok(Lab.FACTION_VARIANTS.has("heretic_lab"), "FACTION_VARIANTS should include heretic_lab")
	ok(Lab.GENE_SEEDS.has("seed_magma_hide") and Lab.GENE_SEEDS.has("seed_furnace_gland") and Lab.GENE_SEEDS.has("seed_shoulder_maw"), "3 new gene seeds should exist")
	ok(OrganGen.UMBILICALS.size()==7 and OrganGen.UMBILICALS.has("blight") and OrganGen.UMBILICALS.has("rite"), "6-way UMBILICALS should include blight and rite (+ none)")
	ok(s.tier_cap()==0, "tier_cap starts at 0 before boss win")
	s.data.boss_wins=1
	s.data.bell_wins=1
	s.data.genes["2"]=true
	ok(s.tier_cap()==5, "tier_cap is 5 after bell win")
	s.data.furnace_unlocked=true
	s.data.furnace_wins=1
	ok(s.tier_cap()==8, "tier_cap rises to 8 after furnace win")
	ok(s.set_dive_zone("furnace"), "set_dive_zone accepts furnace when unlocked")
	ok(s.heart_unlocked("heart_brass") and s.heart_unlocked("heart_frenzy") and s.heart_unlocked("heart_rot"), "hearts unlock with progression")
	ok(s.equip_heart("heart_frenzy"), "equip_heart switches to heart_frenzy")
	s.collect_work(0)
	s.equip_heart("heart_embryo")
	ok(s.wear_work(0) and s.data.heart=="heart_frenzy", "wear_work restores gallery heart")

	# 2. Heart mechanics in Circuit
	var f_emb=Fight.new(Circuit.FIRE,true,true,50,0,true,{},{},"heart_embryo")
	f_emb.add_ward(20.0,"test",400)
	ok(f_emb.ward>=21.9, "heart_embryo boosts ward by +10%% (got %.1f)"%f_emb.ward)

	var f_brs=Circuit.new(Circuit.FIRE,true,true,50,0,true,{},{},"heart_brass")
	f_brs.pressure=65
	var hp0=f_brs.hp
	for _k in 220:f_brs.tick()
	ok(f_brs.current_haste()>=1.19, "heart_brass grants 1.20x overclock at pressure 50-99 (got %.2f)"%f_brs.current_haste())
	ok(f_brs.hp<hp0 and f_brs.hp>=1, "heart_brass ticks non-lethal self-damage (hp0=%d hp=%d)"%[hp0,f_brs.hp])

	var f_frz=Circuit.new(Circuit.FIRE,true,true,50,0,true,{},{},"heart_frenzy")
	f_frz.hp=35
	f_frz.take_player_damage(10.0)
	ok(f_frz.effective_frenzy()>=7, "heart_frenzy adds frenzy from missing HP + 30%% emergency (got %d)"%f_frz.effective_frenzy())
	ok(f_frz.ward>=14.0, "heart_frenzy grants emergency 15%% ward at <=30%% HP (got %.1f)"%f_frz.ward)

	var f_rot=Circuit.new(Circuit.BROOD,true,true,0,0,true,{},{},"heart_rot")
	f_rot.apply_status(0,"blight",6,600)
	f_rot.hp=60
	for _k in 150:f_rot.tick()
	ok(f_rot.hp>60, "heart_rot heals from enemy blight stacks (hp=%d)"%f_rot.hp)

	# 3. Heretic Lab faction variant + Brand Hex (no recursion, damage capped)
	var heretic_load={0:{"part":Circuit.FIRE[0],"instinct":"","faction_variant":"heretic_lab"}}
	var f_hex=Circuit.new(Circuit.FIRE,true,true,40,0,true,heretic_load,{},"heart_embryo")
	f_hex.targets[0].hp=1000
	f_hex.targets[0].maximum=1000
	f_hex.slice_target(0, null)
	ok(f_hex.targets[0].get("brand_hex",0)>0 and int(f_hex.targets[0].get("brand_hex_end",0))>f_hex.clock, "heretic_lab applies brand_hex")
	ok(f_hex.frenzy>=2, "heretic_lab grants frenzy")
	var pre_hp=f_hex.targets[0].hp
	f_hex.frenzy=0
	f_hex.targets[0].brand_hex=5000.0
	f_hex.targets[0].brand_hex_end=f_hex.clock+1
	f_hex.tick()
	var hex_dmg=pre_hp-f_hex.targets[0].hp
	ok(hex_dmg>0 and hex_dmg<=110, "brand_hex detonates with damage cap <=110 (got %d)"%hex_dmg)
	ok(float(f_hex.targets[0].get("brand_hex",0.0))<=0.01, "brand_hex clears after detonation without recursion")

	# 4. Second batch of 3 Gene-Seeds
	var f_mag=Circuit.new(Circuit.FIRE,true,true,50,0,true,{},{"dermal":"seed_magma_hide"},"heart_embryo")
	f_mag.add_frenzy(2)
	ok(f_mag.frenzy==3, "seed_magma_hide boosts frenzy gain by +50%% (got %d)"%f_mag.frenzy)

	var f_gld=Circuit.new(Circuit.FIRE,true,true,50,0,true,{},{"gland":"seed_furnace_gland"},"heart_embryo")
	f_gld.hp=30
	f_gld.take_player_damage(10.0)
	ok(f_gld.hp>=38 and f_gld.overclock_end>f_gld.clock, "seed_furnace_gland emergency heals + overclocks at <=25%% HP (hp=%d)"%f_gld.hp)

	var f_maw=Circuit.new(Circuit.BROOD,true,true,0,0,true,{},{"gland":"seed_shoulder_maw"},"heart_embryo")
	f_maw.targets[0].hp=20
	f_maw.targets[0].shell=20
	var eggs0=f_maw.eggs
	var t1_hp0=f_maw.targets[1].hp
	f_maw.hit(0, 30, 0, null, 20)
	ok(f_maw.eggs>eggs0 and f_maw.targets[1].hp<t1_hp0, "seed_shoulder_maw adds egg and fires bone bolt on kill")

	# 5. Layer III Furnace: 2-wave room, Boiling Blood Pool, Boss Mutated Regrowth + Blight/Burn counters
	var run_f=Run.new(s)
	run_f.r.zone="furnace"
	run_f.r.depth=1
	run_f.r.room="F"
	var f_wave=Fight.new(Circuit.FIRE,true,true,50,0,true,{},{},"heart_brass")
	f_wave.enter(run_f.r)
	ok(f_wave.wave_total==2 and f_wave.wave_idx==1, "Furnace room F starts as 2-wave room")
	for ti in f_wave.targets.size():f_wave.hit(ti, 99999, 0)
	f_wave.tick()
	ok(f_wave.wave_idx==2 and not f_wave.over(), "Furnace room F advances to wave 2 cleanly")

	var f_pool=Fight.new(Circuit.FIRE,true,true,85,0,true,{},{},"heart_embryo")
	run_f.r.room="A"
	f_pool.enter(run_f.r)
	f_pool.boiler(null)
	ok(f_pool.pool_ignitions>=1, "boiler() ignites Boiling Blood Pool in Furnace")

	# Boss Mutated Regrowth + Cauterize + Blight counterplay
	run_f.r.room="H"
	var f_boss=Fight.new(Circuit.FIRE,true,true,50,0,true,{},{},"heart_embryo")
	f_boss.enter(run_f.r)
	f_boss.torn.append(4)
	f_boss.targets[0].shell=0
	f_boss.boss_regen_tick=600
	f_boss.boiler(null)
	ok(f_boss.boss_regen_tick<=300 and f_boss.boss_cauterize_end>f_boss.clock, "boiler() cauterizes boss stump (-50% regen & 4s pause)")

	var f_bud=Fight.new(Circuit.BROOD,true,true,0,0,true,{},{},"heart_rot")
	f_bud.enter(run_f.r)
	f_bud.torn.append(4)
	f_bud.apply_status(0,"blight",4,600)
	f_bud.boss_regen_tick=f_bud.boss_regen_max-1
	f_bud.tick()
	ok(f_bud.boss_bud_active and f_bud.boss_bud_shell<=26, "Blight halves grown mutated bud shell (got %d)"%f_bud.boss_bud_shell)
	var bhp0=f_bud.targets[0].hp
	var torn_n=f_bud.torn.size()
	f_bud.hit(0, 10, 0, null, 60)
	ok(not f_bud.boss_bud_active and bhp0-f_bud.targets[0].hp>=160, "Breaking mutated bud deals 160 burst damage (dmg=%d)"%(bhp0-f_bud.targets[0].hp))
	ok(f_bud.torn.size()==torn_n, "Breaking mutated bud does not duplicate permanent torn loot")

	# 6. Full Furnace normal route balance check (FIRE + BROOD with tier-3/+5 loadout)
	for build in [["FIRE",Circuit.FIRE,"heart_brass",{"dermal":"seed_magma_hide","gland":"seed_furnace_gland"}],["BROOD",Circuit.BROOD,"heart_rot",{"gland":"seed_shoulder_maw"}]]:
		var boost={}
		for sl in 6:
			boost[sl]={"part":build[1][sl],"tier":5,"branch":"","branch5":"","innate":"","instinct":"","faction_variant":"heretic_lab" if sl==0 else "wild","sub_action":""}
		var s2=Lab.new("user://test_c2_bal.json",false)
		s2.load_save()
		s2.data.furnace_unlocked=true
		s2.set_dive_zone("furnace")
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
				print("  Furnace balance fail on ", build[0], " room ", rm, " hp=", fm.hp, " clock=", fm.clock)
				break
			r2.r.hp=maxi(1,int(round(fm.hp*100.0/fm.max_hp)))
		ok(route_ok, "Furnace normal route clearable with %s (+5 + heart + seeds)"%build[0])

	if FileAccess.file_exists(path):DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	print("C2_TESTS: passed=", passed, " failed=", fails)
	quit(1 if fails>0 else 0)
