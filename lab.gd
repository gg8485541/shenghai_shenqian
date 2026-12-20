extends "res://arena.gd"
# 阶段 B · 血肉锻炉 / 手术台：仓库、试装、蜕变、追猎与克隆、活性槽与本能、杂交靶场样品。
const LabStore=preload("res://lab_data.gd")
const TABS=[["bag","仓库 · 试装"],["grow","蜕变"],["hunt","追猎 · 克隆"],["active","活性槽 · 本能"],["hybrid","杂交样品"]]
var lab=LabStore.new(LabStore.SAVE,lab_persist())
var tab="bag"
var pick=-1
var notice=""
const Diver=preload("res://diver.gd")
const Circuit=preload("res://circuit.gd")
const OrganGen=preload("res://organ_gen.gd")
const OrganDraw=preload("res://organ_draw.gd")
var diver=Diver.new()
var fitting_only=false
var trial=[]
var shown_parts=[]
var before_trial="bag"
var overwrite=-1
var culture_recipe="drill_stomach"
var culture_preview_idx=0
var culture_ph_id=""
var culture_ph_strength="subtle"
var culture_umbilical=""
var wall_samples=[]
var wall_mono=false
var try_lineage="flesh"
var try_body="diver"
var try_head="helmet"
var try_grafted=false
const FIT_OPTIONS=[[0,1,-1],[2,3,-1],[4,5,-1],[6,-1],[7,-1],[8,9,-1]]

func _ready():
	setup_stage(false)
	serif.font_names=PackedStringArray(["KaiTi","STKaiti","SimSun"])
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	plate=load_plate("rig/workbench")
	atlas=load_plate("lab/specimens")
	fitting_only=get_tree().get_meta("fitting_only",false)
	get_tree().remove_meta("fitting_only")
	if fitting_only:
		lab=LabStore.new(LabStore.SAVE,false)
		tab="try"
		trial=lab.preset_parts()
		return
	lab.load_save()
	lab.settle_pending()
	if not lab.data.reef.is_empty():
		get_tree().call_deferred("change_scene_to_file","res://reef.tscn")
		return
	if get_tree().get_meta("reef_back",false):
		get_tree().remove_meta("reef_back")
		tab="hybrid"
	if lab.data.report.size()>0:notice="\n".join(lab.data.report)
	if not lab.data.organs.is_empty():
		pick=int(lab.data.organs.back().uid)
		page=page_count()-1
	sound.muted=not lab_persist()
	queue_redraw()

func _process(delta):
	mouse=get_global_mouse_position()
	time+=delta
	queue_redraw()

func selected() -> Dictionary:
	return lab.organ(pick)

