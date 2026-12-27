extends SceneTree
# 17 号方案 · 批次 3（灵视菌塔 14 件 + 霜冻与三组反应 + 悬浮圣骸原生透明底盘 + 混沌缝合）

const Registry := preload("res://organ_registry.gd")
const Lab := preload("res://lab_data.gd")
const Circuit := preload("res://circuit.gd")
const Diver := preload("res://diver.gd")

const SAVE_PATH := "user://batch3_test_save.json"

var checks := 0
var fails := 0

func expect(cond: bool, msg: String):
	checks += 1
	if not cond:
		printerr("FAIL: " + msg)
		fails += 1

func _cleanup():
	for suf in ["", ".v1.bak", ".tmp"]:
		if FileAccess.file_exists(SAVE_PATH + suf):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH + suf))

func _init():
	_cleanup()

	# 1. 59 件开放 + Batch 3 原生透明 PNG 图集 + hover_chassis
	expect(Registry.enabled_ids().size() >= 59, "batch 3+ enables at least 59 organs")
	var diver := Diver.new()
	expect(diver.sheets.size() == 3 and diver.extra_sheets.size() >= 11, "diver has 3 base + >=11 extra sheets")
	for pid in [13, 15, 19, 41, 30, 48, 34, 55, 58, 25, 26, 62, 67, 68, "hover_chassis"]:
		if pid is int:
			expect(Registry.is_enabled(pid), "organ %d enabled" % pid)
		expect(diver.has_piece(pid), "diver has native-alpha sprite for %s" % str(pid))

	# 2. 霜冻冻结(非首领) vs 首领抗冻冰裂 + 26 霜晶背鳍碎冰 36 伤 16 韧
	var c_fr := Circuit.new([13, -1, 30, -1, 26, -1], false, false)
	c_fr.targets[1].hp = 200
	c_fr.targets[1].shell = 100
	c_fr.apply_status(1, "frost", 6) # non-boss -> true freeze 1.2s
	expect(c_fr.is_frozen(1), "6 frost freezes non-boss target")
	c_fr.targets[0].shell = 100
	c_fr.apply_status(0, "frost", 6) # boss (max >= 500) -> ice_crack + 12 force
	expect(not c_fr.is_frozen(0) and c_fr.is_ice_cracked(0) and c_fr.targets[0].shell == 88, "boss 6 frost leaves ice_crack + 12 force")
	# 30 液氮炉检测到冻结触发 1.25x 超频
	c_fr.perform(2, c_fr.root_event(2))
	expect(c_fr.clock < c_fr.overclock_end and c_fr.overclock_rate >= 1.25, "30 cryo reactor grants 1.25x overclock when frozen enemy exists")
	# 26 霜晶背鳍命中冻结/冰裂改打 36 伤 + 16 韧
	var hp1_b: int = c_fr.targets[1].hp
	c_fr.perform(4, c_fr.root_event(4))
	for _t in 35:
		c_fr.clock += 1
		c_fr.impacts()
	expect(hp1_b - c_fr.targets[1].hp >= 36, "26 frost fin shatters frozen target for 36 dmg")

	# 3. 骤冷热爆（不二次触发毒火爆燃）
	var c_th := Circuit.new([-1, -1, 4, -1, -1, -1], false, false)
	c_th.targets[0].burn = 2
	c_th.targets[0]["frost"] = 3
	c_th.targets[0].blight = 3
	c_th.targets[0].shell = 100
	c_th.perform(2, c_th.root_event(2))
	expect(int(c_th.targets[0].get("frost", 0)) == 0 and int(c_th.targets[0].blight) == 3 and c_th.targets[0].shell <= 65,
		"thermal shock clears frost, shaves 35%% shell, and does not double-trigger blight_burn")

	# 4. 超导脆断（15 电弧骨矛 / 19 神经鞭）
	var c_sc := Circuit.new([15, 19, -1, -1, -1, -1], false, false)
	c_sc.targets[0]["frost"] = 2
	c_sc.targets[0].shield = 20.0
	c_sc.targets[0].shield_end = 9999
	c_sc.next_hit = 200
	c_sc.perform(0, c_sc.root_event(0))
	expect(int(c_sc.targets[0].get("frost", 0)) == 0 and c_sc.next_hit >= 260, "superconduct consumes 2 frost and delays enemy cast +0.6s")

	# 5. 脓血溃烂（24 骨膜腐翼耗血打孢蚀目标）
	var c_rot := Circuit.new([-1, -1, -1, -1, 24, -1], false, false)
	c_rot.targets[0].blood = 4
	c_rot.targets[0].blight = 2
	c_rot.perform(4, c_rot.root_event(4))
	expect(c_rot.flights.size() == 2, "fester_rot spawns 2 maggots when 24 consumes blood on blighted enemy")

	# 6. 41 滤毒鳃扇 + 48 共生菌肺 + 25 脓泡背腺 + 55 菌丝寄瞳
	var c_fg := Circuit.new([-1, 41, 48, 55, 25, -1], false, false)
	c_fg.player_statuses["blight"] = 2
	c_fg.perform(1, c_fg.root_event(1))
	expect(int(c_fg.player_statuses["blight"]) == 1 and int(c_fg.targets[0].blight) >= 2 and int(c_fg.targets[1].blight) >= 1,
		"41 gill fan cleanses 1 blight & spreads blight + 55 mycelial eye copies across rows")
	c_fg.perform(2, c_fg.root_event(2)) # 48 absorbs blight & builds ward
	expect(c_fg.ward >= 13.0, "48 symbiont lung absorbs blight into ward")
	c_fg.hp = 80
	c_fg.perform(4, c_fg.root_event(4)) # 25 pustule gland heals 2%/blight
	expect(c_fg.hp > 80, "25 pustule gland heals based on total blight")

	# 7. 34 尖啸面具 + 58 借声喉冠 + 62 神经浮伞 + 67 吸盘缠足 + 68 霜轨鳍足
	var c_sp := Circuit.new([-1, -1, -1, 58, 62, 68], false, false)
	c_sp.last_borrow_shape = "single"
	var hp58_b: int = c_sp.targets[0].hp
	c_sp.perform(3, c_sp.root_event(3))
	expect(hp58_b - c_sp.targets[0].hp == 30 and c_sp.last_borrow_shape == "", "58 echo larynx replays single borrow for 30 dmg and clears")
	c_sp.cd[3] = 200
	c_sp.cd[5] = 50
	c_sp.cd[0] = 50
	c_sp.perform(4, c_sp.root_event(4)) # 62 jelly pulses 3x; at full HP reduces longest CD (slot 3) by 0.45s each
	for _t in 210:
		c_sp.clock += 1
		c_sp._step_reactions_and_emergencies()
	expect(c_sp.cd[3] == 65, "62 neural jelly 3 pulses at full HP reduce longest CD by 1.35s (cd3=%d)" % c_sp.cd[3])
	c_sp.perform(5, c_sp.root_event(5)) # 68 frost rail
	c_sp._on_enemy_displaced(0)
	expect(int(c_sp.targets[0].get("frost", 0)) >= 3, "68 frost rail adds +2 frost on displacement")

	var c67 := Circuit.new([-1, -1, -1, 34, -1, 67], false, false)
	c67.pressure = 100
	c67.cd[3] = 500
	c67.perform(3, c67.root_event(3))
	expect(c67.cd[3] == 350, "34 shriek mask reduces own CD up to 30%% by pressure")
	c67.perform(5, c67.root_event(5))
	c67._step_reactions_and_emergencies()
	expect(c67.ward > 0.0, "67 sucker leg converts full-HP overheal to ward")

	# 8. 菌塔蓝图(26, 58)、研究奖励(48, 62)、悬浮体架解锁与混沌缝合
	var lab := Lab.new(SAVE_PATH, true)
	lab.data.spire_unlocked = true
	lab.data.spire_wins = 1
	expect(not lab.skeleton_unlocked("hover"), "unlocking chapter alone does not grant hover")
	for rid in [3, 13, 19, 25, 34, 41, 68]:
		lab.register_organ_gene(rid)
	lab.add_catalyst("frost_core", 6)
	lab.add_catalyst("rot_gland", 4)
	lab.add_catalyst("aberrant_fluid", 2)
	expect(lab.craft_blueprint(26) > 0 and lab.craft_blueprint(58) > 0, "crafted spire blueprints 26 & 58")
	var rcl := lab.check_research_rewards()
	expect(48 in rcl and 62 in rcl, "spire research rewards 48 & 62 claimed")
	# 混沌缝合：同族拒绝 / 异族成功（3 件 25% 双机制测试）
	var m1 := lab.add_organ(10, "white", "", "drop") # mech
	var m2 := lab.add_organ(11, "white", "", "drop") # mech (same race!)
	var i1 := lab.add_organ(1, "white", "", "drop")  # insect
	var a1 := lab.add_organ(13, "white", "", "drop") # abyss
	# 保留原样本，投入冗余件。
	for pid in [10, 11, 1, 13]:
		lab.add_organ(pid)
	lab.organ(m1)["locked"] = false
	expect(lab.chaos_stitch([m1, m2]) < 0, "chaos_stitch rejects same-race organs")
	var cu := lab.chaos_stitch([m1, i1, a1], 10) # 10 % 100 < 25 -> 2 mechanisms!
	expect(cu > 0 and lab.organ(cu).rarity == "purple" and (lab.organ(cu).chaos_mechanisms as Array).size() == 2,
		"chaos_stitch 3 distinct races produces purple organ with 2 mechanisms on <25 roll")

	_cleanup()
	print("BATCH3_TESTS: passed=%d failed=%d" % [checks - fails, fails])
	quit(0 if fails == 0 else 1)
