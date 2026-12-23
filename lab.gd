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
var contract_part=0
var contract_faction="bone_court"
var contract_relic="relic_ichor_leech"
var try_head="helmet"
var try_grafted=false
var try_seeds={"frame":"","dermal":"","gland":""}
var hub_x=1380.0
var hub_target_x=1380.0
var hub_facing=1
var hub_walk_phase=0.0
var hub_cam_x=580.0
var hub_moving=false
var hub_stride=0.0
var gallery_focus=-1
var seed_view="seeds"
var seed_page=0
const HUB_WIDTH=3600.0
const HUB_ZONES=[
	{"id":"gallery","x":480.0,"name":"六席玻璃展馆","sub":"6 座透明培养舱 · 实时检视并切换已收藏身体","action":"tab_gallery"},
	{"id":"bench","x":1380.0,"name":"手术与基因改造台","sub":"装卸 6 槽器官 · 蜕变分支 · 植入基因种子","action":"tab_bag"},
	{"id":"culture","x":2280.0,"name":"活体培养与克隆室","sub":"杂交培养舱 · 脐带塑形 · 追猎定向克隆","action":"tab_culture"},
	{"id":"shaft","x":3140.0,"name":"深潜升降井","sub":"前往泄压肉渠 / 骨钟工坊 / 破拆试炼","action":"circuit"},
]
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
	elif lab.persistent:
		tab="hub"
	if lab.data.report.size()>0:notice="\n".join(lab.data.report)
	if not lab.data.organs.is_empty():
		pick=int(lab.data.organs.back().uid)
		page=page_count()-1
	sound.muted=not lab_persist()
	queue_redraw()

func _process(delta):
	mouse=get_global_mouse_position()
	time+=delta
	if tab=="hub":
		var dir=0.0
		if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):dir-=1.0
		if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):dir+=1.0
		if absf(dir)>0.1:
			hub_facing=1 if dir>0 else -1
			hub_x=clampf(hub_x+dir*350.0*delta,120.0,HUB_WIDTH-120.0)
			hub_target_x=hub_x
			hub_moving=true
		elif absf(hub_target_x-hub_x)>6.0:
			var step_dir=1.0 if hub_target_x>hub_x else -1.0
			hub_facing=int(step_dir)
			var move=minf(absf(hub_target_x-hub_x),350.0*delta)
			hub_x+=step_dir*move
			hub_moving=true
		else:
			hub_moving=false
		hub_stride=move_toward(hub_stride,1.0 if hub_moving else 0.0,delta*7.5)
		if hub_stride>0:
			hub_walk_phase+=delta*9.5
		hub_cam_x=lerpf(hub_cam_x,clampf(hub_x-800.0,0.0,HUB_WIDTH-1600.0),1.0-exp(-delta*7.5))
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
	elif code.begins_with("weargo"):
		var idx=int(code.substr(6))
		if lab.wear_work(idx):
			run_action("circuit")
			return
	elif code.begins_with("wear"):
		if lab.wear_work(int(code.substr(4))):notice="已载入收藏配装"
	elif code.begins_with("gpick"):
		gallery_focus=int(code.substr(5))
	elif code.begins_with("hubgo_") or code.begins_with("sign_"):
		var target_id=code.get_slice("_",1)
		for z in HUB_ZONES:
			if z.id==target_id:
				hub_x=float(z.x)
				hub_target_x=hub_x
				hub_cam_x=clampf(hub_x-800.0,0.0,HUB_WIDTH-1600.0)
				run_action(str(z.action))
				return
	elif code.begins_with("fitseed_"):
		var sid=code.substr(8)
		if LabStore.GENE_SEEDS.has(sid):
			var sk=str(LabStore.GENE_SEEDS[sid].slot)
			try_seeds[sk]="" if str(try_seeds.get(sk,""))==sid else sid
	elif code.begins_with("seed_"):
		lab.equip_gene_seed(code.substr(5))
	elif code.begins_with("heart_"):
		lab.equip_heart(code)
	elif code.begins_with("press_"):
		var p:int=int(str(code).substr(6))
		lab.set_dive_pressure(p)
		notice=lab.message
	elif code.begins_with("craft_bp_"):
		var bpid:int=int(str(code).substr(9))
		if lab.craft_blueprint(bpid)>=0:
			pick=int(lab.data.organs.back().uid)
		notice=lab.message
	elif code.begins_with("skel_"):
		var sk:String=str(code).substr(5)
		if lab.switch_skeleton(sk):
			notice=lab.message
		elif lab.skeleton_preview_allowed(sk):
			lab.switch_skeleton(sk,true)
			notice="试穿体架："+str(LabStore.Registry.SKELETON_NAMES.get(sk,sk))+"（首通肉渠后可保存）"
		else:
			notice=lab.message
	elif code=="sview_seeds":
		seed_view="seeds"
		seed_page=0
	elif code=="sview_hearts":
		seed_view="hearts"
		seed_page=0
	elif code=="spage_toggle":
		seed_page=(seed_page+1)%(2 if seed_view=="hearts" else 3)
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
	elif code=="fit_reset":
		trial=lab.preset_parts()
		try_seeds={"frame":"","dermal":"","gland":""}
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
		var next_tab=code.substr(4)
		if next_tab=="try":
			if trial.is_empty():trial=lab.preset_parts()
		else:
			trial.clear()
		tab=next_tab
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
	elif code.begins_with("branch5_"):
		if lab.choose_branch(pick,code.substr(8),5):notice="已更新 +5 分支"
	elif code.begins_with("branch_"):
		if lab.choose_branch(pick,code.substr(7),3):notice="已更新 +3 分支"
	elif code.begins_with("zone_"):
		var zn=code.substr(5)
		if lab.set_dive_zone(zn):notice="已切换下潜层区："+{"reef":"Ⅰ 泄压肉渠","bell":"Ⅱ 骨钟工坊","furnace":"Ⅲ 炼血熔炉","spire":"Ⅳ 灵视菌塔","chamber":"Ⅴ 造物主心室","endless":"∞ 无尽深渊"}.get(zn,zn)
	elif code=="contract_part":
		contract_part=(contract_part+1)%LabStore.PARTS.size()
	elif code=="contract_faction":
		var fks=["bone_court","heretic_lab","rot_garden","deep_abyss","brass_order","brood_hive"]
		contract_faction=fks[(fks.find(contract_faction)+1)%fks.size()]
	elif code=="contract_relic":
		var rks=["","relic_ichor_leech","relic_neural_steal","relic_dual_port"]
		contract_relic=rks[(rks.find(contract_relic)+1)%rks.size()]
	elif code=="contract_sign":
		lab.sign_hunt_contract(contract_part,contract_faction,contract_relic)
		notice=lab.message
	elif code=="contract_clear":
		lab.clear_hunt_contract()
		notice=lab.message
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