func run_action(code):
	sound.play("click",-12)
	if fitting_only and not code.begins_with("fit_"):
		if code in ["done","home"]:command("home")
		return
	if not code.begins_with("savework"):overwrite=-1
	if code.begins_with("savework"):
		var j=int(code.substr(8))
		if lab.work_label(j)!="" and overwrite!=j:
			overwrite=j
			notice="再次点击确认覆盖该席"
		else:
			lab.collect_work(j)
			overwrite=-1
			notice="已收藏当前身体"
	elif code.begins_with("wear"):
		if lab.wear_work(int(code.substr(4))):notice="已载入收藏配装"
	elif code.begins_with("trial"):
		get_tree().set_meta("reef_demo",int(code.substr(5)))
		get_tree().change_scene_to_file("res://reef.tscn")
	elif code=="try":
		before_trial=tab
		trial=lab.preset_parts()
		tab="try"
	elif code=="done":
		tab=before_trial
		trial.clear()
	elif code=="fit_fire":trial=Circuit.FIRE.duplicate()
	elif code=="fit_blood":trial=Circuit.BROOD.duplicate()
	elif code=="fit_reset":trial=lab.preset_parts()
	elif code.begins_with("fitlin_"):
		try_lineage=code.substr(7)
	elif code.begins_with("fitbody_"):
		try_body=code.substr(8)
	elif code.begins_with("fithead_"):
		try_head=code.substr(8)
	elif code=="fitgraft":
		try_grafted=not try_grafted
	elif code.begins_with("fit_") and tab=="try":
		var slot=int(code.get_slice("_",1))
		trial[slot]=int(code.get_slice("_",2))
	elif code=="prev" or code=="next":
		page=clampi(page+(1 if code=="next" else -1),0,page_count()-1)
		pick=int(lab.data.organs[page*PER_PAGE].uid)
	elif code.begins_with("tab_"):
		trial.clear()
		tab=code.substr(4)
		if tab=="wall" and wall_samples.is_empty():
			rebuild_wall()
	elif code.begins_with("crec_"):
		culture_recipe=code.substr(5)
		culture_preview_idx=0
	elif code.begins_with("cpre_"):
		culture_preview_idx=int(code.substr(5))%3
	elif code.begins_with("cph_"):
		var tag=code.substr(4)
		if tag=="none":
			culture_ph_id=""
		else:
			var sp=tag.split(":")
			culture_ph_id=sp[0]
			culture_ph_strength=sp[1] if sp.size()>1 else "subtle"
	elif code.begins_with("cumb_"):
		var tag=code.substr(5)
		culture_umbilical="" if tag=="none" else tag
	elif code=="cstart":
		var ph=null if culture_ph_id=="" else {"id":culture_ph_id,"strength":culture_ph_strength}
		lab.start_culture(culture_recipe,ph,culture_umbilical)
	elif code.begins_with("cab_"):
		var parts=code.substr(4).split(":")
		if parts.size()==2:
			var uid=lab.resolve_aberrant_culture(parts[0],parts[1]=="1")
			if uid>=0:
				pick=uid
				page=page_count()-1
	elif code=="wall_reroll":
		rebuild_wall()
	elif code=="wall_mono":
		wall_mono=not wall_mono
	elif code.begins_with("pick"):
		pick=int(code.substr(4))
	elif code.begins_with("preset"):
		if tab=="try":
			tab=before_trial
			trial.clear()
		lab.select_preset(int(code.substr(6)))
		notice="已切换至"+lab.data.presets[int(lab.data.active_preset)].name
	elif code=="equip":
		if pick>=0:lab.equip(pick)
	elif code.begins_with("unequip"):
		lab.unequip(int(code.substr(7)))
		notice="已卸下"+LabStore.SLOTS[int(code.substr(7))]+"器官"
	elif code.begins_with("gift_"):
		lab.claim_gift(code.substr(5))
	elif code.begins_with("up"):
		lab.upgrade(int(code.substr(2)))
	elif code.begins_with("branch_"):
		if lab.choose_branch(pick,code.substr(7)):notice="已更新 +3 分支"
	elif code.begins_with("hunt"):
		lab.mark_hunt(int(code.substr(4)))
	elif code.begins_with("clone"):
		if lab.clone(int(code.substr(5))):
			page=page_count()-1
			pick=int(lab.data.organs.back().uid)
	elif code=="put":
		lab.put_growth(pick)
	elif code.begins_with("solid"):
		lab.withdraw_growth(code.substr(5))
	elif code=="take":
		lab.withdraw_growth("")
	elif code.begins_with("inst_"):
		if lab.set_instinct(pick,"" if code=="inst_none" else code.substr(5)):notice="已更新启用本能"
	elif code=="dive":
		get_tree().change_scene_to_file("res://arena.tscn")
	elif code=="circuit" and lab.data.boss_wins>0:
		get_tree().change_scene_to_file("res://reef.tscn")
	elif code=="circuit":
		notice="请先通过司闸官破拆试炼"
	elif code=="home":
		command("home")
	elif code=="boss":
		get_tree().change_scene_to_file("res://arena.tscn")
	if lab.message!="":
		notice=lab.message
		lab.message=""
	queue_redraw()

func _input(event):
	if event is InputEventKey and event.pressed and not event.echo:
		if tab=="try" and event.keycode==KEY_ESCAPE:
			run_action("done")
			return
		var keys={KEY_1:"tab_bag",KEY_2:"tab_grow",KEY_3:"tab_hunt",KEY_4:"tab_active",KEY_5:"tab_hybrid",KEY_Q:"exit",KEY_ESCAPE:"boss"}
		if event.keycode==KEY_Q:get_tree().quit()
		elif event.keycode in keys:run_action(keys[event.keycode])
	if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
		var p=get_global_mouse_position()
		for key in buttons:
			if buttons[key].has_point(p):
				run_action(key)
				return

func organ_line(o) -> String:
	var s=lab.organ_display_name(o)+"  "+str(LabStore.RARITY_NAME.get(o.rarity,o.rarity))
	if str(o.innate_trait)!="":s+="  先天「%s」"%LabStore.TRAITS[o.innate_trait][0]
	return s

func rebuild_wall():
	wall_samples.clear()
	var hist=[]
	var base_seed=int(Time.get_ticks_msec())%90000+1000
	for i in 12:
		var app=OrganGen.generate("drill_stomach",base_seed+i*3571,"stable",null,hist)
		wall_samples.append(app)
		hist.append({"recipe_id":"drill_stomach","jaw":app.jaw,"teeth":app.teeth,"membrane":app.membrane,"phenotype":app.phenotype})

func where_used(uid) -> String:
	var out=[]
	for n in 2:
		for s in 6:
			if n==lab.data.active_preset and lab.slot_uid(n,s)==uid:out.append("已装")
	if lab.growth_active() and int(lab.data.growth.uid)==uid:out.append("活性槽")
	return "、".join(out)


const INK=Color("43250f")
const NOTE=Color("71492b")
const SEAL=Color("9d351e")
const TEAL=Color("164137")
const GOLD=Color("f3cb80")
const PER_PAGE=5
var page=0
var plate
var atlas

func load_plate(file):
	var img=Image.new()
	if img.load_png_from_buffer(FileAccess.get_file_as_bytes("res://art/"+file+".png"))!=OK:return null
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)

func page_count():
	return maxi(1,ceili(float(lab.data.organs.size())/PER_PAGE))

