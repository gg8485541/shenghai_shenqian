extends SceneTree
# 17 号方案 · 批次 2（炼血熔炉 15 件 + 原生透明 PNG 图集 + 提纯升阶/洗练/转系/可选裂隙）

const Registry := preload("res://organ_registry.gd")
const Lab := preload("res://lab_data.gd")
const Circuit := preload("res://circuit.gd")
const Run := preload("res://reef_run.gd")
const Diver := preload("res://diver.gd")

const SAVE_PATH := "user://batch2_test_save.json"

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

	# 1. 45 件开放 + 3 张 Batch 2 原生透明 PNG 图集校验
	expect(Registry.enabled_ids().size() >= 45, "batch 2+ enables at least 45 organs")
	var diver := Diver.new()
	expect(diver.sheets.size() == 3 and diver.extra_sheets.size() >= 8, "diver has 3 base + >=8 extra sheets")
	for pid in [10, 38, 18, 20, 43, 44, 29, 50, 53, 54, 61, 63, 36, 66, 71]:
		expect(Registry.is_enabled(pid), "organ %d enabled" % pid)
		expect(diver.has_piece(pid), "diver has native-alpha sprite for organ %d" % pid)

	# 2. 10 啮骨链锯臂 + 61 余烬烟囱 + 00 贯穿引爆
	var c10 := Circuit.new([10, -1, -1, -1, 61, -1], false, false)
	c10.targets[0].shield = 10.0
	c10.targets[0].shield_end = 9999
	c10.perform(0, c10.root_event(0))
	for _t in 60:
		c10.clock += 1
		c10.impacts()
	expect(c10.targets[0].blood == 4 and c10.ember_fuses.size() == 1, "10 chainsaw deals 4 bleed & 61 chimney plants 1 fuse")
	var hp_pre_det: int = c10.targets[0].hp
	c10._detonate_ember_fuses(c10.root_event(2))
	expect(c10.ember_fuses.is_empty() and hp_pre_det - c10.targets[0].hp >= 14 and c10.targets[0].burn >= 2, "61 chimney detonates fuse for 14 dmg + 2 burn")

	# 3. 38 自缝针线臂：满血保留 / 缺血<40%回12%并清1流血 / 纯治疗主臂仍能靠其他槽打完
	var c38 := Circuit.new([38, 44, -1, -1, -1, -1], false, false)
	expect(c38._should_wait_slot(0), "38 suture holds when full HP and no bleed")
	c38.hp = 35
	c38.player_statuses["bleed"] = 2
	expect(not c38._should_wait_slot(0), "38 suture fires immediately when injured")
	c38.perform(0, c38.root_event(0))
	expect(c38.hp == 47 and int(c38.player_statuses["bleed"]) == 1, "38 suture heals 12%% below 40%% HP and removes 1 bleed")

	# 4. 18 巨口吞噬胃囊：非首领<=30%立吞产2养料并吐28伤骨炮 / 首领禁吞改咬
	var c18 := Circuit.new([-1, 18, -1, -1, -1, -1], false, false)
	c18.targets[1].hp = 15 # <=30% of 55
	c18.perform(1, c18.root_event(1))
	expect(c18.targets[1].hp == 0 and c18.eggs == 2 and c18.flights.size() == 1, "18 maw devours <=30%% non-boss for +2 nutrient & 28-dmg bone cannon")

	# 5. 20 炼金输血针：低压推压+18/+2狂怒，高压>=90改抽血
	var c20 := Circuit.new([-1, 20, -1, -1, -1, -1], false, false)
	c20.pressure = 20
	c20.perform(1, c20.root_event(1))
	expect(c20.pressure == 38 and c20.frenzy == 2, "20 needle pushes +18 pressure & +2 frenzy below 90")
	c20.pressure = 92
	c20.hp = 70
	c20.targets[0].blood = 2
	c20.perform(1, c20.root_event(1))
	expect(c20.hp == 76, "20 needle switches to 6%% siphon on bleeding target at >=90 pressure")

	# 6. 44 双管血铳：双敌左右管交替 / 独敌双管同发
	var c44 := Circuit.new([-1, 44, -1, -1, -1, -1], false, false)
	c44.perform(1, c44.root_event(1))
	expect(c44.blood_gun_right and c44.targets[0].blood == 2, "44 blood gun left barrel hits front +2 bleed")
	c44.perform(1, c44.root_event(1))
	expect(not c44.blood_gun_right, "44 blood gun alternates to right barrel")

	# 7. 29 深渊痛觉圣心 + 54 缝眼痛觉罩：自损被记录并在睁眼反噬 + 暴走自损反震
	var c29 := Circuit.new([-1, -1, 29, 54, -1, -1], false, false)
	c29.until = 500
	c29.perform(3, c29.root_event(3)) # close eyes 2s
	var t0_before29: int = c29.targets[0].hp
	c29.perform(2, c29.root_event(2)) # self dmg 8% of 100 = 8 -> rage shock 32 + 12 = 44
	expect(c29.hp == 92 and c29.pain_hood_max_loss == 8, "29 pain heart self-damages 8 & 54 hood records 8")
	expect(t0_before29 - c29.targets[0].hp >= 44, "29 pain heart triggers 4x rage shock")
	var t0_open: int = c29.targets[0].hp
	c29.clock += 201
	c29._step_reactions_and_emergencies()
	expect(t0_open - c29.targets[0].hp >= 34, "54 pain hood opens eye for 18+2*8=34 dmg")

	# 8. 50 蜕生茧腔：完整蜕出+1蜕壳 / 提前碎茧喷24伤
	var c50 := Circuit.new([-1, -1, 50, -1, -1, -1], false, false)
	c50.perform(2, c50.root_event(2))
	c50.clock += 201
	c50._step_reactions_and_emergencies()
	expect(c50.molt_stacks == 1, "50 cocoon grants +1 molt when unbroken")
	var c50b := Circuit.new([-1, -1, 50, -1, -1, -1], false, false)
	c50b.perform(2, c50b.root_event(2))
	var hp50_b: int = c50b.targets[0].hp
	c50b.take_player_damage(40.0, false, 1.0, false)
	expect(c50b.cocoon_broken and hp50_b - c50b.targets[0].hp == 24, "50 broken cocoon sprays 24 dmg to front row")

	# 9. 53 炉渣吞口：遵守 keep_burn_for_boiler 留1火
	var c53 := Circuit.new([-1, -1, -1, 53, -1, -1], false, false)
	c53.targets[0].burn = 2
	c53.auto_policy["keep_burn_for_boiler"] = true
	c53.perform(3, c53.root_event(3))
	expect(c53.targets[0].burn == 1 and c53.flights.size() == 1, "53 slag maw keeps 1 burn for boiler when policy enabled")

	# 10. 63 脉冲折翼 + 36 蛛皇步足 + 66 烙铁跗足 + 71 反冲桩足
	var c63 := Circuit.new([-1, -1, -1, -1, 63, 71], false, false)
	c63.targets[1].hp = 0
	var hp63_b: int = c63.targets[0].hp
	c63.perform(4, c63.root_event(4))
	expect(hp63_b - c63.targets[0].hp == 42, "63 pulse wings solo 3-part strike deals 42 dmg")
	# 71 反冲桩足累计 3 次自然攻击震前排
	c63.perform(4, c63.root_event(4))
	c63.perform(4, c63.root_event(4))
	expect(c63.stats[5][Circuit.NORMAL] == 1, "71 recoil pile triggers on 3rd natural attack")

	var c36 := Circuit.new([0, -1, -1, -1, -1, 36], true, false)
	c36.spider_corpses = 1
	c36.hp = 80
	c36.cd[0] = 200
	c36.perform(5, c36.root_event(5))
	c36.resolve()
	expect(c36.hp == 84 and c36.cd[0] == 120, "36 spider steps consumes corpse for +4%% HP & -0.8s main arm CD")

	var c66 := Circuit.new([-1, -1, -1, -1, -1, 66], false, false)
	c66.perform(5, c66.root_event(5))
	var hp66_b: int = c66.targets[0].hp
	c66._on_enemy_displaced(0)
	expect(hp66_b - c66.targets[0].hp == 14, "66 branding tarsus hot zone blasts displaced enemy for 14 dmg")

	# 11. 熔炉 4 蓝图 + 2 研究 + 基因提纯升阶 + 洗练/转系 + 章节裂隙保底
	var lab := Lab.new(SAVE_PATH, true)
	lab.data.boss_wins = 1
	lab.data.bell_unlocked = true
	lab.data.bell_wins = 1
	lab.data.furnace_unlocked = true
	lab.data.furnace_wins = 1
	lab.data.nutrition = 50
	for reg_id in [3, 5, 8, 10, 20, 36, 38, 53, 59, 61]:
		lab.register_organ_gene(reg_id)
	lab.add_catalyst("blood_crystal", 15)
	lab.add_catalyst("ember_slag", 15)
	lab.add_catalyst("rot_gland", 10)
	for bpid in [43, 44, 50, 71]:
		expect(lab.craft_blueprint(bpid) > 0, "crafted furnace blueprint %d" % bpid)
	var r_cl := lab.check_research_rewards()
	expect(54 in r_cl and 63 in r_cl, "furnace research rewards 54 & 63 claimed")
	# 基因提纯：3 白 -> 1 蓝
	var u1 := lab.add_organ(10, "white", "", "drop")
	var u2 := lab.add_organ(10, "white", "twin", "drop")
	var u3 := lab.add_organ(10, "white", "", "drop")
	lab.organ(u1)["locked"] = false
	var pu := lab.purify_organs([u1, u2, u3], "ember_slag")
	expect(pu > 0 and lab.organ(pu).rarity == "blue" and lab.organ(pu).innate_trait == "twin", "purify upgrades 3 white -> 1 blue inheriting trait")
	# 洗练二选一
	var rr := lab.start_trait_reroll(pu, "ember_slag", 5)
	expect(not rr.is_empty() and lab.resolve_trait_reroll(false) and lab.organ(pu).innate_trait == "twin", "reroll reject preserves old trait")
	# 转系 + 纯治疗件边界保护
	expect(lab.convert_faction(pu, "blood_crystal") and lab.organ(pu).faction_variant == "heretic_lab", "convert_faction changes organ variant")
	var u_heal := lab.add_organ(38, "white", "", "drop")
	expect(not lab.convert_faction(u_heal, "ember_slag"), "pure heal organ 38 blocked from incompatible burn brass_order conversion")
	# 可选章节裂隙保底 + 奖励
	lab.data.dive_pressure = 2
	var run := Run.new(lab)
	expect(not run.roll_chapter_rift(99), "rift miss 1")
	expect(not run.roll_chapter_rift(99), "rift miss 2")
	expect(run.roll_chapter_rift(99), "rift guaranteed on 3rd eligible run")
	var rres := run.settle_rift_win()
	expect(rres.get("catalyst", "") == "aberrant_fluid" and lab.catalyst_count("aberrant_fluid") == 1, "rift win grants 1 aberrant_fluid & cross-chapter variant")

	_cleanup()
	print("BATCH2_TESTS: passed=%d failed=%d" % [checks - fails, fails])
	quit(0 if fails == 0 else 1)