func _nearest_hub_zone()->Dictionary:
	var best={}
	var best_d=230.0
	for z in HUB_ZONES:
		var dist=absf(float(z.x)-hub_x)
		if dist<best_d:
			best_d=dist
			best=z
	return best

func _input(event):
	if event is InputEventKey and event.pressed and not event.echo:
		if tab=="try" and event.keycode==KEY_ESCAPE:
			run_action("done")
			return
		if tab=="hub":
			if event.keycode in [KEY_E,KEY_ENTER,KEY_SPACE]:
				var z=_nearest_hub_zone()
				if not z.is_empty():
					run_action(str(z.action))
					return
			elif event.keycode==KEY_ESCAPE:
				run_action("home")
				return
		if tab in ["gallery","seeds"] and event.keycode==KEY_ESCAPE:
			run_action("tab_hub")
			return
		var keys={KEY_1:"tab_bag",KEY_2:"tab_grow",KEY_3:"tab_hunt",KEY_4:"tab_active",KEY_5:"tab_hybrid",KEY_Q:"exit",KEY_ESCAPE:"tab_hub"}
		if event.keycode==KEY_Q:get_tree().quit()
		elif event.keycode in keys:run_action(keys[event.keycode])
	if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
		var p=get_global_mouse_position()
		for key in buttons:
			if buttons[key].has_point(p):
				run_action(key)
				return
		if tab=="hub" and p.y>110 and p.y<820:
			hub_target_x=clampf(p.x+hub_cam_x,120.0,HUB_WIDTH-120.0)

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
var conservatory:Texture2D
var vessel:Texture2D
var stations:Texture2D

func _load_hub_art():
	if conservatory:return
	conservatory=load_plate("lab/conservatory")
	vessel=load_plate("lab/vessel")
	stations=load_plate("lab/stations")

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

# 一层渐变漆面，金属边缘只在迎光面提亮。
func _panel(x,y,w,h,top,bottom,rim,c=8.0):
	var pts=PackedVector2Array([Vector2(x+c,y),Vector2(x+w-c,y),Vector2(x+w,y+c),Vector2(x+w,y+h-c),Vector2(x+w-c,y+h),Vector2(x+c,y+h),Vector2(x,y+h-c),Vector2(x,y+c)])
	draw_colored_polygon(Transform2D(0,Vector2(0,3))*pts,Color("0c090958"))
	var colors=PackedColorArray()
	for pt in pts:colors.append(top.lerp(bottom,(pt.y-y)/h))
	draw_polygon(pts,colors)
	pts.append(pts[0])
	draw_polyline(pts,rim,1.45,true)
	ln(Vector2(x+c,y+2),Vector2(x+w-c,y+2),Color(1,.92,.68,.25),1)
	ln(Vector2(x+c,y+h-2),Vector2(x+w-c,y+h-2),Color(0,.04,.03,.34),1.5)

func _plaque(x,y,w,h,active=false):
	_panel(x,y,w,h,Color("1d4943f8") if active else Color("183432f6"),Color("081c1cfb"),H if active else Color("bc9258"),11)
	for px in [x+12,x+w-12]:
		rivet(Vector2(px,y+h*.5),3)

func action(key,x,y,w,h,title,active=false,sz=21):
	var box=Rect2(x,y,w,h)
	buttons[key]=box
	var hover=box.has_point(mouse)
	var nav=tab in ["hub","gallery"] or x<740
	var top=Color("315551") if nav else Color("ffebbe")
	var bottom=Color("112d2b") if nav else Color("d9a662")
	if active:
		top=Color("308879")
		bottom=Color("0e453e")
	if hover:
		top=top.lightened(.2)
		bottom=bottom.lightened(.09)
	_panel(x,y,w,h,top,bottom,H if active or hover else (Color("9c8050") if nav else Color("805022")),6)
	var tc=H if active else (P if nav else INK)
	write(title,x+w*.5,y+h*.5+sz*.34,sz,tc,1,false,w-12)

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
		equipped[LabStore.part_slot(part)]=part
	return equipped