func specimen(id,center,size):
	if not atlas:return
	var regions=[Rect2(0,0,518,468),Rect2(532,0,476,470),Rect2(1030,0,506,470),Rect2(0,476,510,548),Rect2(520,476,490,525),Rect2(1026,477,509,526)]
	var r=regions[id]
	var dim=r.size*size/maxf(r.size.x,r.size.y)
	draw_texture_rect_region(atlas,Rect2(center-dim*.5,dim),r)

func write(s,x,y,sz=20,c=INK,align=0,classic=false,limit=700):
	var face=serif if classic else font
	var width=face.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,sz).x
	if width>limit:
		sz=maxi(14,floori(sz*limit/width))
		width=face.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,sz).x
	draw_string(face,Vector2(round(x-align*width*.5),y),s,HORIZONTAL_ALIGNMENT_LEFT,-1,sz,c)

func action(key,x,y,w,h,title,active=false,sz=21):
	var box=Rect2(x,y,w,h)
	buttons[key]=box
	var hover=box.has_point(mouse)
	var bg=TEAL if active else Color("f1cf98")
	if hover:bg=Color("286354") if active else Color("ffebbc")
	cut(x,y+3,w,h,Color("46200790"),Color("43210c"),7)
	cut(x,y,w,h,bg,INK,7)
	cut(x+3,y+3,w-6,h-6,Color.TRANSPARENT,GOLD if active else Color("b08249"),5)
	write(title,x+w/2,y+h/2+sz*.34,sz,H if active else INK,1,false,w-14)

func rule(y):
	ln(Vector2(823,y),Vector2(1524,y),Color("ab743f"),1.6)

func heading(title,sub):
	write(title,1174,165,37,INK,1,true)
	rule(182)
	write(sub,1174,215,19,NOTE,1,false,688)

func display_parts():
	if tab=="try":return trial.duplicate()
	if Rect2(389,794,327,62).has_point(mouse):return lab.circuit_parts()
	var equipped=lab.preset_parts()
	if tab=="bag" and Rect2(1133,661,379,57).has_point(mouse) and not selected().is_empty():
		var part=int(selected().part)
		equipped[LabStore.SLOT_OF[part]]=part
	return equipped

func draw_body_panel():
	var preset=int(lab.data.active_preset)
	cut(21,20,718,78,Color("122b25ef"),G,12)
	write("血 肉 锻 炉",49,71,35,H,0,true)
	if tab=="try":
		action("fit_reset",352,35,210,45,"恢复原配装")
	else:
		action("tab_gallery",302,35,262,45,"六席收藏馆",tab=="gallery")

	action("home",581,35,137,45,"主界面")
	var anchors=[Vector2(105,375),Vector2(650,375),Vector2(650,190),Vector2(105,190),Vector2(650,554),Vector2(105,554)]
	shown_parts=display_parts()
	var effects=lab.combat_effects()
	var hovering=tab=="bag" and Rect2(1133,661,379,57).has_point(mouse) and not selected().is_empty()
	if hovering:
		var part=int(selected().part)
		var slot=LabStore.SLOT_OF[part]
		effects[slot]=lab.organ_effects(selected(),slot)
	for s in effects.keys():
		if effects[s].part!=shown_parts[s]:effects.erase(s)
	var pose={"mirror":true}
	if tab=="try":
		pose["lineage"]=try_lineage
		pose["body"]=try_body
		pose["head"]=try_head
		pose["grafted"]=try_grafted
	diver.draw(self,shown_parts,Vector2(365,648),.98,time,mouse,pose,effects)
	var circuit_preview=tab!="try" and Rect2(389,794,327,62).has_point(mouse)
	for s in 6:
		var p=anchors[s]
		var end=diver.joints[s]
		var mid=Vector2(p.x+(end.x-p.x)*.55,p.y)
		var part=shown_parts[s]
		var uid=lab.slot_uid(preset,s)
		var area=Rect2(p-Vector2(89,48),Vector2(178,136))
		var hover=area.has_point(mouse)
		var borrowed=part!=lab.equipped_part(preset,s)
		if hover or (borrowed and tab!="try"):
			for col in [INK,GOLD]:
				ln(p,mid,col,5 if col==INK else 2)
				ln(mid,end,col,5 if col==INK else 2)
			rivet(end,7)
			ring(end,16+3*sin(time*5),GOLD,2)
		if uid>=0 and tab!="try":buttons["unequip"+str(s)]=area
		disk(p,45,INK)
		disk(p,41,TEAL if uid>=0 or borrowed else Color("38281d"))
		ring(p,42,H if hover else G,4)
		ring(p,37,G,1.4)
		var slot_app=effects[s].get("appearance",{}) if effects.has(s) else {}
		if slot_app is Dictionary and not slot_app.is_empty():
			OrganDraw.draw_organ(self,slot_app,p,.30 if part==0 else .44,0.0,time,.28)
		elif part in [0,2]:specimen(0 if part==0 else 1,p,73)
		elif part==6:specimen(3,p,65)
		elif part==-1 and s==5:specimen(5,p,65)
		elif part in [1,4,5,7,8,9]:diver.icon(self,part,p,64)
		elif part==-1 and s==0:diver.icon(self,"claw",p,65)
		else:write("触" if part==3 else "◇",p.x,p.y+12,33,GOLD,1,true)
		cut(p.x-86,p.y+38,172,55,TEAL if hover else Color("271c13f5"),G,6)
		var badge="补位" if circuit_preview and borrowed else "预览" if borrowed else "+%d"%lab.data.sockets[s]
		write(LabStore.SLOTS[s]+"  "+badge,p.x,p.y+60,18,GOLD,1)
		var custom_nm=str(effects[s].get("custom_name","")) if effects.has(s) else ""
		var name_text=custom_nm if custom_nm!="" else (LabStore.NAMES[part] if part>=0 else ("初始短钳" if s==0 else "空槽"))
		if hover and uid>=0 and tab!="try":name_text="点击卸下"
		write(name_text,p.x,p.y+83,18,P,1)
	cut(21,683,718,198,Color("102e28f5"),G,11)
	write("营养液  %d"%lab.data.nutrition,46,724,23,H)
	write("胜场  %d"%lab.data.boss_wins,250,724,21,P)
	var hunt=int(lab.data.hunt)
	write("追猎   "+(LabStore.NAMES[hunt] if hunt>=0 else "未标记"),440,724,19,P)
	var hint="当前配装自动保存 · 点六席收藏保留方案"
	if lab.gift_ready():hint="首胜赠礼   ·   前往蜕变领取%s免费 +3"%LabStore.SLOTS[int(lab.data.gift_slot)]
	if hovering:hint="预览所选器官，点击试装按钮后保存"
	if circuit_preview:hint="出战预览   ·   空位临时补齐，借用件不入库"
	if tab=="try":hint="自由试穿   ·   只看外观，不更改仓库和预设"
	write(hint,46,764,20,GOLD)
	if tab=="try":
		action("done",43,794,663,62,"结束试穿 · 返回主界面" if fitting_only else "结束试穿 · 恢复配装",true,23)
		return
	action("try",560,737,155,39,"自由试穿",false,19)
	action("dive",43,794,169,62,"破拆试炼",false,21)
	action("tab_hybrid",224,794,153,62,"试样台",tab=="hybrid",21)
	action("circuit",389,794,327,62,"泄压肉渠 · 出战" if lab.data.boss_wins>0 else "首胜后开放肉渠",true,23)

func draw_fitting():
	heading("自 由 试 穿","任意拼装六个部位，观察轮廓与待机动作。试穿不会消耗器官。")
	for slot in 6:
		var y=226+slot*60
		write(LabStore.SLOTS[slot],835,y+30,21,INK,0,true)
		var options=FIT_OPTIONS[slot]
		var w=615./options.size()
		for j in options.size():
			var id=options[j]
			var label=LabStore.NAMES[id] if id>=0 else ("短钳" if slot==0 else "素体")
			action("fit_%d_%d"%[slot,id],907+j*w,y,w-10,44,label,trial[slot]==id,17)
	write("六系触手与活体表型：",835,610,16,SEAL)
	var lins=[["flesh","血肉"],["insect","虫族"],["sacred","神圣"],["demon","恶魔"],["biomech","机巧"],["spine","血脊禁忌"]]
	for i in lins.size():
		action("fitlin_"+lins[i][0],835+i*114,620,108,38,lins[i][1],try_lineage==lins[i][0],16)
	write("禁忌人骸体架与头颅：",835,682,16,SEAL)
	action("fitbody_diver",835,692,108,38,"深潜素体",try_body=="diver",15)
	action("fitbody_embryo",949,692,108,38,"苍白人骸",try_body=="embryo",15)
	action("fithead_helmet",1067,692,94,38,"铜盔",try_head=="helmet",15)
	action("fithead_servo",1167,692,104,38,"圣骸颅",try_head=="servo",15)
	action("fithead_twin",1277,692,104,38,"双生颅",try_head=="twin",15)
	action("fitgraft",1391,692,126,38,"接肢背臂",try_grafted,15)