func draw_body_panel():
	var preset=int(lab.data.active_preset)
	_plaque(21,20,718,78)
	write("血 肉 锻 炉",44,71,32,H,0,true)
	if tab=="try":
		action("fit_reset",352,35,210,45,"恢复原配装")
	else:
		action("tab_hub",238,35,112,45,"基地长廊",false,18)
		action("tab_gallery",358,35,126,45,"六席玻璃舱",tab=="gallery",18)
		action("tab_seeds",492,35,98,45,"基因手术",tab=="seeds",17)
	action("home",598,35,122,45,"主界面",false,18)
	var anchors=[Vector2(105,375),Vector2(650,375),Vector2(650,190),Vector2(105,190),Vector2(650,554),Vector2(105,554)]
	shown_parts=display_parts()
	var effects=lab.combat_effects()
	var hovering=tab=="bag" and Rect2(1133,661,379,57).has_point(mouse) and not selected().is_empty()
	if hovering:
		var part=int(selected().part)
		var slot=LabStore.part_slot(part)
		effects[slot]=lab.organ_effects(selected(),slot)
	for s in effects.keys():
		if effects[s].part!=shown_parts[s]:effects.erase(s)
	var pose={"mirror":true,"skeleton":lab.current_skeleton(),"gene_seeds":try_seeds if tab=="try" else lab.data.get("gene_seeds",{})}
	if tab=="try":
		pose["lineage"]=try_lineage
		pose["body"]=try_body
		pose["head"]=try_head
		pose["grafted"]=try_grafted
	var tall=pose.gene_seeds.get("frame","")!=""
	glow(Vector2(370,391),286,Color("0c2523ad"),1.25)
	diver.draw(self,shown_parts,Vector2(365,648),.87 if tall else .96,time,mouse,pose,effects)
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
		elif part>=0 and diver.has_piece(part):diver.icon(self,part,p,64)
		elif part==-1 and s==0:diver.icon(self,"claw",p,65)
		else:write("触" if part==3 else "◇",p.x,p.y+12,33,GOLD,1,true)
		_panel(p.x-86,p.y+38,172,55,TEAL if hover else Color("413021"),Color("1d1813fa"),G,6)
		var badge="补位" if circuit_preview and borrowed else "预览" if borrowed else "+%d"%lab.data.sockets[s]
		write(LabStore.SLOTS[s]+"  "+badge,p.x,p.y+60,18,GOLD,1)
		var custom_nm=str(effects[s].get("custom_name","")) if effects.has(s) else ""
		var name_text=custom_nm if custom_nm!="" else (LabStore.part_name(part) if part>=0 else ("初始短钳" if s==0 else "空槽"))
		if hover and uid>=0 and tab!="try":name_text="点击卸下"
		write(name_text,p.x,p.y+83,18,P,1)
	# 10 号 §3.2：工坊手术台显性引擎共鸣徽章条（只读，最多展示 5 枚 active/near）
	var res_all=Circuit.compute_resonances(shown_parts,effects,str(lab.data.get("heart","heart_embryo")),pose.gene_seeds,true,true)
	var shown_res:Array=[]
	for item in res_all:
		if str(item.state)=="active":shown_res.append(item)
	for item in res_all:
		if str(item.state)=="near" and shown_res.size()<5:shown_res.append(item)
	if shown_res.size()>5:shown_res=shown_res.slice(0,5)
	var rx=26.0
	for item in shown_res:
		var bw=134.0
		var box=Rect2(rx,651,bw,25)
		var is_act=str(item.state)=="active"
		var bcol:Color=item.color if is_act else Color("9e8a6c")
		var hov=box.has_point(mouse)
		rect(box.position.x,box.position.y,bw,25,Color("1a1511ea") if not is_act else Color(bcol.r*0.20,bcol.g*0.20,bcol.b*0.20,0.92))
		var border=bcol if (is_act or hov) else Color(bcol.r,bcol.g,bcol.b,0.45)
		ln(box.position,box.position+Vector2(bw,0),border,1.5 if is_act else 1.0)
		ln(box.position+Vector2(0,25),box.position+Vector2(bw,25),border,1.5 if is_act else 1.0)
		write(("● " if is_act else "○ ")+str(item.name),rx+bw*.5,669,14,bcol if is_act else Color("cdbda0"),1)
		if hov:
			var tip_txt=str(item.name)+(" · 已点亮" if is_act else (" · "+str(item.missing_hint)))
			notice=tip_txt
		rx+=bw+9.0
	_plaque(21,683,718,198)
	write("营养液  %d"%lab.data.nutrition,46,724,23,H)
	write("胜场  %d"%lab.data.boss_wins,250,724,21,P)
	var hunt=int(lab.data.hunt)
	write("追猎   "+(LabStore.part_name(hunt) if hunt>=0 else "未标记"),440,724,19,P)
	if tab!="try":
		var cur_sk=lab.current_skeleton()
		var sk_btns=[["humanoid","直立"],["crawler","虫兽"],["hover","悬浮"]]
		for si in sk_btns.size():
			var sk_id=sk_btns[si][0]
			var sk_lbl=sk_btns[si][1]
			action("skel_"+sk_id,560+si*52,692,48,28,sk_lbl,cur_sk==sk_id,13)
		var cur_z=str(lab.data.get("dive_zone","reef"))
		if cur_z!="endless" and lab.max_pressure_for(cur_z)>=2:
			var cur_p=int(lab.data.get("dive_pressure",1))
			action("press_1",320,692,48,28,"常压",cur_p==1,13)
			action("press_2",372,692,48,28,"加压",cur_p==2,13)
	var hint="当前配装自动保存 · 点六席收藏保留方案"
	if lab.gift_ready():hint="首胜赠礼   ·   前往蜕变领取%s免费 +3"%LabStore.SLOTS[int(lab.data.gift_slot)]
	if hovering:hint="预览所选器官，点击试装按钮后保存"
	if circuit_preview:hint="出战预览   ·   空位临时补齐，借用件不入库"
	if tab=="try":hint="自由试穿   ·   只看外观，不更改仓库和预设"
	write(hint,46,764,19,GOLD,0,false,330 if bool(lab.data.get("bell_unlocked",false)) else 500)
	if tab=="try":
		action("done",43,794,663,62,"结束试穿 · 返回主界面" if fitting_only else "结束试穿 · 恢复配装",true,23)
		return
	action("try",560,737,155,39,"自由试穿",false,19)
	action("dive",43,794,169,62,"破拆试炼",false,21)
	action("tab_hybrid",224,794,153,62,"试样台",tab=="hybrid",21)
	if bool(lab.data.get("endless_unlocked",false)):
		var cur_z=str(lab.data.get("dive_zone","reef"))
		var zw=26
		action("zone_reef",389,737,zw,39,"Ⅰ",cur_z=="reef",12)
		action("zone_bell",389+28,737,zw,39,"Ⅱ",cur_z=="bell",12)
		action("zone_furnace",389+56,737,zw,39,"Ⅲ",cur_z=="furnace",12)
		action("zone_spire",389+84,737,zw,39,"Ⅳ",cur_z=="spire",12)
		action("zone_chamber",389+112,737,zw,39,"Ⅴ",cur_z=="chamber",12)
		action("zone_endless",389+140,737,zw+4,39,"∞",cur_z=="endless",13)
		var btn_lbl={"reef":"泄压肉渠 · 出战","bell":"骨钟工坊 · 出战","furnace":"炼血熔炉 · 出战","spire":"灵视菌塔 · 出战","chamber":"造物主心室 · 出战","endless":"无尽深渊 · 出战"}.get(cur_z,"无尽深渊 · 出战")
		action("circuit",389,794,327,62,btn_lbl,true,22)
	elif bool(lab.data.get("chamber_unlocked",false)):
		var cur_z=str(lab.data.get("dive_zone","reef"))
		var zw=31
		action("zone_reef",389,737,zw,39,"Ⅰ",cur_z=="reef",13)
		action("zone_bell",389+33,737,zw,39,"Ⅱ",cur_z=="bell",13)
		action("zone_furnace",389+66,737,zw,39,"Ⅲ",cur_z=="furnace",13)
		action("zone_spire",389+99,737,zw,39,"Ⅳ",cur_z=="spire",13)
		action("zone_chamber",389+132,737,zw+4,39,"Ⅴ",cur_z=="chamber",13)
		var btn_lbl={"reef":"泄压肉渠 · 出战","bell":"骨钟工坊 · 出战","furnace":"炼血熔炉 · 出战","spire":"灵视菌塔 · 出战","chamber":"造物主心室 · 出战"}.get(cur_z,"造物主心室 · 出战")
		action("circuit",389,794,327,62,btn_lbl,true,22)
	elif bool(lab.data.get("spire_unlocked",false)):
		var cur_z=str(lab.data.get("dive_zone","reef"))
		action("zone_reef",389,737,40,39,"Ⅰ肉",cur_z=="reef",12)
		action("zone_bell",431,737,40,39,"Ⅱ钟",cur_z=="bell",12)
		action("zone_furnace",473,737,40,39,"Ⅲ炉",cur_z=="furnace",12)
		action("zone_spire",515,737,42,39,"Ⅳ塔",cur_z=="spire",12)
		var btn_lbl="灵视菌塔 · 出战" if cur_z=="spire" else ("炼血熔炉 · 出战" if cur_z=="furnace" else ("骨钟工坊 · 出战" if cur_z=="bell" else "泄压肉渠 · 出战"))
		action("circuit",389,794,327,62,btn_lbl,true,23)
	elif bool(lab.data.get("furnace_unlocked",false)):
		var cur_z=str(lab.data.get("dive_zone","reef"))
		action("zone_reef",389,737,54,39,"Ⅰ肉渠",cur_z=="reef",13)
		action("zone_bell",446,737,54,39,"Ⅱ骨钟",cur_z=="bell",13)
		action("zone_furnace",503,737,54,39,"Ⅲ熔炉",cur_z=="furnace",13)
		var btn_lbl="炼血熔炉 · 出战" if cur_z=="furnace" else ("骨钟工坊 · 出战" if cur_z=="bell" else "泄压肉渠 · 出战")
		action("circuit",389,794,327,62,btn_lbl,true,23)
	elif bool(lab.data.get("bell_unlocked",false)):
		var is_b=str(lab.data.get("dive_zone","reef"))=="bell"
		action("zone_reef",389,737,79,39,"Ⅰ 肉渠",not is_b,15)
		action("zone_bell",474,737,79,39,"Ⅱ 骨钟",is_b,15)
		action("circuit",389,794,327,62,"骨钟工坊 · 出战" if is_b else "泄压肉渠 · 出战",true,23)
	else:
		action("circuit",389,794,327,62,"泄压肉渠 · 出战" if lab.data.boss_wins>0 else "首胜后开放肉渠",true,23)

func draw_fitting():
	heading("自 由 试 穿","任意拼装六个部位与基因种子，实时观察体格、脓球与活体表型变化。")
	for slot in 6:
		var y=222+slot*53
		write(LabStore.SLOTS[slot],835,y+28,20,INK,0,true)
		var options=FIT_OPTIONS[slot]
		var w=615./options.size()
		for j in options.size():
			var id=options[j]
			var label=LabStore.NAMES[id] if id>=0 else ("短钳" if slot==0 else "素体")
			action("fit_%d_%d"%[slot,id],907+j*w,y,w-10,40,label,trial[slot]==id,16)
	write("基因种子体态异化（实时生效）：",835,554,16,SEAL)
	var s_keys=["seed_ossmodula","seed_chitin_limb","seed_pustule_sac","seed_black_carapace"]
	for i in s_keys.size():
		var sid=s_keys[i]
		var sdef=LabStore.GENE_SEEDS[sid]
		var on=str(try_seeds.get(sdef.slot,""))==sid
		action("fitseed_"+sid,835+i*171,563,164,38,str(sdef.short),on,16)
	write("六系触手与活体表型：",835,622,16,SEAL)
	var lins=[["flesh","血肉"],["insect","虫族"],["sacred","神圣"],["demon","恶魔"],["biomech","机巧"],["spine","血脊禁忌"]]
	for i in lins.size():
		action("fitlin_"+lins[i][0],835+i*114,631,108,36,lins[i][1],try_lineage==lins[i][0],15)
	write("禁忌人骸体架与头颅：",835,686,16,SEAL)
	action("fitbody_diver",835,695,108,36,"深潜素体",try_body=="diver",15)
	action("fitbody_embryo",949,695,108,36,"苍白人骸",try_body=="embryo",15)
	action("fithead_helmet",1067,695,94,36,"铜盔",try_head=="helmet",15)
	action("fithead_servo",1167,695,104,36,"圣骸颅",try_head=="servo",15)
	action("fithead_twin",1277,695,104,36,"双生颅",try_head=="twin",15)
	action("fitgraft",1391,695,126,36,"接肢背臂",try_grafted,15)