func draw_bag():
	var organs=lab.data.organs
	heading("器 官 仓 库","选择标本后装入当前身体，同槽换装保留接驳位阶级")
	var o=selected()
	if organs.is_empty():
		specimen(0,Vector2(1070,423),224)
		specimen(1,Vector2(1315,423),202)
		write("尚未带回标本",1174,602,32,INK,1,true)
		write("挑战司闸官，拆下钻臂或闸盾后即可入库。",1174,655,21,NOTE,1)
		return
	for i in range(page*PER_PAGE,mini((page+1)*PER_PAGE,organs.size())):
		var item=organs[i]
		var uid=int(item.uid)
		var y=246+(i%PER_PAGE)*82
		var box=Rect2(828,y,274,73)
		buttons["pick"+str(uid)]=box
		var chosen=pick==uid
		cut(828,y,274,73,TEAL if chosen else Color("ffedbf") if box.has_point(mouse) else Color("c78a4628"),NOTE,8)
		write(lab.organ_display_name(item),843,y+29,21,H if chosen else INK)
		write("#%03d"%uid,1088,y+28,16,GOLD if chosen else NOTE,2)
		var use=where_used(uid)
		var innate=LabStore.TRAITS.get(item.innate_trait,[""])[0]
		write(LabStore.RARITY_NAME.get(item.rarity,"")+"  "+innate+"  "+use,843,y+56,16,P if chosen else NOTE,0,false,245)
	if page>0:action("prev",828,674,85,40,"上一页",false,17)
	if page+1<page_count():action("next",1017,674,85,40,"下一页",false,17)
	write("%d / %d"%[page+1,page_count()],965,700,19,NOTE,1)
	if o.is_empty():return
	var part=int(o.part)
	var slot=LabStore.SLOT_OF[part]
	var x=1323
	write(lab.organ_display_name(o),x,270,31,INK,1,true)
	var app=o.get("appearance",{})
	if app is Dictionary and not app.is_empty():
		OrganDraw.draw_organ(self,app,Vector2(x,382),1.25 if part==0 else 1.45,0.0,time,.32)
	elif part in [0,2]:specimen(0 if part==0 else 1,Vector2(x,382),236 if part==0 else 205)
	else:diver.icon(self,part,Vector2(x,391),165)
	write("%s   ·   %s   ·   冷却 %.1f 秒"%[LabStore.SLOTS[slot],LabStore.RARITY_NAME[o.rarity],LabStore.CD[part]],x,510,19,SEAL,1)
	var source={"boss":"司闸官战利品","clone":"定向克隆","drop":"下潜战利品","culture":"基因培养"}.get(str(o.origin),str(o.origin))
	var instinct=LabStore.INSTINCTS[o.active_instinct][0] if o.active_instinct!="" else "原生"
	write("%s    ·    本能 %s"%[source,instinct],x,544,18,NOTE,1)
	if app is Dictionary and not app.is_empty():
		write(OrganGen.summary_text(app),x,574,16,TEAL,1,false,400)
	var trait_info=LabStore.TRAITS.get(o.innate_trait,["无",""])
	write("先天词缀   "+trait_info[0],x,602,18,INK,1)
	write(trait_info[1],x,628,16,NOTE,1,false,399)
	var options=LabStore.BRANCH3.get(part,[])
	if not options.is_empty() and int(lab.data.sockets[slot])>=3:
		for opt in options:
			if opt[0]==o.choices.get("3",options[0][0]):write("+3   "+opt[1],x,641,18,SEAL,1,false,400)
	var equipped=lab.slot_uid(int(lab.data.active_preset),slot)==pick
	action("equip",1133,661,379,57,"已装入当前身体" if equipped else "试装至"+LabStore.SLOTS[slot],true,23)

func draw_grow():
	heading("接 驳 位 蜕 变","阶级保留在接驳位上，当前最高可升至 +%d"%lab.tier_cap())
	if lab.gift_ready():
		var slot=int(lab.data.gift_slot)
		write("首胜赠礼   ·   %s免费升至 +3"%LabStore.SLOTS[slot],1174,261,24,SEAL,1)
		var uid=lab.slot_uid(int(lab.data.active_preset),slot)
		if uid<0:uid=lab.slot_uid(1,slot)
		var opts=LabStore.BRANCH3.get(int(lab.organ(uid).get("part",-1)),[])
		if opts.is_empty():action("gift_",1000,281,350,51,"领取免费 +3",true)
		for i in opts.size():
			action("gift_"+opts[i][0],831+i*350,281,337,51,opts[i][1],true,19)
	else:
		var opts=LabStore.BRANCH3.get(int(selected().get("part",-1)),[])
		if not opts.is_empty() and int(lab.data.sockets[LabStore.SLOT_OF[int(selected().part)]])>=3:
			write(LabStore.NAMES[int(selected().part)]+"   ·   选择 +3 分支",1174,261,22,SEAL,1)
			for i in opts.size():
				action("branch_"+opts[i][0],831+i*350,281,337,51,opts[i][1],opts[i][0]==selected().choices.get("3",opts[0][0]),19)
		else:write("在仓库选中已达 +3 的钻臂或锯盾，可在此调整分支。",1174,285,20,NOTE,1)
	rule(353)
	for s in 6:
		var y=368+s*60
		var tier=int(lab.data.sockets[s])
		write("%s   +%d"%[LabStore.SLOTS[s],tier],839,y+33,21)
		for j in 3:
			disk(Vector2(979+j*33,y+25),11,NOTE)
			disk(Vector2(979+j*33,y+25),8,TEAL if j<tier else Color("f6d196"))
		write("已投入 %d"%lab.data.spent[s],1107,y+32,18,NOTE)
		if lab.gift_ready() and s==int(lab.data.gift_slot):write("上方领取免费 +3",1383,y+33,19,SEAL,1)
		elif tier<lab.tier_cap():action("up"+str(s),1261,y+2,245,45,"升阶   ·   营养液 %d"%lab.upgrade_cost(s),false,19)
		else:write("已达上限" if tier>0 else "首胜后开放",1383,y+33,19,SEAL,1)