func draw_seeds():
	if seed_view=="hearts":
		heading("心 脏 灌 流 槽","全身唯一内部装备槽：专管压力供能曲线与全局 Buff 转化，随六席独立保存。")
		action("sview_seeds",836,226,240,40,"基因种子手术（12 枚）",false,15)
		action("sview_hearts",1086,226,240,40,"内部心脏槽（7 颗蓝图）",true,15)
		action("spage_toggle",1336,226,176,40,"第 %d / 2 页 ▸"%(seed_page%2+1),false,15)
		var cur_h=str(lab.data.get("heart","heart_embryo"))
		var h_all=["heart_embryo","heart_brass","heart_frenzy","heart_rot","heart_ichor","heart_abyss","heart_mimic"]
		var h_start=0 if (seed_page%2)==0 else 4
		var h_end=mini(h_all.size(),h_start+4)
		for row_i in range(h_start,h_end):
			var hid=h_all[row_i]
			var hdef:Dictionary=LabStore.HEARTS[hid]
			var y=278+(row_i-h_start)*108
			var unlocked=lab.heart_unlocked(hid)
			var equipped=cur_h==hid
			if equipped:
				_panel(826,y,696,98,Color("24544b"),Color("102f2c"),G)
			else:
				_panel(826,y,696,98,Color("ffedc7"),Color("f0d1a0"),Color("aa7747"))
			var p=Vector2(876,y+49)
			disk(p,32,Color("4b1720") if equipped else Color("3d2519"))
			ring(p,31,GOLD if equipped else G,2)
			write("心",p.x,p.y+10,26,H if equipped else GOLD,1,true)
			write(str(hdef.name),926,y+34,21,H if equipped else INK,0,true)
			write(str(hdef.desc),926,y+68,15,P if equipped else NOTE,0,false,430)
			if unlocked:
				action(hid,1376,y+28,124,42,"已灌流" if equipped else "灌流",equipped,17)
			else:
				write("尚未解锁",1438,y+42,16,SEAL,1)
				write(str(hdef.unlock_hint),1438,y+68,13,NOTE,1,false,150)
		return
	heading("基 因 种 子 手 术","骨骸、表皮与腺体各可植入一枚种子（全 12 枚）。再次点击已植入种子即可卸下。")
	action("sview_seeds",836,226,240,40,"基因种子手术（12 枚）",true,15)
	action("sview_hearts",1086,226,240,40,"心脏灌流槽（7 颗）",false,15)
	action("spage_toggle",1336,226,176,40,"第 %d / 3 页 ▸"%(seed_page%3+1),false,15)
	var cur_seeds:Dictionary=lab.data.get("gene_seeds",{})
	var all_keys=["seed_ossmodula","seed_chitin_limb","seed_fetal_coil","seed_pustule_sac","seed_black_carapace","seed_vent_spines","seed_sacred_porcelain","seed_magma_hide","seed_furnace_gland","seed_shoulder_maw","seed_ocular_node","seed_leech_nest"]
	var start_idx=(seed_page%3)*4
	var end_idx=mini(all_keys.size(),start_idx+4)
	for row_i in range(start_idx,end_idx):
		var sid=all_keys[row_i]
		var sdef:Dictionary=LabStore.GENE_SEEDS[sid]
		var y=278+(row_i-start_idx)*108
		var unlocked=lab.seed_unlocked(sid)
		var equipped=str(cur_seeds.get(sdef.slot,""))==sid
		if equipped:
			_panel(826,y,696,98,Color("24544b"),Color("102f2c"),G)
		else:
			_panel(826,y,696,98,Color("ffedc7"),Color("f0d1a0"),Color("aa7747"))
		var p=Vector2(878,y+49)
		disk(p,34,Color("3d2519"))
		ring(p,33,GOLD if equipped else G,2)
		glow(p,34,Color("eba45166"))
		if sid in ["seed_ossmodula","seed_chitin_limb","seed_pustule_sac","seed_black_carapace"]:
			diver.graft_icon(self,sid,p,62,Color.WHITE if unlocked else Color("aba49c"))
		else:
			var glyph={"seed_fetal_coil":"胎","seed_vent_spines":"刺","seed_sacred_porcelain":"瓷","seed_magma_hide":"熔","seed_furnace_gland":"炉","seed_shoulder_maw":"颚","seed_ocular_node":"瞳","seed_leech_nest":"蛭"}.get(sid,"种")
			write(glyph,p.x,p.y+10,26,H if equipped else GOLD,1,true)
		var title_color=H if equipped else INK
		var body_color=P if equipped else NOTE
		write(sdef.name,930,y+32,21,title_color)
		var slbl="骨 骸" if sdef.slot=="frame" else ("表 皮" if sdef.slot=="dermal" else "腺 体")
		write(slbl,1342,y+32,15,GOLD if equipped else NOTE,2)
		var desc=str(sdef.desc)
		var split_at=desc.rfind(" · ")
		if split_at>0:
			write(desc.left(split_at),930,y+58,15,body_color,0,false,420)
			write(desc.substr(split_at+3),930,y+82,15,body_color,0,false,420)
		else:
			write(desc,930,y+64,15,body_color,0,false,420)
		if unlocked:
			var hover=Rect2(1372,y+28,126,42).has_point(mouse)
			action("seed_"+sid,1372,y+28,126,42,("卸下" if hover else "已植入") if equipped else "植入",equipped,17)
		else:
			write("尚未解锁",1437,y+40,16,SEAL,1)
			var hint=str(sdef.unlock_hint).trim_suffix("自动解锁")
			write(hint,1437,y+68,14,NOTE,1,false,155)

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
		var sel=selected()
		var sp_part=int(sel.get("part",-1))
		var sp_slot=LabStore.SLOT_OF[sp_part] if sp_part>=0 else -1
		var sp_tier=int(lab.data.sockets[sp_slot]) if sp_slot>=0 else 0
		var opts=LabStore.BRANCH3.get(sp_part,[])
		var opts5=LabStore.BRANCH5.get(sp_part,[])
		if not opts.is_empty() and sp_tier>=3:
			write(LabStore.NAMES[sp_part]+"   ·   +3 分支"+("  /  +5 分支" if sp_tier>=5 and not opts5.is_empty() else ""),1174,252,21,SEAL,1)
			for i in opts.size():
				action("branch_"+opts[i][0],831+i*350,264,337,39,opts[i][1],opts[i][0]==sel.choices.get("3",opts[0][0]),17)
			if sp_tier>=5 and not opts5.is_empty():
				for i in opts5.size():
					action("branch5_"+opts5[i][0],831+i*350,308,337,39,"+5 "+opts5[i][1],opts5[i][0]==sel.choices.get("5",opts5[0][0]),15)
		else:write("在仓库选中已达 +3 的钻臂或锯盾，可在此调整分支。",1174,285,20,NOTE,1)
	rule(353)
	var dots=maxi(3,lab.tier_cap())
	for s in 6:
		var y=368+s*60
		var tier=int(lab.data.sockets[s])
		write("%s   +%d"%[LabStore.SLOTS[s],tier],839,y+33,21)
		var step_x=17 if dots>8 else (21 if dots>5 else (28 if dots>3 else 33))
		for j in dots:
			disk(Vector2(952+j*step_x,y+25),7 if dots>5 else (10 if dots>3 else 11),NOTE)
			disk(Vector2(952+j*step_x,y+25),5 if dots>5 else (7 if dots>3 else 8),TEAL if j<tier else Color("f6d196"))
		write("已投入 %d"%lab.data.spent[s],1145 if dots>5 else (1128 if dots>3 else 1107),y+32,17,NOTE)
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
		rule(y+178)
	write("首次克隆免费，之后每次消耗 10 营养液。",1174,658,16,NOTE,1)
	if bool(lab.data.get("endless_unlocked",false)):
		var active_c=lab.contract_active()
		write("无尽追猎契约 · 25 营养液（击败精英或首领必出目标）",840,686,17,SEAL,0,true)
		if active_c:
			var hc:Dictionary=lab.data.hunt_contract
			var r_lbl=" · "+str(LabStore.RELIC_POWERS[str(hc.relic)][0]) if str(hc.get("relic",""))!="" else ""
			write("当前契约：%s · %s%s"%[LabStore.NAMES[int(hc.part)],str(LabStore.FACTION_VARIANTS[str(hc.faction)][0]),r_lbl],840,722,19,TEAL)
			action("contract_clear",1330,694,176,44,"取消契约",false,17)
		else:
			action("contract_part",840,694,170,42,"器官："+LabStore.NAMES[contract_part].substr(0,4),false,16)
			action("contract_faction",1018,694,160,42,"变体："+str(LabStore.FACTION_VARIANTS[contract_faction][0]).substr(0,4),false,16)
			action("contract_relic",1186,694,168,42,"威能："+(str(LabStore.RELIC_POWERS[contract_relic][0]).substr(0,4) if contract_relic!="" else "无"),false,16)
			action("contract_sign",1362,694,144,42,"签发 · 25",int(lab.data.nutrition)>=LabStore.CONTRACT_COST,17)
	else:
		write("克隆只获得基础件；通关造物主心室后开放「无尽追猎契约」。",1174,712,18,NOTE,1)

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

func _work_render_data(index:int)->Dictionary:
	if index>=lab.data.gallery.size() or lab.data.gallery[index]==null:return {}
	var body=lab.data.gallery[index]
	var w_parts=[-1,-1,4,6,7,-1]
	var w_fx={}
	for s in 6:
		var ref=str(body.slots.get(str(s),""))
		if ref!="":
			var o=lab.organ(int(ref))
			if not o.is_empty():
				w_parts[s]=int(o.part)
				var fx=lab.organ_effects(o,s)
				if body.settings.has(ref):
					var ch=body.settings[ref][0]
					if ch.has("3"):fx["branch"]=str(ch["3"])
					if ch.has("5"):fx["branch5"]=str(ch["5"])
					fx["instinct"]=str(body.settings[ref][1])
				w_fx[s]=fx
	var w_seeds=body.get("gene_seeds",{"frame":"","dermal":"","gland":""})
	return {"parts":w_parts,"effects":w_fx,"gene_seeds":w_seeds}

func _draw_vessel(cx,y,w,h,active,empty):
	glow(Vector2(cx,y+h*.975),w*.78,Color("090806df"),.14)
	if active:glow(Vector2(cx,y+h*.5),w*.88,Color("ffca6d77"),1.85)
	var tint=Color("809a9c") if empty else Color.WHITE
	if vessel:
		draw_texture_rect_region(vessel,Rect2(cx-w*.5,y,w,h),Rect2(64,0,667,1983),tint)
	if not empty:
		glow(Vector2(cx,y+h*.074),w*.17,Color("7bfff4",.45+.18*sin(time*2)))
		glow(Vector2(cx,y+h*.84),w*.46,Color("51fae94e"),.26)