func draw_hunt():
	heading("追 猎 与 克 隆","获胜时未拆下标记部位，可得 5 份样本。集齐 15 份即可克隆。")
	for i in 2:
		var part=LabStore.BOSS_PARTS[i]
		var y=255+i*205
		var n=lab.samples_of(part)
		var marked=int(lab.data.hunt)==part
		specimen(i,Vector2(920,y+86),169)
		write(LabStore.NAMES[part],1029,y+30,28,INK,0,true)
		write("样本  %d / 15"%n,1508,y+29,20,SEAL,2)
		for j in 15:rect(1031+j*32,y+58,27,12,TEAL if j<n else Color("bb905c"))
		action("hunt"+str(part),1030,y+100,213,52,"取消追猎" if marked else "标记追猎",marked)
		action("clone"+str(part),1255,y+100,251,52,"免费克隆" if lab.clone_cost()==0 else "克隆 · 营养液 10",n>=15)
		rule(y+185)
	write("首次克隆免费，之后每次消耗 10 营养液。",1174,688,20,INK,1)
	write("克隆只获得基础件，原件品质与本能不会复制。",1174,720,18,NOTE,1)

func draw_active():
	heading("活 性 槽 与 本 能","从工坊下潜，每次获胜生长一段。战败会失去尚未固化的生长。")
	var o=selected()
	if int(lab.data.boss_wins)==0:
		write("击败司闸官后开放活性槽",1174,334,26,SEAL,1)
	elif not lab.growth_active():
		if o.is_empty():write("请先在仓库选择器官",1174,334,24,NOTE,1)
		else:
			write(organ_line(o),1174,298,23,INK,1)
			action("put",1004,340,340,58,"放入活性槽",true)
	else:
		var growing=lab.organ(int(lab.data.growth.uid))
		var steps=int(lab.data.growth.steps)
		write(organ_line(growing),1174,267,22,INK,1)
		for k in 3:
			var x=840+k*226
			cut(x,290,209,56,TEAL if k<steps else Color("dfb77d"),NOTE,7)
			write(["细齿","感知环","睁眼 · 未开放"][k],x+105,326,22,H if k<steps else NOTE,1)
		var opts=lab.growth_candidates()
		for i in opts.size():
			var key=opts[i]
			action("solid"+key,840+i*226,379,209,53,"固化「%s」"%LabStore.INSTINCTS[key][0],true,20)
		action("take",1292,379,209,53,"取回（不固化）",false,19)
		if opts.is_empty():
			var learned=lab.species_instincts(growing.part)
			write("本层本能已集齐" if learned.size()>=2 else ("连胜两段可学「嫉妒」" if "irritable" in learned else "再赢一段可解锁「暴躁」"),848,412,20,NOTE)
	rule(465)
	write("物 种 档 案",841,509,26,INK,0,true)
	var row=0
	for part in 10:
		var keys=lab.species_instincts(part)
		if keys.is_empty():continue
		var names=[]
		for key in keys:names.append(LabStore.INSTINCTS[key][0])
		write(LabStore.NAMES[part]+"  ·  "+"、".join(names),841+340*(row%2),545+25*floori(row/2.),18,TEAL,0,false,330)
		row+=1
	if row==0:write("固化后的普通本能由同物种共享。",841,556,20,NOTE)
	if not o.is_empty():
		write(LabStore.NAMES[int(o.part)],841,701,20)
		action("inst_none",1060,670,124,45,"原生",o.active_instinct=="")
		var x=1196
		for key in lab.species_instincts(int(o.part)):
			action("inst_"+key,x,670,140,45,LabStore.INSTINCTS[key][0],o.active_instinct==key)
			x+=151

func draw_gallery():
	heading("六 席 收 藏","保存当前实物与分支。载入将替换当前工作配装，实物不会复制。")
	for i in 6:
		var y=254+i*79
		var label=lab.work_label(i)
		write(label if label!="" else "0%d    空席"%(i+1),840,y+32,21,INK)
		if label!="":action("wear"+str(i),1252,y,108,48,"载入")
		action("savework"+str(i),1373,y,134,48,"确认覆盖" if overwrite==i else ("收藏" if label=="" else "更新"),overwrite==i,19)

func draw_hybrid():
	heading("活 体 试 样","首拆登记后可试用 12 秒。借用标准母体，不扣费、不入库。")
	for i in 4:
		var y=242+i*99
		var key=str(i)
		var part=[1,2,9,3][i]
		var known=lab.data.genes.has(key)
		write(["血镰螺旋钻","换壳闸盾","雾囊跳足","修复腺体"][i],839,y+30,23,INK,0,true)
		write(["进水口 · 螳臂","剥壳浅滩 · 蟹壳","毒囊池 · 毒囊","母虫 · 腺体"][i],839,y+65,18,NOTE)
		write("研究 %d  ·  %s"%[lab.data.research.get(key,0),"已登记" if known else "未拆下"],1060,y+31,18,SEAL)
		if known and i<3:action("trial"+key,1255,y,248,48,"试用 · "+["收钻追加流血","蜕壳挡下一击","落地腐蚀雾"][i],true,18)
		if i in [0,2,3]:
			var n=lab.samples_of(part)
			var need=12 if i==3 else 6
			action("clone"+str(part),1070,y+47,432,41,"克隆%s   %d/%d  ·  %d 营养液"%[LabStore.NAMES[part],n,need,lab.clone_cost()],n>=need,17)
		else:write("蟹壳样本计入锯盾克隆进度",1060,y+77,17,NOTE)
	action("tab_culture",840,659,340,56,"进入培养台 · 基因融合",true,20)
	action("tab_wall",1195,659,310,56,"12 件螺旋颚对照墙",false,19)

func draw_culture():
	heading("实 验 培 养 台","母体定骨架，供体给副动作，可选第三基因只改外层外观。")
	var await_p=lab.awaiting_culture()
	if not await_p.is_empty():
		var rec=OrganGen.recipe(str(await_p.recipe_id))
		write("异常胚胎成熟 · 请选择最终定型（%s）"%rec.name,1174,252,22,SEAL,1,true)
		var stable_app=await_p.appearance.duplicate(true)
		stable_app["grade"]="stable"
		cut(840,275,320,280,Color("c78a4628"),NOTE,8)
		write("稳定版 · 无副作用",1000,304,19,INK,1,true)
		OrganDraw.draw_organ(self,stable_app,Vector2(1000,408),1.05,0.0,time,.32)
		write(OrganGen.summary_text(stable_app),1000,518,15,NOTE,1,false,295)
		action("cab_%s:0"%await_p.project_id,860,570,280,50,"确认稳定版入库",false,19)
		cut(1188,275,320,280,Color("9d351e22"),SEAL,8)
		write("异常版 · 高变体演出",1348,304,19,SEAL,1,true)
		OrganDraw.draw_organ(self,await_p.appearance,Vector2(1348,408),1.05,0.0,time,.48)
		write(OrganGen.summary_text(await_p.appearance),1348,518,15,SEAL,1,false,295)
		action("cab_%s:1"%await_p.project_id,1208,570,280,50,"确认异常版入库",true,19)
		action("tab_hybrid",840,664,210,48,"返回活体试样",false,18)
		return
	var rids=OrganGen.recipe_ids()
	for i in rids.size():
		var rid=rids[i]
		var rec=OrganGen.recipe(rid)
		var ok=lab.recipe_unlocked(rid)
		action("crec_"+rid,836+i*225,228,215,44,rec.name+("" if ok else " (未登记)"),culture_recipe==rid,17)
	var rec=OrganGen.recipe(culture_recipe)
	var ph=null if culture_ph_id=="" else {"id":culture_ph_id,"strength":culture_ph_strength}
	var samples=OrganGen.preview_samples(culture_recipe,ph)
	var preview_app=samples[culture_preview_idx%samples.size()] if not samples.is_empty() else {}
	cut(836,284,356,220,Color("211713eb"),GOLD,9)
	write("可能外形 %d / 3 · 预览不扣费"%[culture_preview_idx+1],1014,310,16,GOLD,1)
	OrganDraw.draw_organ(self,preview_app,Vector2(1014,394),1.02 if rec.part==0 else 1.25,0.0,time,.36)
	write(OrganGen.summary_text(preview_app),1014,486,14,P,1,false,338)
	for i in 3:
		action("cpre_"+str(i),836+i*121,512,113,34,"样貌 %d"%(i+1),culture_preview_idx==i,15)
	# 右侧三栏信息：必继 / 可变 / 仅外观
	write("必定继承：%s + %s"%[rec.mother,rec.sub_name],1208,304,17,INK,0,true,305)
	write(rec.sub_desc,1208,332,15,NOTE,0,false,305)
	var is_tut=not bool(lab.data.culture_tutorial_used)
	write("可能变化：" + ("教学稳定 100%" if is_tut else "稳定65% 优秀25% 异常8% 奇迹2%"),1208,370,15,SEAL,0,false,305)
	write("第三表型（仅改外观，无战斗加成）：",1208,396,15,INK)
	action("cph_none",1208,406,56,30,"无",culture_ph_id=="",14)
	var crab_ok=lab.phenotype_unlocked("crab_shell")
	var tox_ok=lab.phenotype_unlocked("toxic_veins")
	var hand_ok=lab.phenotype_unlocked("clinging_hands")
	var face_ok=lab.phenotype_unlocked("face_relief")
	action("cph_crab_shell:subtle",1268,406,76,30,"蟹壳·轻" if crab_ok else "蟹壳",culture_ph_id=="crab_shell" and culture_ph_strength=="subtle",13)
	action("cph_crab_shell:bold",1348,406,76,30,"蟹壳·明" if crab_ok else "蟹壳",culture_ph_id=="crab_shell" and culture_ph_strength=="bold",13)
	action("cph_toxic_veins:bold",1428,406,78,30,"毒脉·明" if tox_ok else "毒脉",culture_ph_id=="toxic_veins",13)
	action("cph_clinging_hands:subtle",1208,442,96,30,"攀附手·轻" if hand_ok else "攀附手",culture_ph_id=="clinging_hands" and culture_ph_strength=="subtle",13)
	action("cph_clinging_hands:bold",1308,442,96,30,"攀附手·明" if hand_ok else "攀附手",culture_ph_id=="clinging_hands" and culture_ph_strength=="bold",13)
	action("cph_face_relief:bold",1408,442,98,30,"沉睡人面" if face_ok else "人面",culture_ph_id=="face_relief",13)
	write("脐带塑形（每波首达 +5，3 波显纹）：",1208,504,15,INK)
	var umbs=[["none","无"],["break","破拆"],["burn","灼烧"],["bleed","流血"],["block","格挡"]]
	for i in umbs.size():
		var ukey=umbs[i][0]
		var active_u=(culture_umbilical=="" and ukey=="none") or culture_umbilical==ukey
		action("cumb_"+ukey,1208+i*60,516,56,30,umbs[i][1],active_u,14)
	var cur=lab.active_culture()
	if not cur.is_empty():
		var crec=OrganGen.recipe(str(cur.recipe_id))
		cut(836,560,670,84,Color("102e28f2"),GOLD,8)
		write("孵化中：%s   ·   进度 %d / %d   ·   脐带 %d / 3"%[crec.name,int(cur.progress),int(cur.target),int(cur.umbilical_hits)],856,594,19,GOLD)
		var pct=clampf(float(cur.progress)/maxf(1.0,float(cur.target)),0.0,1.0)
		rect(856,612,630,14,Color("0a1916"))
		rect(856,612,630*pct,14,Color("5ec4aa"))
	else:
		var cost=lab.culture_cost()
		var btn_txt="开始教学培养（免费 · 70 进度）" if cost==0 else "开始培养（营养液 %d · 240 进度）"%cost
		action("cstart",836,568,670,58,btn_txt,true,21)
	action("tab_hybrid",836,660,210,48,"返回活体试样",false,18)
	action("tab_wall",1060,660,235,48,"12 件螺旋颚对照墙",false,18)