func _glass_light(cx,y,w,h,idx):
	# 水中折光叠在角色上方，气泡避开人脸。
	var left=cx-w*.427
	var right=cx+w*.427
	var top=y+h*.124
	var bottom=y+h*.862
	var sheen=Color("9dffea",.17+.035*sin(time*1.6+idx))
	var deep=Color("17adae12")
	draw_polygon(PackedVector2Array([Vector2(left,top),Vector2(right,top),Vector2(right,bottom),Vector2(left,bottom)]),PackedColorArray([sheen,deep,sheen,deep]))
	for b in 12:
		var u=fposmod(time*(.095+.024*(b%3))+b*.21+idx*.17,1.0)
		var offset=(.24+.12*sin(b*13.1+time*.8+idx))*(1 if b%2 else -1)
		var p=Vector2(cx+w*offset,lerpf(bottom,top,u))
		var r=w*(.005+.004*(b%3))
		var alpha=sin(PI*u)*.64
		ring(p,r,Color("aafaea",alpha),.8)
		disk(p-Vector2(.35,.42)*r,.38*r,Color(1,1,1,alpha))

func _draw_glass_tank(cx,y,w,h,idx,full):
	var work=_work_render_data(idx)
	var empty=work.is_empty()
	var selected=full and gallery_focus==idx
	var box=Rect2(cx-w*.5,y,w,h)
	var focus=selected or (full and box.has_point(mouse))
	_draw_vessel(cx,y,w,h,focus,empty)
	if not empty:
		var feet=Vector2(cx+w*.015,y+h*((.777 if full else .722)+.012*sin(time*1.5+idx*1.1)))
		var pose={"gene_seeds":work.gene_seeds}
		var zoom=minf(w*.00192,h*.00112)
		diver.draw(self,work.parts,feet,zoom,time+idx*.7,Vector2(cx+w*.5,y+h*.4),pose,work.effects)
		_glass_light(cx,y,w,h,idx)
	elif full:
		write("空  舱",cx,y+h*.5,22,Color("c2ddd5"),1,true)
	else:
		write("0%d"%(idx+1),cx,y+h*.5,15,Color("b3e3dbbb"),1)
	if not full:return
	buttons["gpick"+str(idx)]=box
	var base=y+h+10
	_plaque(cx-120,base,240,142,focus)
	var frame="基础骨骸"
	var dermal="原生表皮"
	if not empty:
		var seeds=work.gene_seeds
		frame=LabStore.GENE_SEEDS.get(seeds.get("frame",""),{}).get("short",frame)
		dermal=LabStore.GENE_SEEDS.get(seeds.get("dermal",""),{}).get("short",dermal)
	write("0%d  /  "%(idx+1)+(frame if not empty else "待收藏"),cx,base+29,20,H if focus else P,1)
	if not empty:
		write(dermal,cx,base+52,15,Color("8fe3cb"),1)
		var organs=lab.work_label(idx).substr(7)
		if font.get_string_size(organs,HORIZONTAL_ALIGNMENT_LEFT,-1,14).x>208:
			organs=organs.left(13)+"…"
		write(organs,cx,base+76,15,P,1,false,208)
		action("wear"+str(idx),cx-109,base+88,68,40,"载入",false,16)
		action("savework"+str(idx),cx-34,base+88,68,40,"确认" if overwrite==idx else "更新",overwrite==idx,16)
		action("weargo"+str(idx),cx+41,base+88,68,40,"出战",true,16)
	else:
		write("保留当前器官与基因",cx,base+64,16,Color("b8d2c8"),1)
		action("savework"+str(idx),cx-106,base+88,212,40,"收藏当前身体",false,16)

func draw_gallery_full():
	_load_hub_art()
	if conservatory:draw_texture_rect(conservatory,Rect2(-540,0,2700,900),false,Color("5b7777"))
	rect(0,0,1600,900,Color("051c22a5"))
	glow(Vector2(800,310),1080,Color("32897d57"),.51)
	_plaque(26,18,1548,75)
	write("六 席 玻 璃 展 馆",56,67,32,H,0,true)
	var occupied=lab.data.gallery.filter(func(body):return body!=null).size()
	write("收藏  %02d / 06"%occupied,384,63,19,P)
	action("tab_hub",1030,31,148,46,"← 基地长廊",false,18)
	action("tab_bag",1188,31,132,46,"手术台",false,18)
	action("tab_seeds",1330,31,124,46,"基因手术",false,18)
	action("home",1464,31,88,46,"主界面",false,17)
	for i in 6:
		_draw_glass_tank(165+i*254,110,248,552,i,true)
	var hint="载入可切换配装，更新可将当前身体保存到该舱。"
	txt(notice.get_slice("\n",0) if notice!="" else hint,800,861,18,H if notice!="" else P,1)

func _draw_hub_top_bar():
	_plaque(20,16,1560,68)
	write("圣 骸 温 室 基 地",44,61,28,H,0,true)
	action("hubgo_gallery",340,28,162,44,"六席玻璃展馆",false,18)
	action("hubgo_bench",512,28,154,44,"手术改造台",false,18)
	action("tab_seeds",676,28,136,44,"基因手术",false,18)
	action("hubgo_culture",822,28,154,44,"培养与杂交",false,18)
	action("tab_hunt",986,28,132,44,"追猎 · 克隆",false,18)
	action("try",1128,28,124,44,"自由试穿",false,18)
	action("hubgo_shaft",1262,28,176,44,"深潜升降井 · 出战",true,18)
	action("home",1448,28,112,44,"主界面",false,17)