func draw_wall():
	heading("同 配 方 轮 廓 对 照 墙","12 件「噬岩螺旋颚」稳定档个体：关闭颜色后仍可凭轮廓区分不同个体。")
	if wall_samples.is_empty():rebuild_wall()
	for i in wall_samples.size():
		var col=i%4
		var row=i/4
		var x=836+col*169
		var y=228+row*140
		cut(x,y,161,132,Color("1c1918f0") if wall_mono else Color("241a14eb"),NOTE,7)
		var app=wall_samples[i].duplicate(true)
		if wall_mono:
			app["palette"]="abyss"
		OrganDraw.draw_organ(self,app,Vector2(x+76,y+58),.48,0.0,time+i*.3,.35)
		write("#%02d %s"%[i+1,OrganGen.JAW_NAMES.get(str(app.jaw),"")],x+80,y+118,14,P,1)
	action("wall_reroll",836,660,220,48,"重新生成 12 件",true,18)
	action("wall_mono",1070,660,220,48,"恢复局部配色" if wall_mono else "统一色板检视轮廓",false,17)
	action("tab_culture",1304,660,202,48,"返回培养台",false,18)

func draw_jaw():
	heading("噬 岩 螺 旋 颚","杂交样品    /    暴胀肉钻臂  ×  巨口吞噬胃囊")
	specimen(2,Vector2(1174,416),385)
	write("活吞吐骨炮",1174,619,29,SEAL,1,true)
	write("钻穿残血目标后将其吞下，收钻时吐出高伤骨炮。",1174,666,21,INK,1)
	write("吞噬与寄生器官的冷却推进 1.5 秒。",1174,705,20,NOTE,1)

func _draw():
	buttons.clear()
	if plate:draw_texture_rect(plate,Rect2(0,0,1600,900),false)
	else:rect(0,0,1600,900,Color("eed3aa"))
	for i in 34:
		var p=Vector2(fposmod(i*157+sin(time+i)*13,740),675-fposmod(i*117+time*(6+i%12),570))
		glow(p,11,Color(1,.82,.32,.39))
		disk(p,1.6,Color(H,.85))
	draw_body_panel()
	if tab=="try":
		action("fit_fire",804,24,345,57,"灼烧锅炉套",trial==Circuit.FIRE,23)
		action("fit_blood",1170,24,345,57,"流血母巢套",trial==Circuit.BROOD,23)
	else:
		for i in TABS.size():
			action("tab_"+TABS[i][0],770+i*161,24,153,57,["仓库","蜕变","追猎","本能","杂交"][i],tab==TABS[i][0],24)
	match tab:
		"try":draw_fitting()
		"bag":draw_bag()
		"grow":draw_grow()
		"hunt":draw_hunt()
		"active":draw_active()
		"hybrid":draw_hybrid()
		"culture":draw_culture()
		"wall":draw_wall()
		"jaw":draw_jaw()
		"gallery":draw_gallery()
	rule(741)
	var msg=notice if notice!="" else "数字键 1 – 5 切换手札    ·    Esc 返回司闸官"
	if tab=="hybrid" and notice=="":msg="正式融合将在骨钟工坊后开放。登记与获得实物分别结算。" 
	if tab=="try":msg="Esc 退出试穿。正式换装请在仓库选择已获得的器官。"
	var lines=msg.split("\n",false)
	while lines.size()>3:
		lines[0]+="    "+lines[1]
		lines.remove_at(1)
	for i in lines.size():
		write(lines[i],831,769+24*i,18,SEAL if notice!="" else NOTE,0,false,686)