func draw_hub():
	_load_hub_art()
	var ox=-hub_cam_x
	# 背景移动 1100 像素，设施随地面移动 2000 像素。
	if conservatory:
		draw_texture_rect(conservatory,Rect2(ox*.55,0,2700,900),false,Color("e7edeb"))
	var shade=Color("0b1a2473")
	var clear=Color("0b1a2400")
	draw_polygon(PackedVector2Array([Vector2.ZERO,Vector2(1600,0),Vector2(1600,900),Vector2(0,900)]),PackedColorArray([clear,clear,shade,shade]))
	for i in 6:
		var tx=ox+155+i*130
		if tx>-80 and tx<1680:_draw_glass_tank(tx,343,131,346,i,false)
	var bx=ox+1380
	if stations and bx>-270 and bx<1870:
		glow(Vector2(bx,686),330,Color("1a0f0adf"),.14)
		draw_texture_rect_region(stations,Rect2(bx-235,281,470,409),Rect2(0,192,962,832))
		glow(Vector2(bx-85,372),89,Color("ffdb7580"),.64)
	var cx=ox+2280
	if cx>-250 and cx<1850:
		var curs=lab.active_cultures()
		for k in 2:
			var vx=cx-107+k*214
			_draw_vessel(vx,241,199,447,k<curs.size(),k>=curs.size())
			if k<curs.size():
				var c=curs[k]
				OrganDraw.draw_organ(self,c.appearance,Vector2(vx,445+sin(time+k)*6),.5,0.0,time+k,.35)
				_glass_light(vx,241,199,447,k)
				txt("%d / %d"%[int(c.progress),int(c.target)],vx,585,18,H,1)
			else:
				write("空闲培养舱 %d"%(k+1),vx,461,16,P,1)
	var sx=ox+3140
	if stations and sx>-200 and sx<1800:
		glow(Vector2(sx,683),210,Color("0a0907df"),.18)
		draw_texture_rect_region(stations,Rect2(sx-136,171,272,522),Rect2(1002,0,534,1024))
		glow(Vector2(sx,391),116,Color("72ffe9",.28+.12*sin(time*2)))
	for i in 44:
		var p=Vector2(fposmod(ox*.74+i*137+sin(time+i)*14,1660)-30,730-fposmod(i*121+time*(9+i%17),644))
		glow(p,8+i%5,Color(1,.78,.32,.43))
		disk(p,1.6,Color(H,.8))
	var hero_screen_x=ox+hub_x
	var hero_pose={"mirror":hub_facing<0,"walk":hub_stride,"walk_phase":hub_walk_phase,"gene_seeds":lab.data.get("gene_seeds",{}),"pustules":4}
	glow(Vector2(hero_screen_x,753),220,Color("20140dcc"),.16)
	glow(Vector2(hero_screen_x,525),245,Color("09232580"),1.25)
	diver.draw(self,lab.preset_parts(),Vector2(hero_screen_x,752),.75,time,Vector2(hero_screen_x+hub_facing*220,540),hero_pose,lab.combat_effects())
	var near=_nearest_hub_zone()
	for z in HUB_ZONES:
		var zx=ox+float(z.x)
		if zx<-180 or zx>1780:continue
		var is_near=near.get("id","")==z.id
		_plaque(zx-177,124,354,78,is_near)
		write(z.name,zx,157,23,H if is_near else P,1)
		write(z.sub,zx,184,15,Color("c1ddd1"),1,false,319)
		if is_near:
			action(z.action,zx-98,210,196,39,"E  ·  进入设施",true,17)
		else:
			buttons["sign_"+z.id]=Rect2(zx-177,124,354,78)
	_plaque(24,820,1552,60)
	write("A / D  或点击地面移动      ·      E  进入设施      ·      点击顶部菜单可直接前往",55,857,18,P)
	write("营养液  %d     ·     %s"%[lab.data.nutrition,{"reef":"Ⅰ 泄压肉渠","bell":"Ⅱ 骨钟工坊","furnace":"Ⅲ 炼血熔炉","spire":"Ⅳ 灵视菌塔","chamber":"Ⅴ 造物主心室","endless":"∞ 无尽深渊"}.get(str(lab.data.get("dive_zone","reef")),"Ⅰ 泄压肉渠")],1546,857,18,GOLD,2)
	_draw_hub_top_bar()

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
	var curs=lab.active_cultures()
	var max_slots=lab.culture_slots()
	if not curs.is_empty():
		var w_each=670 if curs.size()==1 and max_slots==1 else 328
		for ci in curs.size():
			var cur=curs[ci]
			var crec=OrganGen.recipe(str(cur.recipe_id))
			var cx=836+ci*342
			cut(cx,560,w_each,84,Color("102e28f2"),GOLD,8)
			write("舱%d · %s %d/%d"%[ci+1,crec.name,int(cur.progress),int(cur.target)],cx+16,594,17 if w_each<400 else 19,GOLD,0,false,w_each-30)
			var pct=clampf(float(cur.progress)/maxf(1.0,float(cur.target)),0.0,1.0)
			rect(cx+16,612,w_each-32,14,Color("0a1916"))
			rect(cx+16,612,(w_each-32)*pct,14,Color("5ec4aa"))
		if curs.size()<max_slots:
			var cost=lab.culture_cost()
			action("cstart",836+342,568,328,68,"开启 2 号舱（%d 营养液）"%cost,true,18)
	else:
		var cost=lab.culture_cost()
		var btn_txt="开始教学培养（免费 · 70 进度）" if cost==0 else "开始培养（营养液 %d · 240 进度 · %d/%d 舱）"%[cost,curs.size(),max_slots]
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
	if tab=="hub":
		draw_hub()
		return
	if tab=="gallery":
		draw_gallery_full()
		return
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
		"seeds":draw_seeds()
	rule(741)
	var msg=notice if notice!="" else "数字键 1 – 5 切换手札    ·    Esc 返回司闸官"
	if tab=="seeds" and notice=="":msg="基因随收藏独立保存    ·    Esc 返回基地长廊"
	if tab=="hybrid" and notice=="":msg="正式融合将在骨钟工坊后开放。登记与获得实物分别结算。" 
	if tab=="try":msg="Esc 退出试穿。正式换装请在仓库选择已获得的器官。"
	var lines=msg.split("\n",false)
	while lines.size()>3:
		lines[0]+="    "+lines[1]
		lines.remove_at(1)
	for i in lines.size():
		write(lines[i],831,769+24*i,18,SEAL if notice!="" else NOTE,0,false,686)
