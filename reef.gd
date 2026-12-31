extends "res://engine_room.gd"
const Run=preload("res://reef_run.gd")
const Fight=preload("res://reef_fight.gd")
const RibbonDraw=preload("res://ribbon_draw.gd")
const EnemyDraw=preload("res://enemy_draw.gd")
const PartVfx=preload("res://part_vfx.gd")
const LootUi=preload("res://loot_ui.gd")
const WARD_EDGE_SHADER=preload("res://shaders/ward_edge.gdshader")
var ward_edge: ColorRect
const DepthStage=preload("res://depth_stage.gd")
var landscape:=DepthStage.new()
const ZONE_BG_GRADES={
	"reef":{"exposure":0.62,"shadow_lift":0.02,"contrast":1.04,"saturation":0.78,"haze_color":Vector3(0.09,0.19,0.20),"haze_strength":0.20,"vignette":0.30,"top_hud_dim":0.28},
	"bell":{"exposure":1.18,"shadow_lift":0.16,"contrast":1.02,"saturation":1.12,"haze_color":Vector3(0.13,0.16,0.17),"haze_strength":0.14,"vignette":0.24,"top_hud_dim":0.22},
	"furnace":{"exposure":1.28,"shadow_lift":0.24,"contrast":0.94,"saturation":0.72,"haze_color":Vector3(0.20,0.11,0.12),"haze_strength":0.18,"vignette":0.22,"top_hud_dim":0.20},
	"spire":{"exposure":1.04,"shadow_lift":0.14,"contrast":0.96,"saturation":0.76,"haze_color":Vector3(0.10,0.18,0.22),"haze_strength":0.16,"vignette":0.24,"top_hud_dim":0.22},
	"chamber":{"exposure":1.18,"shadow_lift":0.20,"contrast":0.95,"saturation":0.86,"haze_color":Vector3(0.11,0.14,0.21),"haze_strength":0.15,"vignette":0.24,"top_hud_dim":0.22},
	"endless":{"exposure":1.30,"shadow_lift":0.24,"contrast":0.98,"saturation":0.92,"haze_color":Vector3(0.12,0.14,0.21),"haze_strength":0.16,"vignette":0.22,"top_hud_dim":0.20},
}
var enemy_draw:=EnemyDraw.new()
var bg_layer:Sprite2D=null
var bg_mat:ShaderMaterial=null
const INK_LINE=Color("241318")
const TRIALS=["血镰螺旋钻","换壳闸盾","雾囊跳足"]
const TRACK={"A":Vector2(155,345),"B":Vector2(397,240),"C":Vector2(397,450),"D":Vector2(640,345),"E":Vector2(876,240),"F":Vector2(876,450),"G":Vector2(1120,345),"H":Vector2(1405,345)}
const ENEMY_BODY=[
	Rect2(23,57,301,302),
	Rect2(345,139,318,207),
	Rect2(682,95,315,263),
	Rect2(1034,44,288,309),
]
const ENEMY_LIMB=[
	Rect2(29,453,286,256),
	Rect2(352,471,306,195),
	Rect2(711,454,260,240),
	Rect2(1071,433,221,282),
]
const WARDEN_BODY=Rect2(784,0,752,511)
const WARDEN_DRILL=Rect2(0,600,766,302)
const WARDEN_SHIELD=Rect2(898,515,510,494)
const OVERSEER_BODY=Rect2(103,30,593,706)
const OVERSEER_HAMMER=Rect2(717,65,548,281)
const OVERSEER_PLATE=Rect2(857,378,282,334)
var store=Lab.new(Lab.SAVE,lab_persist())
var journey
var trip
var page=""
var elapsed=0.0
var demo=-1
var chain=0
var timeout=-1.0
var log_offset=0
var locked=false
var back_page=""
var replace_pick=""
var active_ending=""
var pending_settle_retry:=false
var pending_settle_retreat:=false
const SOVEREIGN_FEET=Vector2(1138,672)
const SOVEREIGN_SCALE=0.92
var curtain
var bell_bg:Texture2D
var enemy_tex:Texture2D
var boss_tex:Texture2D
var overseer_tex:Texture2D
var dispatch=""
var current_speed=0.6
var enemy_flash=[0.0,0.0,0.0,0.0,0.0,0.0]
const Moments=preload("res://combat_moments.gd")
var moments=Moments.new()
var stolen_mount:Dictionary={}
const EnemyFall=preload("res://enemy_fall.gd")
var remains:Array=[]
var flinches:Dictionary={}
var hitstop=0.0
# 前后排各有三个独立名牌位，召唤溢出时借用另一排的空位。
const FRONT_X=[[1120],[945,1330],[845,1135,1425]]
const BACK_X=[[1305],[1010,1310],[880,1155,1430]]
var overhead_positions={}
var angel_joints={}
var stolen_arm=preload("res://diver.gd").new()
var reclaim_progress=0.0
var hover_enemy=-1
var formation_slots=[]
var formation_wave=-1
var fx_particles=[]
var flying_limbs=[]
var unit_last_pos:={}
var loot_anim:Array=[]
var loot_anim_active:=false
var loot_anim_t:=0.0
var loot_anim_end:=0.0
var bag_pulse:=0.0
var bag_pulse_col:=Color("f4ca72")
var recent_loot_glow:=false
const ReportUI=preload("res://battle_report.gd")
var review_open:=false
var inspect_drawer:=""
var drawer_loot_page:=0
var drawer_auto_paused:=false
var drawer_buttons:={}

func _ready():
	setup_stage()
	store.load_save()
	journey=Run.new(store)
	trip=journey.r
	demo=int(get_tree().get_meta("reef_demo",-1))
	get_tree().remove_meta("reef_demo")
	curtain=_load_tex("res://art/gate/canal.png")
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	enemy_tex=_load_tex("res://art/reef/enemies.png")
	boss_tex=_load_tex("res://art/gate/parts.png")
	bell_bg=_load_tex("res://art/bell/workshop_bg.png")
	overseer_tex=_load_tex("res://art/bell/overseer.png")
	if demo>=0:
		trip=trip.duplicate(true)
		trip.room="H"
		fight()
	elif trip.phase=="fight":fight()
	else:show_page(trip.phase)

func _clear_remains():
	for body in remains:
		body.hide()
		body.queue_free()
	remains.clear()
	flinches.clear()

func show_page(key):
	review_open=false
	if key!="fight":_clear_remains()
	if key=="bell" and journey.zone_id()=="chamber" and bool(trip.get("ending_pending",false)):
		key="ending_choice"
	page=key
	log_offset=0
	elapsed=0
	timeout=-1
	buttons.clear()
	paused=false
	if key in ["D","G","H"]:timeout=1.65
	if key in ["fork","rest"] and trip.route>0:timeout=3
	if key=="bell" and chain>0:
		trip.stop=journey.chain_stop_reason(chain)
		if trip.stop=="":timeout=5
		else:chain=0
	_set_bgm_pause_duck(false)
	_sync_bgm()
	queue_redraw()

func _sync_bgm():
	if page in ["ending_choice","ending_epilogue"]:
		_play_bgm("ending",1.2,-7.5)
	elif page=="fight":
		if d!=null and d.room=="H":
			_play_bgm("boss",0.7,-6.5)
		else:
			var zid:String=str(d.zone if d!=null else trip.get("zone","reef"))
			_play_bgm(zid,0.85,-7.0)
	elif page=="lost":
		_play_bgm("menu",1.2,-10.0)
	else:
		_play_bgm("lab",0.9,-9.0)

func enter_room(key):
	if not journey.start_room(key):
		queue_redraw()
		return
	fight()

func _load_tex(p:String)->Texture2D:
	if not FileAccess.file_exists(p):return null
	var img=Image.new()
	if img.load_png_from_buffer(FileAccess.get_file_as_bytes(p))!=OK:return null
	# 齿轮孔和导管内侧保留了图集的白色底。仅在这些区域做透明度过渡。
	var holes=[]
	if p=="res://art/bell/overseer.png":
		holes=[Rect2i(395,58,190,221),Rect2i(490,263,127,136)]
	if not holes.is_empty() and img.get_format()==Image.FORMAT_RGBA8:
		var pixels=img.get_data()
		for region in holes:
			for y in range(region.position.y,region.end.y):
				var start=(y*img.get_width()+region.position.x)*4
				for i in range(start,start+region.size.x*4,4):
					var white=mini(pixels[i],mini(pixels[i+1],pixels[i+2]))
					if white>215:pixels[i+3]=mini(pixels[i+3],maxi(0,252-white)*7)
		img.set_data(img.get_width(),img.get_height(),false,Image.FORMAT_RGBA8,pixels)
		img.fix_alpha_edges()
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)

func _spawn_burst(pos:Vector2,color:Color,count:=10,speed:=260.0,is_ui:=false):
	if not is_ui:
		if not debris_on:return
		if color in [ROSE,BLOOD,R]:
			if blood_level<=0:return
			if blood_level==1:count=maxi(2,int(count/3))
	for _k in count:
		var ang=randf()*TAU
		var spd=randf_range(speed*.35,speed)
		fx_particles.append({"p":pos,"v":Vector2.from_angle(ang)*spd+Vector2(0,-60),"c":color,"r":randf_range(2.5,6.2),"life":randf_range(.28,.62),"max":.62})

func fight():
	pending_settle_retry=false
	pending_settle_retreat=false
	_clear_remains()
	formation_slots.clear()
	angel_joints.clear()
	parts=store.circuit_parts()
	loadout=store.combat_effects()
	enemy_flash=[0.0,0.0,0.0,0.0,0.0,0.0]
	hitstop=0.0
	moments=Moments.new()
	stolen_mount.clear()
	fx_particles.clear()
	flying_limbs.clear()
	unit_last_pos.clear()
	loot_anim.clear()
	loot_anim_active=false
	loot_anim_t=0.0
	loot_anim_end=0.0
	recent_loot_glow=false
	inspect_drawer=""
	drawer_auto_paused=false
	drawer_buttons.clear()
	if demo>=0:
		parts=Circuit.FIRE.duplicate()
		if demo==2:parts[5]=9
		loadout={}
	lab_applied=true
	reset()
	d=Fight.new(parts,true,true,50 if parts[0]==0 else 0,0,true,loadout,store.data.get("gene_seeds",{}),str(store.data.get("heart","heart_embryo")))
	d.auto_policy=store.data.get("auto_policy",{}).duplicate(true)
	d.custom_links=store.custom_link()
	if demo<0:d.review=Fight.BattleReport.new()
	d.enter(trip)
	if d.room=="G" and trip.goal==3:d.focus=1
	if d.room=="X":
		dispatch="章节裂隙 · "+str(Fight.CHAPTER_NAMES.get(d.zone,"异界"))+"双波 · 禁忌畸变液 ×1 与跨章变体"
	elif d.zone=="bell":
		dispatch={"A":"肋骨钟摆每 5 秒给机巧 -1.0s","B":"齿轮盾卫护后排 · 优先破盾","C":"撞锤与腐翼夹击 · 抢拆后排","D":"发条预压 · 机巧减半冷却" if trip.path=="B" else "骨片割裂 · 敌方开场流血","F":"共振腔 · 额外猎获","G":"先拆调律钟芯断加速","H":"拆钟槌停震荡 · 拆胸甲留槌白嫖加速"}.get(d.room,"")
	elif d.zone=="furnace":
		dispatch={"A":"沸血地池每 6 秒脉动 · 放压可引爆地池","B":"沸血猎犬与哨兵齐冲 · 优先拆后排","C":"蛛皇母机产卵 · 拆血电断弧","D":"血池预热 · 狂怒加速" if trip.path=="B" else "异端熔渣 · 敌方开场灼烧","F":"二连波 · 连续清理血池伏兵","G":"二连波精英 · 拆血泵司祭断修复","H":"泵房圣母 · 断肢长出再生芽，灼烧/放压焦封或孢蚀抑长"}.get(d.room,"")
	elif d.zone=="spire":
		dispatch={"A":"孢雾神经潮汐每 5.5 秒脉动 · 破拆可逆转潮汐清孢蚀","B":"白骨圣廊 · 优先破拆盾甲与骨祭","C":"深海菌池 · 警惕电母延迟冷却","D":"神经汇井 · 圣膏与麻痹联动","F":"二连波菌庭 · 连续清理异化特性敌群","G":"二连波精英 · 先拆神经菌母断腐雾","H":"盲眼司祭 · 千眼审判与灵视菌芽，灼烧/麻痹/孢蚀抑长"}.get(d.room,"")
	elif d.zone=="chamber":
		dispatch={"A":"黄金齿廊前厅 · 钟摆与神经潮汐交替脉动","B":"裂变天使双连刃 · 优先破拆黄金枢轮","C":"圣骸拟态体 · 警惕脆化与腐雾","D":"心室汇轴 · 准备迎接三阶段造物主","F":"二连波拟态庭 · 连续清理三阶特性敌群","G":"造躯圣坛 · 击败律法执行官，夺取精英战利品","H":"半苏醒造物主 · 自断换装 → 反向嫁接 → 信号倒灌"}.get(d.room,"")
	elif d.zone=="endless":
		dispatch={"A":"无尽深渊第 %d 层 · 回响「%s」"%[d.run_depth,Fight.echo_names(d.echo_modes)],"B":"变体猎场 · 全员三阶特性词条","C":"异端裂隙 · 高压多技能编队","D":"回响汇井 · 准备面对契约精英","F":"双波深渊 · 连续清理强敌","G":"契约精英 · 击败即可兑现追猎契约" if store.contract_active() else "深渊精英 · 击败守卫，夺取战利品","H":"深渊主宰 · 突破第 %d 层最高记录"%d.run_depth}[d.room]
	else:
		dispatch={"A":"破拆螳臂 · 可借逆斩","B":"蟹壳保护后排 · 优先破甲","C":"毒蟾藏在后排 · 拆囊抑毒","D":"护膜护送" if trip.path=="B" else "毒液侵蚀","F":"蜕壳巢 · 额外猎获","G":"拆腺阻止修复","H":"拆钻反打 · 拆盾得护膜"}[d.room]
	d.assisted=automatic
	d.sample=demo
	if demo>=0:
		d.targets[0].hp=100000
		d.targets[0].maximum=100000
		d.next_hit=490
		d.targets[0].shell=100000
		d.toughness[0]=100000
	d.pulse.connect(receive)
	d.culture_effect.connect(receive_culture)
	d.combat_moment.connect(_on_moment)
	d.vfx_pulse.connect(receive_vfx)
	show_page("fight")

func damage_offset(target,index):
	if d.room=="H" and target==0:return Vector2(207+32*index,-58-46*index)
	# 同一敌人的连击在两侧轮换，第三段与首段错开高度，避开脸和名牌。
	var sign_x:float=-1.0 if point(target).x>1370 else 1.0
	return Vector2(sign_x*[89,-89,102][index], [26,22,48][index])

func _on_moment(key:String,idx:int,part:int):
	if key=="interrupt":
		moments.mark(key,idx,point(idx))
		sound.play_at("interrupt",point(idx).x,-5.0,1.0,2)
		return
	var origin:Vector2=point(idx)
	if key in ["borrow","perfect"]:
		if d.room=="H" and idx==0 and not d.active(0):return
		origin=moments.wounds.get(idx,origin)
	else:origin+=Vector2(0,-55)
	var title:String=d.limb_name(part) if part>=0 else d.species_name(d.creatures[0])
	if not moments.start(key,title,origin):return
	match moments.kind:
		"borrow":
			sound.play("attach",-6.0,1.05,-0.35,2)
		"perfect":
			sound.play("reclaim",-4.0,1.18,-0.2,2)
			hitstop=maxf(hitstop,0.055)
		"counter":
			sound.play_at("reverse",origin.x,-6.0,0.95,2)
			hitstop=maxf(hitstop,0.05)
		"finish","reversal":
			var special=key=="reversal"
			hitstop=maxf(hitstop,0.105 if special else 0.075)
			shake=maxf(shake,15.0 if special else 10.0)
			sound.play_at("boss_phase",origin.x,-5.0,0.79 if special else 0.93,2)
			if special:sound.play("reclaim",-4.0,0.85,-0.22,2)

func _fall_enemy(idx:int):
	if (d.room=="H" and idx==0) or d.creatures[idx] not in [0,1,2,3]:return
	var u:Dictionary=d.targets[idx]
	if u.hp>0 or u.get("swallowed",false):return
	for body in remains:
		if is_same(body.unit,u) or (u.get("uid","")!="" and body.unit.get("uid","")==u.uid):return
	if remains.size()>=6:
		var oldest=remains.pop_front()
		oldest.hide()
		oldest.queue_free()
	var body=EnemyFall.new()
	body.setup(self,idx)
	add_child(body)
	remains.append(body)

func _flinch(idx:int)->float:
	var f:Dictionary=flinches.get(idx,{})
	if f.is_empty() or not is_same(f.unit,d.targets[idx]):return 0.0
	return f.strength*sin(PI*minf(1.0,f.age/0.17))

func receive(kind,src,dst,value,label):
	if kind=="damage" and src>=0 and value>0 and d.active(dst):
		var f:Dictionary=flinches.get(dst,{})
		if f.is_empty() or not is_same(f.unit,d.targets[dst]) or f.age>=0.23:
			var strength=clampf(float(value)/maxf(1,d.targets[dst].maximum)*4.0,0.2,1.0)
			flinches[dst]={"unit":d.targets[dst],"age":0.0,"strength":strength}
	if kind=="interrupt":moments.mark(kind,dst,point(dst))
	if kind in ["reverse_surge","creator_swap","reverse_graft","hijack","graft_backfire","graft_strike","reclaim","boss_locked"]:
		if kind=="reclaim":reclaim_progress=smoothstep(0,.54,ago("reverse_graft"))
		events[kind]=time
		if kind in ["creator_swap","reverse_surge","boss_locked"]:
			sound.play_at("boss_phase",1120.0,-3.0,1.0,2)
		elif kind in ["reverse_graft","hijack","graft_backfire"]:
			sound.play("hijack",-3.0,1.0,0.0,2)
		elif kind in ["reclaim","graft_strike"]:
			sound.play_at("reclaim",HERO.x,-3.5,1.05,2)
	if kind=="interrupt" and label=="截断第二拨幼虫":callout(label,4)
	if kind=="windup":
		var tr=d.warning_tier(dst) if (d!=null and dst>=0) else "boss"
		var hi_b=d!=null and d.has_boss_windup()
		var hi_e=d!=null and d.has_elite_windup()
		var wx:float=_safe_target_x(dst) if dst>=0 else 1160.0
		if tr=="boss":
			sound.play_at("reverse",wx,-4.0,0.85,2)
		elif tr=="elite":
			sound.play_at("pin",wx,-11.0 if hi_b else -6.0,1.0,1)
		else:
			sound.play_at("click",wx,-18.0 if (hi_b or hi_e) else -11.0,1.1,0)
		return
	if kind=="bell":
		callout(label,3)
		sound.play("bell",-8.0,1.0,0.0,1)
		_spawn_burst(Vector2(648,316),H,14,260.0)
		return
	if kind=="graft":
		callout(label,5)
		if src<0:sound.play("attach",-5.0,1.05,-0.35,2)
		return
	if kind in ["limb_break","creator_shed"]:
		var sp:int=d.creatures[dst]
		var limbs:Array=d.targets[dst].get("limbs",[])
		var lp:String=label
		if lp=="":
			var best_tick:=-999999
			for l in limbs:
				if bool(l.get("broken",false)) and int(l.get("broken_tick",-1))>=best_tick:
					best_tick=int(l.get("broken_tick",-1))
					lp=str(l.get("limb_part",""))
			if lp=="" and not limbs.is_empty():
				lp=str(limbs[0].get("limb_part",""))
		var origin:Vector2=point(dst)
		if d.room=="H" and dst==0 and d.boss_variant!="" and value in [4,5]:
			lp="variant:%s:%d"%[d.boss_variant,value]
			origin=variant_boss_joint(value)
		elif d.zone in ["reef","bell"] and d.room=="H" and dst==0 and value in [4,5]:
			var pose:=machine_pose(d.zone=="bell")
			origin=pose.aim if value==4 else pose.plate
		elif d.zone=="spire" and d.room=="H" and dst==0 and value in [4,5]:
			lp="spire:%d"%value
			origin=spire_joint(value)
		elif d.zone=="furnace" and d.room=="H" and dst==0 and value in [4,5]:
			lp="furnace:%d"%value
			origin=matron_joint(value)
		elif d.zone=="chamber" and d.room=="H" and dst==0 and value in [4,5]:
			lp="chamber:5" if value==5 else "chamber:"+d.boss_swap_kind
			origin=creator_joint(value)
		elif d.zone=="endless" and d.room=="H" and dst==0 and value in [4,5]:
			lp="endless:%d"%value
			# 飞出贴图绕自身中心旋转，与巨臂选中框共用中心点。
			origin=sovereign_joint(value,true)
		var fly_zone:String=d.zone
		if d.room!="H" or dst!=0:
			var sc:float=0.78 if d.room=="H" else (0.72 if _row_slot(dst)[0]==1 else 0.90)*(0.88 if d.targets.size()>=4 else 1.0)
			if d.zone=="endless" and dst>=0 and dst<d.targets.size():
				var vz:String=str(d.targets[dst].get("visual_zone",""))
				if vz!="":fly_zone=vz
			var spec:Dictionary=EnemyDraw.CHASSIS_SPECS[EnemyDraw.chassis_id_for(fly_zone,sp)]
			if fly_zone=="chamber" and sp==0:
				origin=angel_joints.get(dst,origin+EnemyDraw.ANGEL_HINGE*sc)
			elif fly_zone=="furnace" and sp==1 and lp=="shoulder_jaw":
				origin=origin+Vector2(54.0,-38.0)*sc
			elif spec.has("bell_rig") or fly_zone=="spire" or (fly_zone=="furnace" and sp==3):
				origin+=Vector2(spec.stump_local)*sc
			else:
				origin=enemy_draw.skill_origin(fly_zone,sp,d.targets[dst],origin,sc)
		if kind=="limb_break" and d.room=="H" and dst==0 and value==4:
			stolen_mount={"zone":d.zone,"species":sp,"limb_part":lp}
		moments.mark("break",dst,origin)
		hitstop=maxf(hitstop,0.045)
		var fv:String=str(d.targets[dst].get("faction_variant","wild"))
		var mat:Dictionary=Sound.enemy_limb_material(fly_zone,sp,lp,fv)
		sound.play_limb_break(origin.x,str(mat.primary),str(mat.secondary))
		_spawn_burst(origin,ROSE,16,340.0)
		_spawn_burst(origin,H,10,280.0)
		flying_limbs.append({"part":value,"zone":fly_zone,"species":sp,"limb_part":lp,"p":origin,"v":Vector2(randf_range(-90,140),-340),"rot":0.0,"spin":randf_range(-9.0,9.0),"life":0.95})
		return
	else:
		if kind=="kill" and dst>=0 and dst<d.targets.size():
			var kuid:=str(d.targets[dst].get("uid",""))
			_fall_enemy(dst)
			if kuid!="" and not unit_last_pos.has(kuid):unit_last_pos[kuid]=point(dst)
		if kind in ["hit","blast","burn","bleed","guard","blight","stasis"] and dst>=0 and dst<enemy_flash.size():
			enemy_flash[dst]=1.0
			var col=EMBER if kind=="burn" else (ROSE if kind=="bleed" else (LIME if kind=="blight" else (H if kind=="blast" else Color("f6dfc0"))))
			_spawn_burst(point(dst)+Vector2(randf_range(-28,28),randf_range(-34,18)),col,7 if kind=="hit" else 12,240.0)
		super.receive(kind,src,dst,value,label)

func save_dive(_won):
	if demo<0:
		for i in d.targets.size():
			var uid:=str(d.targets[i].get("uid",""))
			if uid!="" and not unit_last_pos.has(uid):
				unit_last_pos[uid]=point(i)
		if not journey.settle(d):
			pending_settle_retreat=false
			pending_settle_retry=true
			loot_anim_active=false
			loot_anim.clear()
			queue_redraw()
			return
		pending_settle_retry=false
		var b_loot:Array=trip.get("last_battle_loot",[])
		if not b_loot.is_empty():
			var built:Dictionary=LootUi.build_anim_entries(b_loot,unit_last_pos,LootUi.COMBAT_BAG_CENTER,_won)
			loot_anim=built.entries
			loot_anim_end=float(built.end_t)
			loot_anim_t=0.0
			loot_anim_active=not loot_anim.is_empty()
			recent_loot_glow=true

func auto_room():
	return journey.recommended_branch(page,int(trip.route),int(trip.hp),3 in store.circuit_parts())

func _notification(what):
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT:
		chain=0
		timeout=-1
		if page=="fight":
			paused=true
			_set_bgm_pause_duck(true)

func _advance_visuals(delta):
	for f in flinches.values():f.age+=delta
	for i in range(remains.size()-1,-1,-1):
		if not remains[i].advance(delta,camera,d.wave_idx):
			remains[i].hide()
			remains[i].queue_free()
			remains.remove_at(i)
	for i in enemy_flash.size():enemy_flash[i]=maxf(0.0,enemy_flash[i]-delta*6.2)
	var next_p=[]
	for pt in fx_particles:
		pt.life-=delta
		if pt.life>0:
			pt.v.y+=560.0*delta
			pt.p+=pt.v*delta
			next_p.append(pt)
	fx_particles=next_p
	var next_f=[]
	for fl in flying_limbs:
		fl.life-=delta
		if fl.life>0:
			fl.v.y+=920.0*delta
			fl.p+=fl.v*delta
			fl.rot+=fl.spin*delta
			next_f.append(fl)
	flying_limbs=next_f

func _process(delta):
	if locked:return
	mouse=get_global_mouse_position()
	if review_open:
		queue_redraw()
		return
	elapsed+=delta
	if not paused:landscape.follow(mouse,delta)
	if bag_pulse>0.0:
		bag_pulse=maxf(0.0,bag_pulse-delta*3.6)
	if page=="fight":
		if not paused and not dev_panel:
			moments.advance(delta)
			_advance_visuals(delta*moments.speed())
		if hitstop>0.0 and not paused:
			hitstop=maxf(0.0,hitstop-delta)
			queue_redraw()
			return
		super._process(delta*current_speed*moments.speed())
		# 在本帧伤害全部结算后兜底，覆盖持续伤害及再生芽爆破，避免覆盖反杀。
		if d.room=="H" and not moments.fallen and not d.active(0) and d.hp>0:
			_on_moment("finish",0,-1)
		if loot_anim_active and inspect_drawer=="":
			loot_anim_t+=delta*(1.35 if current_speed>=1.0 else 1.0)
			var step_res:Dictionary=LootUi.step_anim(loot_anim,loot_anim_t,sound,Callable(self,"_spawn_burst"))
			if int(step_res.landed_count)>0:
				bag_pulse=1.0
				bag_pulse_col=step_res.pulse_col
		if demo>=0 and d.clock>=1200:show_page("demo")
		elif ended>=0 and inspect_drawer=="":
			if pending_settle_retry:
				queue_redraw()
				return
			var ready_next:bool=(loot_anim_t>=loot_anim_end) if loot_anim_active else (time-ended>.78)
			if ready_next and moments.kind not in ["finish","reversal"]:
				loot_anim_active=false
				loot_anim.clear()
				show_page(trip.phase)
	else:
		if timeout>=0 and inspect_drawer=="":
			timeout-=delta
			if timeout<=0:act(auto_room())
		queue_redraw()

func leave(scene):
	if pending_settle_retry:
		if not journey.settle(d,pending_settle_retreat):
			queue_redraw()
			return
		pending_settle_retry=false
	if store.save_error!="" and not store.save():return
	locked=true
	get_tree().change_scene_to_file("res://"+scene+".tscn")

func _is_audio_muted() -> bool:
	var hub=get_tree().root.get_node_or_null("AudioHub") if get_tree()!=null else null
	if hub!=null and hub.has_method("is_muted"):
		return bool(hub.is_muted()) or sound.muted
	return AudioServer.is_bus_mute(0) or sound.muted

func _toggle_audio_mute():
	var hub=get_tree().root.get_node_or_null("AudioHub") if get_tree()!=null else null
	if hub!=null and hub.has_method("toggle_mute"):
		var m:bool=hub.toggle_mute(lab_persist())
		sound.muted=m
	else:
		sound.muted=not sound.muted
		if lab_persist():
			var p=preload("res://preferences.gd").new()
			p.muted=sound.muted
			p.apply_audio()
			p.save()
	if sound.muted:
		sound.stop_all()
	else:
		sound.play("click",-12)

func _play_act_sfx(key:String):
	if key in Run.ROOMS or key=="X" or key in ["deeper","cross_bell","cross_furnace","cross_spire","cross_chamber","cross_endless"]:
		sound.play("dive_descend",-6.0,1.0,0.0,2)
	elif key.begins_with("mut_pick_") or key.begins_with("mut_rep_") or key=="mut_fallback":
		if key=="mut_rep_cancel":sound.play("ui_back",-12.0)
		else:sound.play("buff_chime",-7.0,1.05,0.0,1)
	elif key in ["end_return","end_usurp","end_sever"]:
		sound.play("boss_phase",-5.0,1.0,0.0,2)
	elif key.begins_with("wear") or key.begins_with("slot"):
		sound.play("lab_equip",-8.0)
	elif key in ["back","cancel","drawer_close"]:
		sound.play("ui_back",-12.0)
	elif key in ["borrow","release","mute"]:
		pass
	else:
		sound.play("click",-15.0)

func _can_review()->bool:
	return page not in ["start","confirm","fight","demo","kit",""] and inspect_drawer=="" and ReportUI.valid(trip.get("last_review"))

func act(key):
	if key=="review" and _can_review():
		review_open=true
		buttons.clear()
		queue_redraw()
		return
	key=key.trim_prefix("pick")
	if locked:return
	buttons.clear()
	if key=="mute":
		_toggle_audio_mute()
		queue_redraw()
		return
	_play_act_sfx(key)
	if key=="menu":
		leave("menu")
	elif key=="lab":
		if demo>=0:get_tree().set_meta("reef_back",true)
		leave("lab")
	elif key=="again":fight()
	elif key=="cancel":
		chain=0
		timeout=-1
	elif key=="route":trip.route=(int(trip.route)+1)%3
	elif key=="break_pref":
		var cur_i:int=Lab.BREAK_PREFS.find(store.break_pref())
		var nxt_p:String=Lab.BREAK_PREFS[(cur_i+1)%Lab.BREAK_PREFS.size()]
		store.set_break_pref(nxt_p)
		trip["break_pref"]=nxt_p
	elif key=="goal":trip.goal={-1:1,1:2,2:3,3:-1}[int(trip.goal)]
	elif key=="prev":log_offset=maxi(0,log_offset-6)
	elif key=="next":log_offset+=6
	elif key in ["dock_loot","drawer_tab_loot","recent_loot","bell_loot"]:
		_open_drawer("loot")
		return
	elif key=="dock_mut" or key=="drawer_tab_mutations":
		_open_drawer("mutations")
		return
	elif key=="dock_build" or key=="drawer_tab_build":
		_open_drawer("build")
		return
	elif key=="drawer_close":
		_close_drawer()
		return
	elif key=="drawer_prev":
		drawer_loot_page=maxi(0,drawer_loot_page-1)
		queue_redraw()
		return
	elif key=="drawer_next":
		drawer_loot_page+=1
		queue_redraw()
		return
	elif key=="chain" and page=="start" and journey.can_reserve_chain():chain=(chain+1)%3
	elif key=="toggle_blind" and page=="start" and journey.can_toggle_boss_blind():
		journey.toggle_boss_blind()
		queue_redraw()
	elif key=="side":trip.side=9-int(trip.side)
	elif key=="retry_settle":
		if pending_settle_retry and journey.settle(d,pending_settle_retreat):
			pending_settle_retry=false
			show_page("lost" if pending_settle_retreat else str(trip.phase))
		else:
			queue_redraw()
		return
	elif key in ["deeper","cross_bell","cross_furnace","cross_spire","cross_chamber","cross_endless"]:
		chain=0
		replace_pick=""
		if not journey.request_continue(key):
			queue_redraw()
			return
		if str(trip.get("phase",""))=="mutate":
			show_page("mutate")
		else:
			fight()
	elif key.begins_with("mut_pick_"):
		var mid=key.substr(9)
		var held:Array=trip.get("mutations",[])
		if held.size()>=journey.mutation_cap():
			replace_pick=mid
			queue_redraw()
		elif journey.claim_mutation(mid):
			replace_pick=""
			if str(trip.get("phase",""))=="fight":fight()
			else:show_page(str(trip.get("phase","H")))
	elif key.begins_with("mut_rep_"):
		if key=="mut_rep_cancel":
			replace_pick=""
			queue_redraw()
		else:
			var r_idx=int(key.substr(8))
			if replace_pick!="" and journey.claim_mutation(replace_pick,r_idx):
				replace_pick=""
				if str(trip.get("phase",""))=="fight":fight()
				else:show_page(str(trip.get("phase","H")))
	elif key=="mut_fallback":
		replace_pick=""
		if journey.claim_mutation_fallback():
			if str(trip.get("phase",""))=="fight":fight()
			else:show_page(str(trip.get("phase","H")))
	elif key=="finish" or key.begins_with("take_"):
		if journey.finish(key.trim_prefix("take_") if key!="finish" else ""):
			leave("lab")
		else:
			queue_redraw()
	elif key in ["end_return","end_usurp","end_sever"]:
		var eid:String=str(key).substr(4)
		var edef:Dictionary=journey.choose_ending(eid)
		if not edef.is_empty():
			active_ending=eid
			show_page("ending_epilogue")
	elif key=="end_skip" or key=="end_to_bell":
		trip["ending_pending"]=false
		show_page("bell")
	elif key=="reopen_ending":
		show_page("ending_choice")
	elif key=="kit":
		back_page=page
		chain=0
		show_page("kit")
	elif key=="back":show_page(back_page)
	elif key.begins_with("wear"):
		if store.wear_work(int(key.substr(4))):
			var old_wid:String=str(trip.get("work_id",""))
			var old_wrev:int=int(trip.get("work_revision",0))
			trip["work_id"]=str(store.data.get("active_work_id",""))
			trip["work_revision"]=int(store.data.get("active_work_revision",1))
			if not journey.checkpoint():
				trip["work_id"]=old_wid
				trip["work_revision"]=old_wrev
				queue_redraw()
				return
			show_page(back_page)
		else:
			queue_redraw()
	elif key.begins_with("slot"):
		var idx=int(key.substr(4))
		var uid=store.slot_uid(int(store.data.active_preset),idx)
		if uid>=0 and not store.growth_active():store.put_growth(uid)
	elif key=="abort":show_page("confirm")
	elif key=="resume":
		page="fight"
		paused=false
		_set_bgm_pause_duck(false)
	elif key=="lose":
		d.hp=0
		if journey.settle(d,true):
			pending_settle_retry=false
			show_page("lost")
		else:
			pending_settle_retreat=true
			pending_settle_retry=true
			queue_redraw()
	elif key in Run.ROOMS or key=="X":enter_room(key)
	elif page=="fight" and ended<0:
		match key:
			"pause":
				paused=not paused
				_set_bgm_pause_duck(paused)
			"speed":current_speed=1.0 if current_speed<1 else .6
			"assist":
				automatic=not automatic
				d.assisted=automatic
			"target":
				if d.room=="H":
					if not d.boss_native_locked:d.select_boss_side(9-d.side)
				else:
					var n_t=d.targets.size()
					if n_t>0:
						for step in range(1,n_t+1):
							var cand=(d.focus+step)%n_t
							if d.active(cand):
								d.lock_target(cand)
								break
			_ when key.begins_with("enemy"):d.lock_target(int(key.substr(5)))
			"borrow":
				var had_g:bool=not d.grafts.is_empty()
				d.borrow()
				if not had_g:sound.play("ui_deny",-12.0)
			"release":
				if not d.discharge():
					sound.play("ui_deny",-12.0)

func _open_drawer(tab_id:String):
	if inspect_drawer==tab_id:
		_close_drawer()
		return
	var was_open:=(inspect_drawer!="")
	inspect_drawer=tab_id
	if tab_id=="loot":
		drawer_loot_page=0
		recent_loot_glow=false
	if not was_open and page=="fight" and ended<0 and not paused:
		paused=true
		drawer_auto_paused=true
		_set_bgm_pause_duck(true)
	queue_redraw()

func _close_drawer():
	inspect_drawer=""
	drawer_buttons.clear()
	if drawer_auto_paused:
		drawer_auto_paused=false
		if page=="fight" and ended<0:
			paused=false
			_set_bgm_pause_duck(false)
	queue_redraw()

func _input(event):
	if locked:return
	if review_open:
		if ReportUI.close_requested(event,buttons,get_global_mouse_position()):
			review_open=false
			buttons.clear()
			queue_redraw()
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_R and _can_review():
		act("review")
		return
	if inspect_drawer!="":
		if event is InputEventMouseButton and event.button_index==1 and event.pressed:
			var dpos=get_global_mouse_position()
			for dkey in drawer_buttons:
				if drawer_buttons[dkey].has_point(dpos):
					act(dkey)
					return
			if not LootUi.DRAWER_RECT.has_point(dpos):
				_close_drawer()
			return
		if event is InputEventKey and event.pressed and not event.echo:
			if event.keycode==KEY_ESCAPE:
				_close_drawer()
			return
		return
	if event is InputEventMouseButton and event.button_index==1 and event.pressed:
		var pos=get_global_mouse_position()
		for key in buttons:
			if buttons[key].has_point(pos):
				act(key)
				return
		if page=="fight" and ended>=0 and loot_anim_active:
			loot_anim_end=LootUi.accelerate_anim(loot_anim,loot_anim_t)
			return
		if page=="fight" and not paused and ended<0 and d.room=="H" and not d.boss_native_locked:
			if d.boss_variant!="":
				var j4:=variant_boss_joint(4)
				var j5:=variant_boss_joint(5)
				var d4:float=(pos-camera).distance_to(j4)
				var d5:float=(pos-camera).distance_to(j5)
				if minf(d4,d5)<160.0:
					d.select_boss_side(4 if d4<=d5 else 5)
			elif d.zone=="chamber":
				var part=creator_part_at(pos-camera)
				if part>0:d.select_boss_side(part)
			elif d.zone=="endless":
				var j4:=sovereign_joint(4,true)
				var j5:=sovereign_joint(5)
				var shoulder:=sovereign_joint(4)
				var d4:float=(pos-camera).distance_to(Geometry2D.get_closest_point_to_segment(pos-camera,shoulder,j4))
				var d5:float=(pos-camera).distance_to(j5)
				if minf(d4,d5)<150.0:
					d.select_boss_side(4 if d4<=d5 else 5)
			elif d.zone in ["spire","furnace"]:
				var picked_part=spire_part_at(pos-camera) if d.zone=="spire" else matron_part_at(pos-camera)
				if picked_part>0:d.select_boss_side(picked_part)
			elif d.zone in ["bell","reef"]:
				var pose:=machine_pose(d.zone=="bell")
				var aim:Vector2=pos-camera
				var grip:=Geometry2D.get_closest_point_to_segment(aim,pose.root,pose.aim)
				var d4:=aim.distance_to(grip)
				var d5:=aim.distance_to(pose.plate)
				if minf(d4,d5)<115:d.select_boss_side(4 if d4<d5 else 5)
		if page=="fight" and not paused and ended<0 and d.room!="H":
			var nearest=135.0
			var picked=-1
			for i in d.targets.size():
				var dist=pos.distance_to(point(i))
				if d.active(i) and dist<nearest:
					nearest=dist
					picked=i
			if picked>=0:
				d.lock_target(picked)
	if event is InputEventKey and event.pressed and not event.echo:
		if page=="fight":
			if ended>=0 and loot_anim_active and event.keycode in [KEY_SPACE,KEY_ENTER]:
				loot_anim_end=LootUi.accelerate_anim(loot_anim,loot_anim_t)
				return
			if paused:
				if event.keycode==KEY_ESCAPE:act("pause")
				elif event.keycode==KEY_M:act("mute")
				return
			var keys={KEY_ESCAPE:"pause",KEY_SPACE:"release",KEY_TAB:"target",KEY_E:"borrow",KEY_T:"assist",KEY_M:"mute"}
			if event.keycode in keys:act(keys[event.keycode])
		elif event.keycode==KEY_ESCAPE and timeout>0:act("cancel")
		elif event.keycode in [KEY_1,KEY_2,KEY_ENTER]:
			var choices={"start":["A","A"],"fork":["B","C"],"rest":["E","F"],"D":["D","D"],"H":["H","H"],"G":["G","G"]}
			if choices.has(page):act(choices[page][1 if event.keycode==KEY_2 else 0])

func inspect():pass

func cut(x,y,w,h,fill,border=M,corner=10):
	var c=minf(corner,minf(w,h)*.32)
	var sh=PackedVector2Array([Vector2(x+c+2,y+4),Vector2(x+w-c+2,y+4),Vector2(x+w+2,y+c+4),Vector2(x+w+2,y+h-c+4),Vector2(x+w-c+2,y+h+4),Vector2(x+c+2,y+h+4),Vector2(x+2,y+h-c+4),Vector2(x+2,y+c+4)])
	draw_colored_polygon(sh,Color(0,0,0,.42))
	var pts=PackedVector2Array([Vector2(x+c,y),Vector2(x+w-c,y),Vector2(x+w,y+c),Vector2(x+w,y+h-c),Vector2(x+w-c,y+h),Vector2(x+c,y+h),Vector2(x,y+h-c),Vector2(x,y+c)])
	var top_c=fill.lightened(.09)
	var bot_c=fill.darkened(.16)
	draw_polygon(pts,PackedColorArray([top_c,top_c,top_c.lerp(bot_c,.22),bot_c,bot_c,bot_c,bot_c,top_c.lerp(bot_c,.22)]))
	var out=pts.duplicate()
	out.append(pts[0])
	draw_polyline(out,border,2.2,true)
	if w>90 and h>42:
		var m=3.5
		var ci=maxf(2.0,c-2.0)
		var inn=PackedVector2Array([Vector2(x+m+ci,y+m),Vector2(x+w-m-ci,y+m),Vector2(x+w-m,y+m+ci),Vector2(x+w-m,y+h-m-ci),Vector2(x+w-m-ci,y+h-m),Vector2(x+m+ci,y+h-m),Vector2(x+m,y+h-m-ci),Vector2(x+m,y+m+ci),Vector2(x+m+ci,y+m)])
		draw_polyline(inn,Color(border.r,border.g,border.b,.34),1.1,true)
		var rv=Color("c99858") if border==M else border
		for rp in [Vector2(x+10,y+10),Vector2(x+w-10,y+10),Vector2(x+10,y+h-10),Vector2(x+w-10,y+h-10)]:
			disk(rp,2.8,I)
			disk(rp,1.6,rv)

func meter(x,y,w,h,ratio,color):
	var r=clampf(ratio,0.0,1.0)
	rect(x-1,y-1,w+2,h+2,Color("050b0fd8"))
	rect(x,y,w,h,Color("111e26"))
	if r>0.002:
		var fw=w*r
		rect(x,y,fw,h,color)
		rect(x,y,fw,maxf(2.0,h*.36),color.lightened(.35))
		if fw>6:glow(Vector2(x+fw,y+h*.5),h*2.2,Color(color,.55))
	draw_rect(Rect2(x-1,y-1,w+2,h+2),Color("7a5b3895"),false,1.2)

func creature(sp,p,scale_by,damaged=false,hit_f=0.0,wind=0.0):
	if enemy_tex==null or sp<0 or sp>3:
		return
	var tone=[Color("cf5362"),Color("c98950"),Color("b3c659"),A][sp]
	var wave=sin(time*3.6+p.x*.04)
	var sx=scale_by*(1.0+0.025*wave+wind*.09-hit_f*.10)
	var sy=scale_by*(1.0-0.024*wave-wind*.08+hit_f*.09)
	var rot=hit_f*.14-wind*.07+0.015*wave
	var tint=Color(1.0+hit_f*1.45,1.0+hit_f*.85-wind*.12,1.0+hit_f*.65-wind*.18,1.0)
	# 脚底柔和接触阴影与环境微光
	glow(p+Vector2(0,82*scale_by),142*scale_by,Color(0,.04,.04,.72),.16)
	if wind>0.05:glow(p,155*scale_by,Color(R,.42*wind),.7)

	# 1. 手绘怪物本体（全部朝左面向主角）
	var br:Rect2=ENEMY_BODY[sp]
	var b_sc=[0.84,0.88,0.86,0.82][sp]
	draw_set_transform(p,rot,Vector2(sx,sy)*b_sc)
	draw_texture_rect_region(enemy_tex,Rect2(-br.size*.5,br.size),br,tint)

	# 2. 手绘可破拆器官分层（完好时随呼吸微动，破拆后露出渗血缺口）
	var lr:Rect2=ENEMY_LIMB[sp]
	var mount=[Vector2(-62,14),Vector2(4,-62),Vector2(28,-58),Vector2(18,8)][sp]
	if not damaged:
		var l_sc=[0.56,0.78,0.62,0.56][sp]
		var l_rot=[-.18+wave*.12-wind*.28,wave*.03,wave*.05,-wave*.06][sp]
		var pulse=1.0+0.05*sin(time*5.0+sp) if sp in [2,3] else 1.0
		if sp in [2,3]:
			glow(mount,64,Color(tone,.32+.12*wave))
		draw_set_transform(p+mount.rotated(rot)*Vector2(sx,sy)*b_sc,rot+l_rot,Vector2(sx,sy)*b_sc*l_sc*pulse)
		draw_texture_rect_region(enemy_tex,Rect2(-lr.size*.5,lr.size),lr,tint)
	else:
		draw_set_transform(p+mount.rotated(rot)*Vector2(sx,sy)*b_sc,0,Vector2(sx,sy)*b_sc)
		glow(Vector2.ZERO,36,Color(R,.65+.2*wave))
		disk(Vector2.ZERO,10,BLOOD)
	draw_set_transform(Vector2.ZERO)

# 司闸官和督工的武装坐标同时用于贴图、命中、断口与飞出动画。
func machine_pose(bell:bool)->Dictionary:
	var wind:=clampf(1.0-(d.next_hit-d.clock)/115.0,0.0,1.0)
	var lunge:float=flash("wound",.41)+flash("guard",.41)
	var feet:Vector2=(Vector2(1135,668) if bell else Vector2(1140,655))+Vector2(80,380)*moments.fall()
	feet.x+=wind*24.0-lunge*118.0
	var hit:float=enemy_flash[0]
	if bell:
		var angle:=hit*.08+.014*sin(time*2.5)-wind*.045
		var xf:=Transform2D(angle,Vector2.ONE*.66,0,feet-Vector2(0,218))
		var hand:=xf*(EnemyDraw.CLOCK_HAND-EnemyDraw.CLOCK_PIVOT+EnemyDraw.clock_offset(EnemyDraw.CLOCK_HAND/OVERSEER_BODY.size,time,wind))
		var chest:=xf*(EnemyDraw.CLOCK_CHEST-EnemyDraw.CLOCK_PIVOT)
		var swing:=angle+.05+sin(time*2.6)*.12+wind*.46-lunge*.35
		var scale_h:=.52+wind*.04
		return {"feet":feet,"wind":wind,"lunge":lunge,"angle":angle,"root":hand,"plate":chest,
			"swing":swing,"scale":scale_h,"aim":hand+Vector2(-337*scale_h,0).rotated(swing)}
	var angle:=hit*.09+.015*sin(time*2.6)-wind*.05
	var xf:=Transform2D(angle,Vector2.ONE*.74,0,feet)
	var drill:=xf*EnemyDraw.warden_port(4,time,wind)
	return {"feet":feet,"wind":wind,"lunge":lunge,"angle":angle,"root":drill,"plate":xf*EnemyDraw.warden_port(5,time,wind),
		"aim":drill+Vector2(-145,0).rotated(angle+.04*sin(time*4))}

func draw_warden_boss():
	var high=d.targets[0]
	var pose:=machine_pose(false)
	var bosspos:Vector2=pose.feet+camera
	var wind:float=pose.wind
	var lunge:float=pose.lunge
	var angle:float=pose.angle
	var hit_f:float=enemy_flash[0]
	var tint=Color(1.0+hit_f*1.3,1.0+hit_f*.75-wind*.1,1.0+hit_f*.55-wind*.15,1.0)
	glow(bosspos+Vector2(0,-12),280,Color(0,.05,.05,.88),.13)
	if wind>0.05:
		glow(bosspos+Vector2(-40,-160),190,Color(R,.45*wind))
		PartVfx.draw_boss_pulse_wave(self,Transform2D.IDENTITY,"boss_aura_fire",bosspos+Vector2(-40,-170),185.0+wind*55.0,time,0.12,clampf(2.4-wind*0.9,1.2,2.4),Color(1.0,0.68,0.34,0.45+wind*0.42))
	else:
		PartVfx.draw_boss_seal(self,Transform2D.IDENTITY,"boss_aura_fire",bosspos+Vector2(0,-14),175.0,time*0.35,Color(1.0,0.52,0.18,0.28),0.22)
	if boss_tex:
		if not enemy_draw.draw_warden_body_depth(self,Transform2D(angle,Vector2.ONE*.74,0.0,bosspos),time,tint,wind):
			draw_set_transform(bosspos,angle,Vector2.ONE*.74)
			draw_texture_rect_region(boss_tex,Rect2(WARDEN_BODY.position-Vector2(1130,500),WARDEN_BODY.size),WARDEN_BODY,tint)
			draw_set_transform(Vector2.ZERO)
		# 锅炉双阀持续喷出高压蒸汽与余烬
		PartVfx.draw_steam_vent(self,Transform2D.IDENTITY,bosspos+Vector2(68,-228).rotated(angle),-PI*0.36,time,0.14,1.15+wind*0.75,1.22)
		PartVfx.draw_steam_vent(self,Transform2D.IDENTITY,bosspos+Vector2(-42,-242).rotated(angle),-PI*0.64,time,0.62,1.15+wind*0.75,1.18)
		PartVfx.draw_embers(self,Transform2D.IDENTITY,bosspos+Vector2(16,-190).rotated(angle),time,0.33,0.95+wind*0.8,1.1)
		# 左手：铆骨肉钻（未拆钻时绘制手绘巨钻 + 怠速/周期暴转螺旋风纹与火星）
		var drill_broken=4 in d.torn
		var drill_p:Vector2=pose.root+camera
		if not drill_broken:
			var d_rev:=PartVfx.rev_pulse(time,clampf(2.6-wind*1.1,1.3,2.6),0.25)
			var eff_drev:float=clampf(maxf(0.24,maxf(float(d_rev.rev),wind)),0.0,1.0)
			var dj:Vector2=d_rev.jitter*(4.5*eff_drev)
			var d_tint=tint*(1.15 if d.side==4 else 0.92)
			draw_set_transform(drill_p+dj,angle+.04*sin(time*4),Vector2.ONE*(.44+wind*.06))
			draw_texture_rect_region(boss_tex,Rect2(WARDEN_DRILL.position-Vector2(707,752),WARDEN_DRILL.size),WARDEN_DRILL,d_tint)
			PartVfx.draw_drill_rev(self,Transform2D.IDENTITY,drill_p+dj,angle+PI,265.0+wind*65.0,eff_drev,time,0.25,1.28,wind>0.30)
			if d.side==4:
				draw_set_transform(Vector2.ZERO)
				arc(pose.aim+camera,92,2.1,4.2,H,3.5)
		else:
			draw_set_transform(Vector2.ZERO)
			glow(drill_p,52,Color(R,.7))
			PartVfx.draw_broken_stump_fx(self,Transform2D.IDENTITY,drill_p,time,0.22,true,1.25)
		# 右手：折跃锯齿盾（未拆盾时绘制手绘锯盾 + 周期加速自转 + 3 颗亮钉跳电火星）
		var shield_broken=5 in d.torn
		var shield_p:Vector2=pose.plate+camera
		if not shield_broken:
			var s_sc=.40
			var s_rev:=PartVfx.rev_pulse(time,2.9,0.58)
			var s_spin:float=angle+time*(0.45+wind*1.4)+float(s_rev.rev)*1.35
			draw_set_transform(shield_p,s_spin,Vector2.ONE*s_sc)
			draw_texture_rect_region(boss_tex,Rect2(WARDEN_SHIELD.position-Vector2(1153,757),WARDEN_SHIELD.size),WARDEN_SHIELD,tint)
			var nails=ceili(float(high.shell)/maxf(1.0,float(d.toughness[0])/3.0))
			for ni in 3:
				var np=[Vector2(-119,-106),Vector2(127,-106),Vector2(0,148)][ni]
				if ni<nails:
					glow(np,54,Color(1,.72,.22,.78))
					disk(np,13,Color("fffac6"))
			if float(s_rev.rev)>0.15 or wind>0.15:
				var sp_a:float=time*7.5
				PartVfx.draw_clank_spark(self,Transform2D.IDENTITY,shield_p+Vector2.from_angle(sp_a)*88.0,maxf(float(s_rev.rev)*0.9,wind*0.8),sp_a+PI*0.5,1.05)
			if d.side==5:
				draw_set_transform(Vector2.ZERO)
				arc(shield_p,106,-.8,1.8,H,3.5)
		else:
			draw_set_transform(Vector2.ZERO)
			glow(shield_p,48,Color(R,.65))
			PartVfx.draw_broken_stump_fx(self,Transform2D.IDENTITY,shield_p,time,0.66,true,1.22)
		draw_set_transform(Vector2.ZERO)
	else:
		super.draw_targets()
	# 状态粒子（全状态统一渲染）
	var main=bosspos+Vector2(-40,-150)
	VfxDraw.draw_enemy_statuses(self,d,0,main,1.15,time,_vfx_opts())
	if lunge>0:
		var dst_p=HERO-Vector2(0,125)
		VfxDraw.draw_pierce_cone(self,main,(dst_p-main).angle(),lunge,360.0,Color("ffd494"))
		PartVfx.draw_boss_lunge_strike(self,main,dst_p,lunge,Color("ff8c42"),"fire",time)
		VfxDraw.draw_hit_splatter(self,dst_p,lunge,Color("ff9266"),time,180.0)

func _row_slot(i:int)->Vector3i:
	# 同一波只有增援会改变席位。留住倒下敌人的空位，避免其他目标突然平移。
	if formation_wave!=d.wave_idx or formation_slots.size()!=d.targets.size():
		if formation_wave>0 and formation_wave!=d.wave_idx and d.wave_idx>1:
			hero_entry_x=-125.0
			_hero_prev_anchor_x=HERO.x+hero_move_x+hero_entry_x
			_hero_has_prev_x=true
		formation_wave=d.wave_idx
		var rows=[[],[]]
		formation_slots.resize(d.targets.size())
		for j in d.targets.size():
			var row=int(d.targets[j].row)
			if rows[row].size()>=3:row=1-row
			rows[row].append(j)
		for row in 2:
			for k in rows[row].size():
				formation_slots[rows[row][k]]=Vector3i(row,k,rows[row].size())
	return formation_slots[i]

func point(i):
	if d==null or i<0 or i>=d.targets.size():
		return Vector2(1120,570)
	if d.room=="H":
		if i==0:return Vector2(1140,485)
		return Vector2(811,547) if d.targets[i].row==0 else Vector2(790,343)
	var slot=_row_slot(i)
	var back=slot[0]==1
	var xs=BACK_X if back else FRONT_X
	var floor_y=546 if d.zone=="furnace" and d.creatures[i] in [0,1] else 573
	var base=Vector2(xs[slot[2]-1][slot[1]],310 if back else floor_y)
	return _pull_pos(i,base)

func _is_unit_grafted(i:int)->bool:
	if d==null or i<0 or i>=d.targets.size():return false
	for l in d.targets[i].get("limbs",[]):
		if bool(l.get("grafted",false)) and not bool(l.get("broken",false)):
			return true
	return false

func _unit_display_name(i:int)->String:
	var sp=d.creatures[i]
	var base_nm=d.species_name(sp)
	if d!=null and i>=0 and i<d.targets.size():
		var fv=str(d.targets[i].get("faction_variant","wild"))
		var fshort=str(journey.FACTION_SHORT.get(fv,"")) if journey!=null else ""
		for l in d.targets[i].get("limbs",[]):
			if d.zone=="reef" and sp==1 and bool(l.get("grafted",false)) and str(l.get("limb_part",""))=="back_hive":
				return (fshort+"·" if fshort!="" else "")+"蜂巢蟹"
		if fshort!="" and _is_unit_grafted(i):
			return fshort+"·"+base_nm
	return base_nm

func _number_areas()->Array:
	var areas:=[]
	for i in overhead_positions:
		var p:Vector2=overhead_positions[i]
		areas.append(_nameplate_rect(i,p).grow(6))
		areas.append(Rect2(p-Vector2(94,78),Vector2(188,152)))
	if d.room=="H":areas.append(Rect2(975,195,318,375))
	return areas

func _nameplate_rect(i:int,p:Vector2)->Rect2:
	var t=d.targets[i]
	var x=clampf(p.x-96,12,1396)
	var back=t.row==1 if d.room=="H" else _row_slot(i)[0]==1
	var y=clampf(p.y-(137 if back else 167),193,418)
	if not back and d.targets.size()>=4:y=maxf(y,405)
	return Rect2(x,y,192,50)

func draw_enemy_overhead(i:int,p:Vector2):
	var t=d.targets[i]
	var box:=_nameplate_rect(i,p)
	var x:=box.position.x
	var y:=box.position.y
	var selected=d.victim()==i
	var charging=t.windup>0 and t.windup_max>0 and t.windup_kind!="combo_member"
	var tier=d.warning_tier(i)
	var priority=d.has_boss_windup() or d.has_elite_windup()
	var warn_color=R if tier=="boss" else (EMBER if tier=="elite" else Color("ad8960") if priority else H)
	var tone=warn_color if charging else (H if selected else Color("778884"))
	if box.has_point(mouse) and not paused:
		tone=H
		hover_enemy=i
	rect(x,y,192,50,Color("061014ee"))
	draw_rect(box,tone,false,1.6 if selected else 1.0)
	if selected:
		shape([x-9,y+25,x,y+16,x+9,y+25,x,y+34],H,I,2)
	var label=t.windup_label if charging else _unit_display_name(i)
	if charging and t.windup_kind=="coordinated_combo":label="合击 · 指挥"
	var amount="%.1fs"%(t.windup*.01) if charging else str(maxi(0,t.hp))
	fitted(label,x+13,y+20,16,tone if charging or selected else P,115)
	txt(amount,x+181,y+20,15,tone if charging else P,2)
	gauge(x+12,y+26,168,7,t.hp/float(t.maximum),Color("f26554"))
	gauge(x+12,y+38,168,4,t.shell/maxf(1,t.max_shell),G,4 if d.creatures[i]==3 else 3)
	if t.shield>0:
		rect(x+12,y+26,168*minf(1,t.shield/maxf(1,t.maximum*.4)),3,A)
	if charging:
		gauge(x,y-6,192,5,1.0-float(t.windup)/t.windup_max,warn_color)
	if d.room!="H" and not paused and ended<0:
		buttons["enemy"+str(i)]=box

func draw_bell_pendulum():
	var phase=float(d.clock)/maxf(1,d.bell_interval)
	var sway=sin(phase*TAU)*.34
	if d.room=="H" and 4 in d.torn:sway*=.12
	var pivot=Vector2(648,132)
	var bob=pivot+Vector2(sin(sway),cos(sway))*190
	var chime=clampf(1.0-float(d.clock-d.bell_pulse_tick)/48.0,0.0,1.0)
	if chime>.01:
		ring(bob,54+(1-chime)*190,Color(H,chime*.6),4*chime)
		glow(bob,128,Color(H,chime*.45))
	if overseer_tex:
		draw_set_transform(pivot,-PI*.5-sway,Vector2.ONE*.45)
		draw_texture_rect_region(overseer_tex,Rect2(-518,-138,548,281),OVERSEER_HAMMER,Color("d8c6b4"))
		draw_set_transform(Vector2.ZERO)


func draw_bell_overseer():
	var high=d.targets[0]
	var pose:=machine_pose(true)
	var bosspos:Vector2=pose.feet+camera
	var wind:float=pose.wind
	var lunge:float=pose.lunge
	var angle:float=pose.angle
	var hit_f:float=enemy_flash[0]
	var tint=Color(1.0+hit_f*1.3,1.0+hit_f*.78-wind*.10,1.0+hit_f*.58-wind*.15,1.0)
	glow(bosspos+Vector2(0,-10),295,Color(0,.04,.06,.88),.13)
	if wind>0:glow(bosspos+Vector2(-40,-180),210,Color(R,.46*wind))
	if overseer_tex:
		var body_sc=.66
		var body_pivot=Vector2(bosspos.x,bosspos.y-218.0)
		# 背后黄铜钟鸣声波震荡环 + 脚底古铜刻度阵
		PartVfx.draw_boss_seal(self,Transform2D.IDENTITY,"boss_bell_wave",bosspos+Vector2(0,-10),182.0,time*0.28,Color(1.0,0.86,0.52,0.34+wind*0.24),0.22)
		PartVfx.draw_boss_pulse_wave(self,Transform2D.IDENTITY,"boss_bell_wave",body_pivot+Vector2(0,-18),185.0+wind*58.0,time,0.18,clampf(2.6-wind*0.95,1.25,2.6),Color(1.0,0.88,0.58,0.62+wind*0.32))
		if not enemy_draw.draw_overseer_body_depth(self,Transform2D(angle,Vector2.ONE*body_sc,0.0,body_pivot),time,tint,wind):
			draw_set_transform(body_pivot,angle,Vector2.ONE*body_sc)
			draw_texture_rect_region(overseer_tex,Rect2(-OVERSEER_BODY.size*.5,OVERSEER_BODY.size),OVERSEER_BODY,tint)
			draw_set_transform(Vector2.ZERO)
		# 肩部双发条排气阀喷射高压蒸汽
		PartVfx.draw_steam_vent(self,Transform2D.IDENTITY,body_pivot+Vector2(74,-112).rotated(angle),-PI*0.35,time,0.12,1.1+wind*0.7,1.2)
		PartVfx.draw_steam_vent(self,Transform2D.IDENTITY,body_pivot+Vector2(-60,-118).rotated(angle),-PI*0.65,time,0.60,1.1+wind*0.7,1.18)
		# 部位 5：发条胸甲（贴合胸腔，拆碎后露出赤红核心剧烈喷火漏汽）
		var plate_broken=5 in d.torn
		var plate_p:Vector2=pose.plate+camera
		if not plate_broken:
			var p_rev:=PartVfx.rev_pulse(time,2.8,0.38)
			var p_tint=tint*(1.16 if d.side==5 else 0.94)
			draw_set_transform(plate_p,angle,Vector2.ONE*.40)
			draw_texture_rect_region(overseer_tex,Rect2(Vector2(-141,-151),OVERSEER_PLATE.size),OVERSEER_PLATE,p_tint)
			if float(p_rev.rev)>0.15 or wind>0.15:
				PartVfx.draw_clank_spark(self,Transform2D.IDENTITY,plate_p+Vector2(-18,12),maxf(float(p_rev.rev)*0.75,wind*0.75),PI,0.92)
			if d.side==5:
				draw_set_transform(Vector2.ZERO)
				arc(plate_p,66,-.7,2.1,H,3.6)
		else:
			draw_set_transform(Vector2.ZERO)
			glow(plate_p,66,Color(EMBER,.76))
			disk(plate_p,14,BLOOD)
			PartVfx.draw_blood_mist(self,Transform2D.IDENTITY,plate_p,time,0.22,1.05,1.05,Color("ff6248"))
			PartVfx.draw_broken_stump_fx(self,Transform2D.IDENTITY,plate_p,time,0.45,true,1.25)
		# 部位 4：肋骨黄铜钟槌（左前手持握，随钟摆节拍挥动 + 锤头余烬/金电弧）
		var hammer_broken=4 in d.torn
		var hammer_p:Vector2=pose.root+camera
		if not hammer_broken:
			var h_rot:float=pose.swing
			var h_tint=tint*(1.16 if d.side==4 else 0.92)
			draw_set_transform(hammer_p,h_rot,Vector2.ONE*pose.scale)
			draw_texture_rect_region(overseer_tex,Rect2(Vector2(-433,-138),OVERSEER_HAMMER.size),OVERSEER_HAMMER,h_tint)
			var head_p:Vector2=pose.aim+camera
			PartVfx.draw_embers(self,Transform2D.IDENTITY,head_p,time,0.28,0.95+wind*0.9,1.1)
			if wind>0.12:
				PartVfx.draw_electric_arcs(self,Transform2D.IDENTITY,hammer_p,head_p,time,0.19,Color("ffd875"),1.0+wind*1.1,1.15)
			if d.side==4:
				draw_set_transform(Vector2.ZERO)
				arc(head_p,88,1.9,4.3,H,3.8)
		else:
			draw_set_transform(Vector2.ZERO)
			glow(hammer_p,54,Color(R,.74))
			disk(hammer_p,14,BLOOD)
			PartVfx.draw_broken_stump_fx(self,Transform2D.IDENTITY,hammer_p,time,0.72,true,1.22)
		draw_set_transform(Vector2.ZERO)
	var main=bosspos+Vector2(-30,-195)
	VfxDraw.draw_enemy_statuses(self,d,0,main,1.15,time,_vfx_opts())
	if lunge>0:
		var dst_p=HERO-Vector2(0,125)
		VfxDraw.draw_slash(self,dst_p+Vector2(36,0),lunge,"steel",310.0,0.12,true)
		PartVfx.draw_boss_lunge_strike(self,main,dst_p,lunge,Color("ffd875"),"bell",time)

const MATRON_FEET=Vector2(1140,672)
const MATRON_SCALE=0.82

func matron_pose()->Dictionary:
	var u:Dictionary=d.targets[0]
	var wind=1.0-float(u.windup)/maxf(1.0,u.windup_max) if u.windup>0 else 0.0
	var kind=str(u.get("windup_kind",""))
	return {
		"hit_f":enemy_flash[0],"wind":wind,"side":d.side,
		"grab_prog":clampf(1.0-float(d.matron_grab_tick)/200.0,0.0,1.0) if d.matron_fuse_state=="grabbing" else 0.0,
		"fused":d.matron_fuse_state=="fused" or d.matron_shoulder_jaw,
		"shoulder_broken":d.matron_shoulder_broken,
		"pump_broken":4 in d.torn,"heart_broken":5 in d.torn,
		"shoulder_wind":wind if kind=="matron_shoulder_bite" else 0.0,
		"pump_wind":wind if kind=="mother_pump" else 0.0,
		"heart_wind":wind if kind=="mother_furnace" else 0.0,
		"bud":1.0 if d.boss_bud_active else float(d.boss_regen_tick)/maxf(1,d.boss_regen_max),
		"sealed":d.boss_cauterize_end>d.clock,
	}

func matron_joint(part:int,bud:bool=false)->Vector2:
	var pose=matron_pose()
	return EnemyDraw.matron_transform(MATRON_FEET,MATRON_SCALE,time,pose)*EnemyDraw.matron_anchor(part,pose,bud)

func matron_part_at(p:Vector2)->int:
	if p.distance_to(matron_joint(5))<54:return 5
	var pose=matron_pose()
	var muzzle=EnemyDraw.matron_transform(MATRON_FEET,MATRON_SCALE,time,pose)*EnemyDraw.matron_muzzle(pose)
	var elbow=2.0*matron_joint(4)-muzzle
	if p.distance_to(Geometry2D.get_closest_point_to_segment(p,muzzle,elbow))<41:return 4
	return -1

const SPIRE_FEET=Vector2(1140,674)

func spire_joint(part:int)->Vector2:
	var u:Dictionary=d.targets[0]
	var wind:float=1.0-float(u.windup)/maxf(1.0,u.windup_max) if u.windup>0 else 0.0
	var xf:=EnemyDraw.priest_transform(SPIRE_FEET+Vector2(60,510)*moments.fall(),1.0,time,enemy_flash[0],wind)
	return xf*EnemyDraw.priest_joints(time,wind)[part-4]

func spire_part_at(p:Vector2)->int:
	for i in 2:
		var delta=p-spire_joint(4+i)
		if i==0 and absf(delta.x)<103 and delta.y>=-85 and delta.y<21:return 4
		if i==1 and absf(delta.x)<75 and absf(delta.y)<63:return 5
	return -1

func draw_spire_priest():
	var u:Dictionary=d.targets[0]
	var wind=1.0-float(u.windup)/maxf(1.0,u.windup_max) if u.windup>0 else 0.0
	var loss=moments.fall()
	var broken=4 if 4 in d.torn else (5 if 5 in d.torn else -1)
	var growth=1.0 if d.boss_bud_active else float(d.boss_regen_tick)/maxf(1,d.boss_regen_max)
	var feet=SPIRE_FEET+camera+Vector2(60,510)*loss
	enemy_draw.draw_priest(self,feet,1.0,time,{"hit":enemy_flash[0],"wind":wind,"kind":u.windup_kind,
		"broken":broken,"side":d.side,"bud":growth,"sealed":d.boss_cauterize_end>d.clock})
	var center=feet+Vector2(-10,-220)
	VfxDraw.draw_enemy_statuses(self,d,0,center,1.15,time,_vfx_opts())
	var lunge=flash("wound",.41)+flash("guard",.41)
	if lunge>0:
		var dst_p=HERO-Vector2(0,125)
		PartVfx.draw_boss_lunge_strike(self,feet+Vector2(-184,-351),dst_p,lunge,Color("72f2eb"),"spire",time)
		VfxDraw.draw_hit_splatter(self,dst_p,lunge,Color("86f7eb"),time,175.0)

const CREATOR_FEET=Vector2(1200,670)
const CREATOR_SCALE=.323

func creator_pose()->Dictionary:
	var b:Dictionary=d.targets[0]
	var wind=1.0-float(b.windup)/maxf(1,b.windup_max) if b.windup>0 else 0.0
	return {
		"injury":EnemyDraw.injury(b),"phase":d.boss_phase,"kind":d.boss_swap_kind,"side":d.side,"locked":d.boss_native_locked,
		"hit":enemy_flash[0],"arm_broken":4 in d.torn,"heart_broken":5 in d.torn,
		"arm_wind":wind if b.windup_kind=="creator_barrage" else 0.0,
		"heart_wind":wind if b.windup_kind=="creator_heart" else 0.0,
		"attach":smoothstep(0,.42,ago("creator_swap")),
		"opening":smoothstep(0,.55,ago("hijack")) if d.boss_phase==3 else 0.0,
	}

func creator_joint(part:int)->Vector2:
	var pose=creator_pose()
	var xf=EnemyDraw.creator_transform(CREATOR_FEET,CREATOR_SCALE,time,pose)
	return xf*EnemyDraw.creator_anchor(part,time,pose)

func creator_part_at(p:Vector2)->int:
	var pose=creator_pose()
	var xf=EnemyDraw.creator_transform(CREATOR_FEET,CREATOR_SCALE,time,pose)
	if p.distance_to(xf*EnemyDraw.CREATOR_CHEST)<48:return 5
	var arm=xf*EnemyDraw.creator_arm_xf(time,pose)
	var closest=Geometry2D.get_closest_point_to_segment(p,arm.origin,arm*Vector2(-535,526))
	return 4 if p.distance_to(closest)<49 else -1

func main_arm_detached()->bool:
	if d.zone!="chamber" or d.room!="H":return false
	if d.grafted_active:return true
	# 夺回后若主臂立刻发动，优先显示玩家的新一击。
	return d.grafted_reclaimed and ago("reclaim")<.38 and ago("slot0")>ago("reclaim")

func draw_reverse_graft(shoulder:Vector2):
	var pose=creator_pose()
	var xf=EnemyDraw.creator_transform(CREATOR_FEET+camera,CREATOR_SCALE,time,pose)
	var palm=xf*EnemyDraw.CREATOR_PALM
	var progress=smoothstep(0,.54,ago("reverse_graft")) if d.grafted_active else reclaim_progress*(1.0-smoothstep(0,.38,ago("reclaim")))
	var pos=shoulder.lerp(palm,progress)-Vector2(0,154*sin(progress*PI))
	var turn=progress*2.39
	var scale=lerpf(.61,.79,progress)
	var strike=0.0
	if d.grafted_active:
		strike=sin(PI*clampf(ago("graft_strike")/.36,0,1))
		turn+=strike*.47
		cord(shoulder,palm,lerpf(154,58,smoothstep(.54,.84,ago("reverse_graft"))),Color("f4ca72"),2.3,fposmod(time*1.2,1.0))
		glow(palm,74,Color("ffca665e"))
		cut(palm.x+76,palm.y-108,234,48,Color("160e08ee"),H,8)
		meter(palm.x+90,palm.y-73,206,7,float(d.grafted_shell)/maxf(1,d.grafted_max_shell),H)
		txt("击破嫁接壳 · 夺回主臂 %d"%d.grafted_shell,palm.x+193,palm.y-85,15,H,1)
	else:
		glow(pos,84,Color(A,.48))
	var arm_xf=Transform2D(turn,Vector2.ONE*scale,0,pos)
	stolen_arm.draw_transferred_arm(self,d.grafted_part,arm_xf,time,d.effects.get(d.grafted_slot,{}),strike)
	if flash("graft_backfire",.5)>0:glow(palm,120,Color(ROSE,.8*flash("graft_backfire",.5)))

func draw_creator_boss():
	var pose=creator_pose()
	var core=creator_joint(5)+camera
	if pose.opening>0:
		for i in 3:
			var anchor=Vector2(1620,122+176*i)
			var tint=ROSE if d.hijack_active else A
			var f=fposmod(time*1.15+i*.33,1.0)
			cord(core,core.lerp(anchor,pose.opening),40+24*i,Color(tint,.68),3.0,f if d.hijack_active else 1.0-f)
	enemy_draw.draw_creator(self,CREATOR_FEET+camera,CREATOR_SCALE,time,pose)
	if d.hijack_active:
		var hp_to=HERO+Vector2(17,-169)+camera
		cord(core,hp_to,-82,ROSE,3.5,fposmod(time*1.7,1.0))

func draw_chamber_unit(unit:Dictionary,sp:int,p:Vector2,sc:float,hit:float,wind:float,index:int=-1):
	match sp:
		0:
			if index>=0:
				var xf=EnemyDraw.angel_transform(p,sc,time,hit,wind)
				angel_joints[index]=xf*EnemyDraw.ANGEL_HINGE-camera
			enemy_draw.draw_fission_angel(self,unit,p,sc,time,hit,wind,index<0)
		1,2,3:enemy_draw.draw_chamber_court(self,sp,unit,p,sc,time,hit,wind,index<0)
		_:enemy_draw.draw_bell_chassis(self,sp,unit,p,sc,time,hit,wind)

func sovereign_wind() -> float:
	if d.targets.is_empty():return 0.0
	var w:=int(d.targets[0].get("windup",0))
	var wm:=maxi(1,int(d.targets[0].get("windup_max",1)))
	return (1.0-float(w)/float(wm)) if w>0 else 0.0

func sovereign_feet(wind:float) -> Vector2:
	var lunge=flash("wound",.41)+flash("guard",.41)
	return SOVEREIGN_FEET+Vector2(80,380)*moments.fall()+Vector2(wind*22.0-lunge*112.0,0)

func sovereign_joint(part:int,aim:bool=false) -> Vector2:
	var wind:=sovereign_wind()
	return enemy_draw.sovereign_joint_world(part,sovereign_feet(wind),SOVEREIGN_SCALE,time,enemy_flash[0],wind,aim)

func variant_boss_wind() -> float:
	if d.targets.is_empty():return 0.0
	var w:=int(d.targets[0].get("windup",0))
	var wm:=maxi(1,int(d.targets[0].get("windup_max",1)))
	return (1.0-float(w)/float(wm)) if w>0 else 0.0

func variant_boss_feet(wind:float) -> Vector2:
	var lunge=flash("wound",.41)+flash("guard",.41)
	return SOVEREIGN_FEET+Vector2(80,380)*moments.fall()+Vector2(wind*20.0-lunge*110.0,0)

func variant_boss_joint(part:int) -> Vector2:
	var wind:=variant_boss_wind()
	return enemy_draw.variant_boss_joint_world(d.boss_variant,part,variant_boss_feet(wind),0.96,time,enemy_flash[0],wind)

func draw_variant_boss_unit():
	var wind:=variant_boss_wind()
	var feet:Vector2=variant_boss_feet(wind)+camera
	var lunge=flash("wound",.41)+flash("guard",.41)
	enemy_draw.draw_variant_boss(self,d.boss_variant,feet,0.96,time,{
		"hit":enemy_flash[0],"wind":wind,"side":d.side,
		"arm_broken":4 in d.torn,"core_broken":5 in d.torn,
	})
	var main=feet+Vector2(-24,-290)
	VfxDraw.draw_enemy_statuses(self,d,0,main,1.18,time,_vfx_opts())
	# 新首领专属机制状态徽记
	var badge_txt:=""
	var badge_col:=H
	match d.boss_variant:
		"abyssal_whale":
			badge_txt="深海潮压 %d%%"%d.whale_tide_pressure
			badge_col=Color("4ce8e0")
		"iron_lung":
			if d.clock<d.butcher_overheat_end:
				badge_txt="过热破甲窗口（易伤+25% 破韧+35%）"
				badge_col=EMBER
			else:
				badge_txt="炉温 %d%%"%d.butcher_heat
				badge_col=H
		"thousand_eye":
			if d.eye_core_exposed:
				badge_txt="眼核暴露（易伤+20%）"
				badge_col=LIME
			else:
				badge_txt="折镜反伤 ×%d"%d.eye_mirror_charges
				badge_col=Color("a6ff5e")
		"janus_split":
			if d.janus_split_active:
				badge_txt="脊索分裂中 · 拆子体切断追击"
				badge_col=ROSE
		"rogue_sculptor":
			badge_txt="失控压力 %d%%"%d.rogue_pressure
			badge_col=Color("ff5c72")
		"black_lotus":
			if d.clock<d.lotus_heal_siphon_end:
				badge_txt="丹炉汲疗 · 业火 ×%d"%d.lotus_karma_stacks
				badge_col=Color("5ef0a8")
			else:
				badge_txt="黑莲业火 ×%d"%d.lotus_karma_stacks
				badge_col=Color("5ef0a8")
	if badge_txt!="":
		cut(main.x-130,main.y-92,260,30,Color("0b1018dd"),badge_col,6)
		txt(badge_txt,main.x,main.y-70,15,badge_col,1,true)
	if lunge>0:
		var dst_p=HERO-Vector2(0,125)
		var vspec:Dictionary=EnemyDraw.VARIANT_BOSS_SPECS.get(d.boss_variant,{})
		var vcol:Color=vspec.get("color",Color("c678ff"))
		VfxDraw.draw_slash(self,dst_p+Vector2(24,0),lunge,"blood",320.0,-0.1,true)
		PartVfx.draw_boss_lunge_strike(self,main,dst_p,lunge,vcol,"abyss",time)

func draw_endless_sovereign_boss():
	var wind:=sovereign_wind()
	var feet:Vector2=sovereign_feet(wind)+camera
	var lunge=flash("wound",.41)+flash("guard",.41)
	enemy_draw.draw_endless_sovereign(self,feet,SOVEREIGN_SCALE,time,{
		"hit":enemy_flash[0],"wind":wind,"side":d.side,
		"arm_broken":4 in d.torn,"core_broken":5 in d.torn,
		"echo_mode":d.sovereign_phase_echo,
	})
	var main=feet+Vector2(-24,-290)
	VfxDraw.draw_enemy_statuses(self,d,0,main,1.18,time,_vfx_opts())
	if lunge>0:
		var dst_p=HERO-Vector2(0,125)
		VfxDraw.draw_slash(self,dst_p+Vector2(24,0),lunge,"blood",330.0,-0.1,true)
		PartVfx.draw_boss_lunge_strike(self,main,dst_p,lunge,Color("c678ff"),"abyss",time)

func draw_endless_unit(u:Dictionary, sp:int, p:Vector2, sc:float, hit_f:float, wind:float, idx:int):
	PartVfx.draw_endless_abyss_veil(self,Transform2D.IDENTITY,p,sc,time,float(maxi(0,idx))*0.27)
	var vz:=str(u.get("visual_zone",""))
	match vz:
		"reef":
			if sp==1:enemy_draw.draw_crab(self,u,p+Vector2(0,12),0.56*sc,time,hit_f,wind)
			else:enemy_draw.draw_split_reef(self,sp,u,p,sc,time,hit_f,wind)
		"furnace":
			match sp:
				0:enemy_draw.draw_hound(self,u,p+Vector2(0,18),0.82*sc,time,hit_f,wind,false)
				1:enemy_draw.draw_sentinel(self,u,p+Vector2(0,10),0.84*sc,time,hit_f,wind)
				2:enemy_draw.draw_spider(self,u,p+Vector2(0,18),0.94*sc,time,{"hit_f":hit_f,"wind":wind})
				_:enemy_draw.draw_pump_priest(self,u,p,sc,time,hit_f,wind)
		"spire":
			enemy_draw.draw_spire(self,sp,u,p,sc,time,hit_f,wind)
		"chamber":
			draw_chamber_unit(u,sp,p,sc,hit_f,wind,idx)
		_:
			if sp==2:enemy_draw.draw_sacred_seraph(self,sp,u,p,sc,time,hit_f,wind)
			else:enemy_draw.draw_bell_chassis(self,sp,u,p,sc,time,hit_f,wind)

func draw_chamber_flow():
	var reversal=flash("reverse_surge",1.45) if d.hijack_reversed else 0.0
	var pulse=pow(maxf(0.0,sin(time*4.5)),5.0)
	glow(Vector2(798,290),275,Color("ffda83",.08+.11*pulse+.36*reversal),.87)
	if not d.hijack_active and reversal<=0:return
	# 以背景两根主动脉的中心线为路径。接管时向外，成功倒灌后回流。
	var tone=A if reversal>0 else ROSE
	for side in [-1,1]:
		var start=Vector2(800+side*131,222)
		var c1=Vector2(800+side*261,267)
		var c2=Vector2(800+side*422,293)
		var end=Vector2(800+side*599,67)
		for i in 9:
			var f=fposmod(i/9.0+time*(1.25 if reversal>0 else .65),1.0)
			var pt=start.bezier_interpolate(c1,c2,end,1.0-f if reversal>0 else f)
			var strength=sin(f*PI)*(minf(1,reversal*4) if reversal>0 else 1)
			glow(pt,29,Color(tone,.72*strength))
			disk(pt,3.5,Color(H,.86*strength))

func _set_bg_layer(tex:Texture2D,rect_area:Rect2,zone_key:String,for_map:bool=false):
	if tex==null:
		if bg_layer!=null:bg_layer.visible=false
		return
	if DisplayServer.get_name()=="headless":
		draw_texture_rect(tex,rect_area,false,Color.WHITE)
		return
	if bg_layer==null:
		bg_layer=Sprite2D.new()
		bg_layer.centered=false
		bg_layer.show_behind_parent=true
		bg_layer.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		bg_mat=ShaderMaterial.new()
		bg_mat.shader=DepthStage.SHADER
		bg_layer.material=bg_mat
		add_child(bg_layer)
		if not remains.is_empty():move_child(bg_layer,remains[0].get_index())
	bg_layer.visible=true
	var depth_ok:=false
	var stage_paths:Array=[]
	var stage_mode:=0
	if zone_key=="reef":
		stage_paths=DepthStage.CANAL
		stage_mode=2
	elif zone_key=="bell":
		stage_paths=DepthStage.BELL
		stage_mode=3
	elif zone_key=="furnace":
		stage_paths=DepthStage.FURNACE
		stage_mode=4
	elif zone_key=="spire":
		stage_paths=DepthStage.SPIRE
		stage_mode=3
	if not stage_paths.is_empty() and landscape.load_planes(stage_paths):
		landscape.bind_planes(bg_mat,tex,stage_mode)
		landscape.animate(bg_mat,elapsed if for_map else time,not for_map)
		tex=landscape.planes[0]
	else:
		bg_mat.set_shader_parameter("landscape",0)
	if zone_key=="chamber":
		var layers:=EnemyDraw.CHAMBER_LAYERS
		var far_tex:Texture2D=enemy_draw.tex(EnemyDraw.DEPTH_DIR+layers[0]+".png")
		var mid_tex:Texture2D=enemy_draw.tex(EnemyDraw.DEPTH_DIR+layers[1]+".png")
		var front_tex:Texture2D=enemy_draw.tex(EnemyDraw.DEPTH_DIR+layers[2]+".png")
		if far_tex and mid_tex and front_tex:
			tex=far_tex
			depth_ok=true
			bg_mat.set_shader_parameter("middle",mid_tex)
			bg_mat.set_shader_parameter("foreground",front_tex)
			var view:=Vector2(sin(elapsed*0.61),cos(elapsed*0.84))*0.6
			if for_map:view=(mouse-Vector2(800,450)).clamp(Vector2(-800,-450),Vector2(800,450))/Vector2(800,450)
			bg_mat.set_shader_parameter("parallax",view)
	bg_mat.set_shader_parameter("layered",depth_ok)
	bg_layer.texture=tex
	bg_layer.position=rect_area.position
	var tsz:Vector2=tex.get_size()
	bg_layer.scale=Vector2(rect_area.size.x/maxf(1.0,tsz.x),rect_area.size.y/maxf(1.0,tsz.y))
	var g:Dictionary=ZONE_BG_GRADES.get(zone_key,ZONE_BG_GRADES["reef"])
	bg_mat.set_shader_parameter("exposure",float(g["exposure"])*(0.78 if for_map else 1.0))
	bg_mat.set_shader_parameter("shadow_lift",float(g["shadow_lift"]))
	bg_mat.set_shader_parameter("contrast",float(g["contrast"]))
	bg_mat.set_shader_parameter("saturation",float(g["saturation"]))
	bg_mat.set_shader_parameter("haze_color",g["haze_color"])
	bg_mat.set_shader_parameter("haze_strength",float(g["haze_strength"])*(0.45 if for_map else 1.0))
	bg_mat.set_shader_parameter("vignette",float(g["vignette"]))
	bg_mat.set_shader_parameter("top_hud_dim",0.0 if for_map else float(g["top_hud_dim"]))

func _warning_priority() -> bool:
	if d.has_boss_windup() or d.has_elite_windup() or _counter_charging():
		return true
	for t in d.targets:
		if int(t.get("windup",0))>0 and int(t.windup)<=65:
			return true
	return d.next_hit>d.clock and d.next_hit-d.clock<=55

func draw_targets():
	PartVfx.mild_gore=mild_gore
	overhead_positions.clear()
	angel_joints.clear()
	var is_bell=d.zone=="bell"
	var is_furnace=d.zone=="furnace"
	var is_spire=d.zone=="spire"
	var is_chamber=d.zone=="chamber"
	var is_endless=d.zone=="endless"
	var bg_chapter:=Fight.scene_chapter(d.zone,d.run_depth)
	var stage_bg=bell_bg if bg_chapter=="bell" and bell_bg else curtain
	var bg_tex:Texture2D=null
	var bg_rect:=Rect2(0,0,1600,900)
	var bg_zone:String="reef"
	if bg_chapter=="spire":
		bg_tex=enemy_draw.tex(EnemyDraw.SPIRE_BG)
		bg_rect=Rect2(0,-45,1600,900)
		bg_zone="spire"
	elif bg_chapter=="furnace":
		bg_tex=enemy_draw.tex(EnemyDraw.FOUNDRY_BG)
		bg_rect=Rect2(0,-41,1600,900)
		bg_zone="furnace"
	elif bg_chapter=="chamber":
		bg_tex=enemy_draw.tex(EnemyDraw.CHAMBER_BG)
		bg_rect=Rect2(0,-43,1600,900)
		bg_zone="chamber"
	elif stage_bg:
		bg_tex=stage_bg
		bg_rect=Rect2(0,-130 if bg_chapter=="bell" else 0,1600,900)
		bg_zone="bell" if bg_chapter=="bell" else "reef"
	_set_bg_layer(bg_tex,bg_rect,bg_zone,false)
	# 裂隙独立于章节房间表。未知房间也要继续绘制敌人与锁定标记。
	var fog:Color=Color("d484ff")
	if d.room!="X":
		if is_chamber:fog=Color("f2cf84")
		elif is_endless:fog=Color("d46cff")
		elif is_spire:fog={"A":Color("7df2d6"),"B":Color("b28cff"),"C":Color("58e0c8"),"D":Color("a086ff"),"F":Color("72f0c4"),"G":Color("c78bff"),"H":Color("9e7cff")}.get(d.room,Color("7df2d6"))
		elif is_furnace:fog={"A":EMBER,"B":ROSE,"C":Color("ff7c44"),"D":EMBER,"F":R,"G":ROSE,"H":R}.get(d.room,EMBER)
		elif is_bell:fog={"A":H,"B":Color("7ab2c4"),"C":ROSE,"D":H,"F":EMBER,"G":Color("c89246"),"H":R}.get(d.room,H)
		else:fog={"A":A,"B":EMBER,"C":LIME,"D":A,"F":ROSE,"G":LIME,"H":R}.get(d.room,A)
	if is_chamber:
		draw_chamber_flow()
	elif is_endless:
		glow(Vector2(840,340),760,Color("b44cff26"),.38)
		for gi in 10:
			var rx=120+gi*150+sin(time*1.1+gi)*26
			var ry=660-fposmod(time*.48+gi*.17,1.0)*420
			disk(Vector2(rx,ry),3.0,Color("e29cffaa"))
	elif is_bell:
		glow(Vector2(760,90),680,Color(.78,.86,.94,.11+.03*sin(time*.8)),.55)
		draw_bell_pendulum()
	elif is_spire:
		var surge=clampf(1.0-float(d.next_tide-d.clock)/120.0,0.0,1.0) if d.next_tide>=0 else 0.0
		glow(Vector2(805,356),640,Color("71ffe8",.055+.19*surge),.40)
		for bi in 14:
			var bx=85+bi*110+sin(time*1.4+bi)*22
			var bf=fposmod(time*.55+bi*.21,1.0)
			var by=676-bf*220
			glow(Vector2(bx,by),16,Color("7ef5d8",(1.0-bf)*.35))
			disk(Vector2(bx,by),3.2,Color("d8b8ff",(1.0-bf)*.7))
	elif is_furnace:
		var surge=clampf(1.0-float(d.next_pool-d.clock)/120.0,0.0,1.0) if d.next_pool>=0 else 0.0
		glow(Vector2(810,592),760,Color(EMBER,.10+.48*surge),.16)
		for stream in [625,744,875,984]:
			glow(Vector2(stream,581),86,Color(EMBER,.18+surge*.55),.48)
			for bi in 5:
				var bf=fposmod(time*.86+bi*.21+stream*.03,1.0)
				var spark=Vector2(stream+sin(bi*3.4+stream+time)*bf*56,581-bf*(38+surge*94))
				disk(spark,1.5+surge,Color(H,(1.0-bf)*.78))
	else:
		glow(Vector2(760,90),620,Color(1,.92,.72,.11+.04*sin(time*.8)),.55)
	glow(Vector2(1176,540),650,Color(fog,.20),.44)
	for i in 30:
		var a=fposmod(i*.37+time*.24,1.0)
		var air=Vector2(60+i*51+16*sin(time*1.6+i),670-a*460)
		glow(air,9+i%5,Color(fog,sin(a*PI)*.28))
		disk(air,1.8,Color(H,sin(a*PI)*.65))
	var shadow_p:=Vector2(hero_feet.x,HERO.y)
	if current_skeleton()=="crawler":
		glow(shadow_p+Vector2(-42,0),255,Color(BLACK,.9),.105)
	else:
		glow(shadow_p,205,Color(BLACK,.9),.105)
	draw_ground_fx()
	if d.room=="H":
		var base_camera=camera
		camera+=Vector2(6,-1)*_flinch(0)
		if moments.fallen:
			var impact=sin(PI*clampf(moments.fall_time/0.27,0.0,1.0))
			camera+=Vector2(28,-7)*impact
			if is_furnace or is_chamber:camera+=Vector2(72,535)*moments.fall()
		if d.boss_variant!="":
			draw_variant_boss_unit()
		elif is_furnace:
			var pose=matron_pose()
			enemy_draw.draw_matron(self,d.targets[0],MATRON_FEET+camera,MATRON_SCALE,time,pose)
			VfxDraw.draw_enemy_statuses(self,d,0,MATRON_FEET+camera+Vector2(-20,-210),1.15,time,_vfx_opts())
			if d.matron_fuse_state=="grabbing":
				var grab_p=pose.grab_prog
				var sock_w=EnemyDraw.matron_transform(MATRON_FEET+camera,MATRON_SCALE,time,pose)*EnemyDraw.MATRON_NEAR+Vector2(212,-42)
				cut(sock_w.x-120,sock_w.y-46,240,42,Color("1a0a06ee"),H,8)
				meter(sock_w.x-106,sock_w.y-18,212,7,grab_p,H)
				txt("抓取猎犬 %.1fs · 破韧/拆兽颚"%(d.matron_grab_tick*.01),sock_w.x,sock_w.y-26,14,H,1)
		elif is_spire:draw_spire_priest()
		elif is_chamber:
			draw_creator_boss()
			VfxDraw.draw_enemy_statuses(self,d,0,CREATOR_FEET+camera+Vector2(-20,-240),1.18,time,_vfx_opts())
		elif is_endless:draw_endless_sovereign_boss()
		elif is_bell:draw_bell_overseer()
		else:draw_warden_boss()
		camera=base_camera
		if not moments.fallen and (is_furnace or is_spire) and (d.boss_bud_active or d.boss_regen_tick>0 or d.boss_cauterize_end>d.clock):
			var bud_p=Vector2(1015,435)+camera
			if is_spire:
				var joint=spire_joint(4 if 4 in d.torn else 5)+camera
				bud_p=joint+Vector2(181,36)
				ln(joint+Vector2(35,0),bud_p-Vector2(54,0),Color(A,.7),1.5)
			else:
				var joint=matron_joint(4 if 4 in d.torn else 5,true)+camera
				bud_p=joint+Vector2(-155,-40)
				ln(joint-Vector2(32,0),bud_p+Vector2(54,0),Color(EMBER,.7),1.5)
			var bud_col=Color("9c7cff") if is_spire else ROSE
			if d.boss_bud_active:
				var bar_y=bud_p.y
				meter(bud_p.x-54,bar_y,108,8,float(d.boss_bud_shell)/maxf(1.0,d.boss_bud_max_shell),bud_col)
				txt("灵视菌芽" if is_spire else "异化再生芽",bud_p.x,bar_y-8,15,H,1)
			elif d.boss_cauterize_end>d.clock:
				glow(bud_p,64,Color(EMBER,.52))
				txt("残肢焦封 %.1fs"%((d.boss_cauterize_end-d.clock)*.01),bud_p.x,bud_p.y-36,15,EMBER,1)
			elif d.boss_regen_tick>0:
				var prog=clampf(float(d.boss_regen_tick)/maxf(1.0,float(d.boss_regen_max)),0.0,1.0)
				glow(bud_p,36+prog*38,Color(bud_col,.35+prog*.35))
				meter(bud_p.x-54,bud_p.y-46,108,7,prog,bud_col)
				txt("再生芽 %d%%"%int(prog*100),bud_p.x,bud_p.y-54,14,bud_col,1)
		# 首领战二阶段召唤随从与头顶条
		for i in range(1,d.creatures.size()):
			if not d.active(i):continue
			var sp_pos=point(i)+camera+Vector2(12*_flinch(i),6*sin(time*3+i))
			var sp_wind=clampf(1.0-float(d.targets[i].get("windup",0))/maxf(1.0,float(d.targets[i].get("windup_max",1))),0.0,1.0) if int(d.targets[i].get("windup",0))>0 else 0.0
			if d.zone=="reef" and d.creatures[i]==1:
				enemy_draw.draw_crab(self,d.targets[i],sp_pos+Vector2(0,10),0.50,time,enemy_flash[i],sp_wind)
			elif d.zone=="reef" and d.creatures[i] in [0,2,3]:
				enemy_draw.draw_split_reef(self,d.creatures[i],d.targets[i],sp_pos,0.80,time,enemy_flash[i],sp_wind)
			elif is_furnace and d.creatures[i]==0:
				enemy_draw.draw_hound(self,d.targets[i],sp_pos+Vector2(0,22),0.66,time,enemy_flash[i],sp_wind,d.matron_fuse_state=="fused")
			elif is_furnace and d.creatures[i]==1:
				enemy_draw.draw_sentinel(self,d.targets[i],sp_pos,0.68,time,enemy_flash[i],sp_wind)
			elif is_furnace and d.creatures[i]==2:
				enemy_draw.draw_spider(self,d.targets[i],sp_pos+Vector2(0,18),0.72,time,{"hit_f":enemy_flash[i],"wind":sp_wind})
			elif is_furnace and d.creatures[i]==3:
				enemy_draw.draw_pump_priest(self,d.targets[i],sp_pos,0.78,time,enemy_flash[i],sp_wind)
			elif is_spire:
				enemy_draw.draw_spire(self,d.creatures[i],d.targets[i],sp_pos,0.78,time,enemy_flash[i],sp_wind)
			elif is_chamber:
				draw_chamber_unit(d.targets[i],d.creatures[i],sp_pos,.78,enemy_flash[i],sp_wind,i)
			elif is_endless:
				draw_endless_unit(d.targets[i],d.creatures[i],sp_pos,0.78,enemy_flash[i],sp_wind,i)
			else:
				enemy_draw.draw_bell_chassis(self,d.creatures[i],d.targets[i],sp_pos,0.78,time,enemy_flash[i],sp_wind)
			overhead_positions[i]=sp_pos
			VfxDraw.draw_enemy_statuses(self,d,i,sp_pos,0.80,time,_vfx_opts())
			var suid:=str(d.targets[i].get("uid",""))
			if suid!="":unit_last_pos[suid]=sp_pos
	else:
		# 精英修复/调律管路连线（从底盘实际挂点出发）
		for i in d.creatures.size():
			if d.active(i) and d.creatures[i]==3 and d.targets[i].shell>0:
				for j in d.creatures.size():
					if j!=i and d.active(j) and int(d.targets[j].get("row",0))==0:
						var sc_i:float=(0.72 if _row_slot(i)[0]==1 else 0.90)*(0.88 if d.targets.size()>=4 else 1.0)
						var src_zone:String=str(d.targets[i].get("visual_zone",d.zone)) if is_endless else d.zone
						if src_zone=="":src_zone=d.zone
						var src_p:Vector2=enemy_draw.skill_origin(src_zone,d.creatures[i],d.targets[i],point(i),sc_i)
						cord(src_p,point(j),72,ROSE if is_furnace else (H if is_bell else LIME),2.2,(d.clock%400)/400.)
						break
		# 严格按 squad.html 景深：先画所有后排（row==1），再画所有前排（row==0）
		var draw_order=[]
		for i in d.targets.size():
			if d.active(i) and _row_slot(i)[0]==1:draw_order.append(i)
		for i in d.targets.size():
			if d.active(i) and _row_slot(i)[0]==0:draw_order.append(i)
		for i in draw_order:
			var p=point(i)+camera+Vector2(0,5*sin(time*3+i))
			var lunge=flash("wound",.4)+flash("guard",.4)
			var w_cur=int(d.targets[i].get("windup",0))
			var w_max=maxi(1,int(d.targets[i].get("windup_max",1)))
			var wind=(1.0-float(w_cur)/float(w_max)) if w_cur>0 else 0.0
			p.x+=wind*22-lunge*54+maxf(enemy_flash[i]*14.0,_flinch(i)*13.0)
			var row_i=_row_slot(i)[0]
			var sc=0.90 if row_i==0 else 0.72
			if d.targets.size()>=4:sc*=.88
			overhead_positions[i]=p
			var nuid:=str(d.targets[i].get("uid",""))
			if nuid!="":unit_last_pos[nuid]=p
			var foot=p+Vector2(0,(144 if is_furnace and row_i==0 else 105)*sc)
			if d.zone=="reef" and row_i==1 and d.creatures[i]==2:
				glow(foot,165*sc,Color("bbd46855"),.18)
				for b in 8:
					var phase=fposmod(time*.66+b*.37,1.0)
					var bubble=foot+Vector2((b-3.5)*28,8-phase*58)*sc
					ring(bubble,2+phase*4,Color(LIME,.56*sin(phase*PI)),1.2)
			# squad.html 嫁接体紫环识别
			if _is_unit_grafted(i):
				draw_set_transform(foot,0,Vector2(1,.18))
				ring(Vector2.ZERO,90*sc,Color("ae91efcc"),2.6)
				draw_set_transform(Vector2.ZERO)
			# squad.html 锁定目标双层金环
			if d.victim()==i:
				glow(p,148*sc,Color("ffbb5248"))
				glow(foot,134*sc,Color("ffad3488"),.18)
				draw_set_transform(foot,0,Vector2(1,.18))
				ring(Vector2.ZERO,108*sc,H,3.0)
				ring(Vector2.ZERO,99*sc,Color(H,0.38),2.0)
				draw_set_transform(Vector2.ZERO)
			if is_furnace:glow(p,106*sc,Color(EMBER,.14))
			elif is_spire:glow(p,106*sc,Color("8d7eff28"))
			var draw_hit_f:float=maxf(enemy_flash[i],0.32*_flinch(i))*(1.0 if flash_on else 0.25)
			if d.zone=="reef" and d.creatures[i]==1:
				enemy_draw.draw_crab(self,d.targets[i],p+Vector2(0,12),0.56*sc,time,draw_hit_f,wind)
			elif is_furnace and d.creatures[i]==0:
				enemy_draw.draw_hound(self,d.targets[i],p+Vector2(0,18),0.82*sc,time,draw_hit_f,wind,false)
			elif is_furnace and d.creatures[i]==1:
				enemy_draw.draw_sentinel(self,d.targets[i],p+Vector2(0,10),0.84*sc,time,draw_hit_f,wind)
			elif is_furnace and d.creatures[i]==2:
				var u_sp:Dictionary=d.targets[i]
				var u_uid:=str(u_sp.get("uid",""))
				var sp_wkind:=str(u_sp.get("windup_kind",""))
				var sp_wrem:=int(u_sp.get("windup",0))
				var sp_wmax:=maxi(1,int(u_sp.get("windup_max",200)))
				var sp_shaking:=(sp_wkind=="spider_swarm" and sp_wrem>0 and (sp_wmax-sp_wrem)<=35)
				var sp_wind:float=float(wind) if sp_wkind=="spider_swarm" else (0.65 if (bool(d.spider_pending_second.get("active",false)) and str(d.spider_pending_second.get("host_uid",""))==u_uid) else float(wind)*0.3)
				var sac_states:=[0,0]
				var sac_ages:=[0.0,0.0]
				for sw in d.spider_swarms:
					if str(sw.get("host_uid",""))!=u_uid:continue
					var wn:=int(sw.get("wave_no",0))
					if wn>=0 and wn<2:
						var s_age:=maxf(0.0,float(d.clock-int(sw.get("released_at",d.clock)))*0.01)
						sac_states[wn]=1 if s_age<0.55 else 2
						sac_ages[wn]=s_age
				enemy_draw.draw_spider(self,u_sp,p+Vector2(0,18),0.94*sc,time,{"hit_f":draw_hit_f,"wind":sp_wind,"shaking":sp_shaking,"sac_states":sac_states,"sac_ages":sac_ages})
			elif is_furnace and d.creatures[i]==3:
				enemy_draw.draw_pump_priest(self,d.targets[i],p,sc,time,draw_hit_f,wind)
			elif is_spire:
				enemy_draw.draw_spire(self,d.creatures[i],d.targets[i],p,sc,time,draw_hit_f,wind)
			elif is_chamber:
				draw_chamber_unit(d.targets[i],d.creatures[i],p,sc,draw_hit_f,wind,i)
			elif is_endless:
				draw_endless_unit(d.targets[i],d.creatures[i],p,sc,draw_hit_f,wind,i)
			elif is_bell:
				enemy_draw.draw_bell_chassis(self,d.creatures[i],d.targets[i],p,sc,time,draw_hit_f,wind)
			else:
				enemy_draw.draw_split_reef(self,d.creatures[i],d.targets[i],p,sc,time,draw_hit_f,wind)
			VfxDraw.draw_enemy_statuses(self,d,i,p,sc,time,_vfx_opts())
	# 飞脱的可破拆器官与打击粒子（统一按 layer/species/graft 路由）
	for fl in flying_limbs:
		var alpha=clampf(fl.life*1.4,0.0,1.0)
		var bp=int(fl.part)
		if bp in [4,5]:
			if d.boss_variant!="" or is_spire or is_furnace or is_chamber or is_endless:
				enemy_draw.draw_flying_limb(self,fl)
			elif is_bell and overseer_tex:
				var r=OVERSEER_HAMMER if bp==4 else OVERSEER_PLATE
				draw_set_transform(fl.p,fl.rot,Vector2.ONE*.36)
				draw_texture_rect_region(overseer_tex,Rect2(-r.size*.5,r.size),r,Color(1,1,1,alpha))
				draw_set_transform(Vector2.ZERO)
			elif boss_tex:
				var r=WARDEN_DRILL if bp==4 else WARDEN_SHIELD
				draw_set_transform(fl.p,fl.rot,Vector2.ONE*.34)
				draw_texture_rect_region(boss_tex,Rect2(-r.size*.5,r.size),r,Color(1,1,1,alpha))
				draw_set_transform(Vector2.ZERO)
		else:
			enemy_draw.draw_flying_limb(self,fl)
	if blood_level>0 and debris_on and not warning_priority:
		for i in enemy_flash.size():
			if enemy_flash[i]>0.35 and i<d.targets.size() and d.active(i):
				var sf:float=enemy_flash[i] if blood_level>=2 else enemy_flash[i]*0.5
				VfxDraw.draw_hit_splatter(self,point(i)+Vector2(-12,-10),sf,Color("ff9aa4"),float(i)*1.3,165.0 if blood_level>=2 else 125.0)
	var particle_limit := 0 if not debris_on else (10 if warning_priority else (20 if frame_skills.size()>=5 else 40))
	for pi in range(maxi(0,fx_particles.size()-particle_limit),fx_particles.size()):
		VfxDraw.draw_vfx_particle(self,fx_particles[pi])

func current_aberration_tier()->int:
	if store==null:return 0
	var held:Array=trip.get("mutations",[])
	var z:=str(trip.get("zone","reef"))
	return store.recommended_aberration_tier(held.size(),z)

func current_skeleton()->String:
	if store==null:return "humanoid"
	return store.current_skeleton()

# 局部护膜覆盖角色外围，前弧单独响应格挡。
func _ward_glint(center:Vector2,radius:float,pulse:float,elem:String):
	if paused or inspect_drawer!="" or ended>=0 or not flash_on or warning_priority or center.y<330.0:
		return
	if ward_edge==null:
		ward_edge=ColorRect.new()
		ward_edge.mouse_filter=Control.MOUSE_FILTER_IGNORE
		ward_edge.material=ShaderMaterial.new()
		ward_edge.material.shader=WARD_EDGE_SHADER
		add_child(ward_edge)
	var r:=radius*0.78
	ward_edge.size=Vector2.ONE*r*2.46
	ward_edge.position=center+Vector2(radius*.065,0)-ward_edge.size*.5
	ward_edge.material.set_shader_parameter("guard",pulse)
	ward_edge.material.set_shader_parameter("clock_sec",time)
	ward_edge.material.set_shader_parameter("tone",Color("92c8c5") if elem=="cyan" else VfxDraw.element_color(elem,mild_gore or blood_level<=0))
	ward_edge.visible=true

func _counter_charging()->bool:
	return d.reversed_at>=0 and d.active(0)

func _draw_counter_mount(hand:Vector2):
	# 接驳时复用刚拆下的实际器官，保留原主臂轮廓。
	var charge=clampf(1.0-float(d.reversed_at-d.clock)/maxf(1,d.reversed_at-d.reverse_started),0.0,1.0)
	var socket=hand+Vector2(24,-4)
	var hub=socket+Vector2(83+7*sin(time*8),-14)
	glow(hub,80,Color(A,0.18+charge*0.14))
	ln(socket,hub,I,12)
	ln(socket,hub,G,5)
	if d.zone in ["bell","reef"]:
		var region=OVERSEER_HAMMER if d.zone=="bell" else WARDEN_DRILL
		var tex=overseer_tex if d.zone=="bell" else boss_tex
		var size=region.size*(145.0/region.size.x)
		draw_set_transform(hub,-0.14+0.05*sin(time*6),Vector2(-1,1))
		draw_texture_rect_region(tex,Rect2(-size*0.5,size),region)
		draw_set_transform(Vector2.ZERO)
	elif not stolen_mount.is_empty():
		var spec=enemy_draw.flying_limb_spec(d.zone,stolen_mount.species,stolen_mount.limb_part)
		var tex=enemy_draw.tex(spec.path)
		if tex!=null:
			var region:Rect2=spec.region
			if region.size==Vector2.ZERO:region=Rect2(Vector2.ZERO,tex.get_size())
			var size=region.size*(136.0/maxf(region.size.x,region.size.y))
			draw_set_transform(hub,-0.16+0.06*sin(time*6),Vector2(-1,1))
			draw_texture_rect_region(tex,Rect2(-size*0.5,size),region)
			draw_set_transform(Vector2.ZERO)
	disk(socket,13,I)
	ring(socket,12,G,3)
	arc(socket,17,-PI/2,-PI/2+TAU*maxf(0.001,charge),A,2.5)
	disk(socket,5,A)

func draw_body():
	super.draw_body()
	var base=diver.joints[0]
	if main_arm_detached():
		draw_reverse_graft(base)
	elif _counter_charging():
		_draw_counter_mount(base)
	if demo==0:
		VfxDraw.draw_slash(self,base+Vector2(88,-3),0.82,"steel" if blood_level<=0 else "blood",220.0,0.0)
	var hero_skel:String=current_skeleton()
	var is_crawler_hero:bool=hero_skel=="crawler"
	var is_hover_hero:bool=hero_skel=="hover"
	if d.molted:
		VfxDraw.draw_molt_shell(self,hero_feet-Vector2(0,152 if is_crawler_hero else (164 if is_hover_hero else 136)),198.0 if is_crawler_hero else 178.0,time)
	if d.ward>0:
		var center=hero_feet-Vector2(0,166 if is_crawler_hero else (178 if is_hover_hero else 149))
		var radius=214.0 if is_crawler_hero else 192.0
		var elem=VfxDraw.ward_element_for(d)
		var pulse=flash("guard",.38) if flash_on else 0.0
		VfxDraw.draw_ward_barrier(self,center,radius,time,pulse,elem,mild_gore or blood_level<=0)
		_ward_glint(center,radius,pulse,elem)
	if demo==2 and d.targets[0].weak>d.clock:
		for i in 13:glow(point(0)+Vector2(127*sin(i*17),70+38*sin(time*3+i)),94,Color(LIME,.28),.53)
	if blood_level>0 and debris_on and d.clock-d.flash_tick<52 and d.flash_part in [0,2]:
		var fp:=clampf(1.0-float(d.clock-d.flash_tick)/52.0,0.0,1.0)*(1.0 if blood_level>=2 else 0.5)
		VfxDraw.draw_hit_splatter(self,point(0),fp,ROSE if d.flash_part==0 else LIME,0.5,210.0 if blood_level>=2 else 155.0)
	if not d.spider_swarms.is_empty():
		enemy_draw.draw_spider_swarm(self,d.spider_swarms,overhead_positions,HERO,time,d.clock,false)

func heads_up():
	moments.draw(self,diver.joints[0])
	# 绘制于投射物、武器和跳字上方，冲刺期间也能读出蓄力时间。
	for cl in d.combo_links:
		var members=cl.get("members",[])
		for k in range(1,members.size()):
			var a=point(members[0])
			var b=point(members[k])
			ln(a,b,Color(R,.72),3)
			glow((a+b)*.5,20,Color(R,.4))
	hover_enemy=-1
	for i in overhead_positions:draw_enemy_overhead(i,overhead_positions[i])
	reef_hud()

func slot_detail(j):
	var lines=super.slot_detail(j)
	var sub=str(d.effects.get(j,{}).get("sub_action",""))
	if j==0 and (demo==0 or sub=="retract_bleed"):
		lines.append("收钻追加 14 点伤害，叠加 2 层流血。")
	if j==0 and sub=="devour_bone":
		lines.append("目标生命不高于 40% 时，追加 36 点伤害。")
	if j==0 and sub=="seeker_curve":
		lines.append("穿过前排后折拐追击后排（18 伤），按脐带塑形追加效果。")
	if j==1 and (demo==1 or sub=="molt_shell"):
		lines.append("首次反击额外获得 1 层蜕壳。")
	if j==1 and sub=="missile_vine":
		lines.append("拉近猎物时发射 2 枚微弹，加速主臂并强化下一次主臂攻击。")
	if j==5 and (demo==2 or sub=="mist_leap"):lines.append("落地在目标排留下腐蚀雾（+2 孢蚀与易伤），降低敌方修复量。")
	return lines

func _control(key,x,y,label,shortcut,tone,primary=false):
	var h=56 if primary else 38
	var box=Rect2(x,y,200,h)
	buttons[key]=box
	var over=box.has_point(mouse)
	var cy=y+h*.5
	if UiChrome.has_ui():
		var use_gold:bool=(primary and tone!=MUTED) or over
		var tint:=Color(1.16,1.12,1.04,1.0) if over else (Color(0.76,0.76,0.78,0.94) if tone==MUTED else Color.WHITE)
		UiChrome.draw_nine_slice(self,"btn_brass_gold" if use_gold else "btn_brass_dark",box,14.0 if primary else 11.0,0.22,tint)
	else:
		cut(x,y,200,h,I.lerp(tone,.21 if over else .09),tone if over or primary else M,7)
	if shortcut!="":
		rect(x+14,cy-12,52,24,Color(tone,.18))
		txt(shortcut,x+40,cy+6,16,tone,1)
	fitted(label,x+(128 if shortcut!="" else 100),cy+7,21 if primary else 17,tone,112 if shortcut!="" else 182,1)

func show_slot_controls():
	var remaining=d.vent_remaining()
	var release="充压中" if d.pressure<33 else "放压"
	if d.clock<d.until:release="暴走 %.1fs"%((d.until-d.clock)*.01)
	elif remaining>0:release="泄压 %.1fs"%(ceilf(remaining/10.0)*0.1)
	var ready=d.can_discharge()
	var locked_part=d.room=="H" and d.boss_native_locked
	var borrow="借招" if d.grafts.is_empty() else d.limb_name(d.grafts[0][0])
	_control("release",20,732,release,"空格",H if ready else MUTED,true)
	_control("target",20,795,"部位已锁定" if locked_part else ("切换部位" if d.room=="H" else "切换目标"),"" if locked_part else "Tab",MUTED if locked_part else P)
	if locked_part:buttons.erase("target")
	_control("assist",20,838,"自动接驳 "+("开" if automatic else "关"),"T",A if automatic else P)
	_control("borrow",1380,732,borrow,"E",MUTED if d.grafts.is_empty() else A,true)
	_control("speed",1380,795,"常速" if current_speed<1 else "快进","",P)
	_control("pause",1380,838,"暂停","Esc",P)
	if paused or ended>=0:return
	if buttons.release.has_point(mouse):
		skill_tip(120,"放压","空格   /   压力 %d%%"%d.pressure,["压力达到 33、66、%d 时分别开放一至三档。"%d.overload_threshold(),"释放全部压力，攻击全排。三档自动放压并进入暴走。"],H)
	elif buttons.borrow.has_point(mouse):
		skill_tip(1480,"借招","E   /   "+("自动接驳" if automatic else "手动接驳"),["破拆敌方器官后，在接驳时间内借用其招式。","等待可接驳的器官。" if d.grafts.is_empty() else "%s  ·  剩余 %.2f 秒"%[borrow,(d.grafts[0][1]-d.clock)*.01]],A)

func _player_tags():
	var tags=[]
	if d.clock<d.until:tags.append(["暴走 %.1fs"%((d.until-d.clock)*.01),H])
	if d.barrier!=null and d.clock<d.shield_end:tags.append(["反锯 %.1fs"%((d.shield_end-d.clock)*.01),A])
	if d.molt_stacks>0:tags.append(["蜕壳 ×%d"%d.molt_stacks,A])
	if d.clock<d.overclock_end:tags.append(["超频 %.2f×"%d.current_haste(),A])
	if d.effective_frenzy()>0:tags.append(["狂怒 ×%d"%d.effective_frenzy(),H])
	if d.mimic_stacks>0:tags.append(["拟态 ×%d"%d.mimic_stacks,H])
	if d.ichor_enabled and d.ichor>0.5:tags.append(["圣膏 %.0f"%d.ichor,LIME])
	if d.pustules>0:tags.append(["脓球 ×%d"%d.pustules,LIME])
	if d.eggs>0:tags.append(["储卵 ×%d"%d.eggs,LIME])
	for pair in [["blight","孢蚀"],["bleed","流血"],["burn","灼烧"],["fragile","脆化"]]:
		var n=int(d.player_statuses.get(pair[0],0))
		if n>0:tags.append([pair[1]+" ×"+str(n),ROSE])
	return tags

func _enemy_tags(t):
	var tags=[]
	if t.shield>0:tags.append(["护盾 %.0f"%t.shield,A])
	for pair in [["burn","灼烧",EMBER],["blood","流血",ROSE],["blight","孢蚀",LIME],["stasis","麻痹",A],["fragile","脆化",H],["brand_hex","咒印",ROSE]]:
		var n=roundi(t.get(pair[0],0))
		if n>0:tags.append([pair[1]+" ×"+str(n),pair[2]])
	for pair in [["marked","标记"],["weak","易伤"],["mech_vuln","机巧易伤"]]:
		if t.get(pair[0],0)>d.clock:tags.append([pair[1],H])
	for code in t.get("traits",{}):
		if code in Fight.ENEMY_TRAITS:tags.append([Fight.ENEMY_TRAITS[code][0]+" "+str(t.traits[code]),G])
	return tags

func _status_row(tags,left,limit,y=93,measure=false):
	var x=left
	for tag in tags:
		var w=ceilf(font.get_string_size(tag[0],HORIZONTAL_ALIGNMENT_LEFT,-1,15).x)+20
		if x+w>limit:
			x=left
			y+=27
		if not measure:
			rect(x,y,w,24,Color("071216f7"))
			rect(x,y,w,24,Color(tag[1],.12))
			rect(x,y,3,24,tag[1])
			txt(tag[0],x+11,y+18,15,tag[1])
		x+=w+6
	return y+24 if not tags.is_empty() else y

func _inspect_enemy(i):
	var t=d.targets[i]
	# 固定在两阵之间，避免压住相邻名牌和读条。
	var px:float=overhead_positions.get(i,point(i)).x
	var x=375 if px>850 else 295
	if px<750:x=830
	var y=295
	var tags=_enemy_tags(t)
	var bottom=_status_row(tags,0,323,92,true)
	cut(x,y,355,maxi(116,bottom)+12,Color("071419fb"),G,8)
	fitted(_unit_display_name(i),x+16,y+30,20,H,195)
	txt("%d / %d"%[t.hp,t.maximum],x+337,y+30,17,P,2)
	txt(d.limb_name(d.part_at(i))+"  ·  "+("韧性" if t.shell_stage>=2 else "甲壳")+" %d / %d"%[t.shell,t.max_shell],x+16,y+59,16,P)
	if t.windup>0:
		fitted("蓄力  ·  %s   %.1f 秒"%[t.windup_label,t.windup*.01],x+16,y+84,17,EMBER,320)
	else:
		txt("召唤随从" if d.room=="H" else ("当前目标" if i==d.victim() else "点击名牌锁定"),x+16,y+84,16,MUTED)
	if tags.is_empty():txt("暂无状态",x+16,y+111,16,MUTED)
	else:_status_row(tags,x+16,x+339,y+92)

func _portrait(pos,tone,player):
	glow(pos,80,Color(tone,.19))
	disk(pos,40,BLACK)
	ring(pos,38,G,1.8)
	ring(pos,32,Color(tone,.58),1.2)
	for i in 20:
		var axis=Vector2.from_angle(i*PI/10)
		ln(pos+axis*34,pos+axis*(42 if i%5==0 else 37),H if i%5==0 else G,2)
	if player:
		diver.icon(self,"helmet",pos,59)
	else:
		for i in 4:
			var a=i*PI/2
			arc(pos,20,a+.22,a+1.35,tone,3)
			var axis=Vector2.from_angle(a)
			ln(pos+axis*11,pos+axis*26,tone,2)
		core(pos,7,tone)

func _header_enemy_tags(tags:Array):
	# 顶栏仅占一行，完整状态可悬停查看，避免下压羁绊与战利品按钮。
	var shown=tags.duplicate()
	while _status_row(shown,1030,1492,93,true)>117:
		shown.pop_back()
		if _status_row(shown+[["+"+str(tags.size()-shown.size()),H]],1030,1492,93,true)<=117:
			shown.append(["+"+str(tags.size()-shown.size()),H])
			break
	_status_row(shown,1030,1492)
	if shown!=tags and Rect2(1030,93,462,24).has_point(mouse) and not paused and inspect_drawer=="":
		hover_enemy=d.victim()

func _combat_header():
	hud_band(0,128,Color("07151afa"),Color("061014df"))
	hud_band(128,100,Color("030a10ac"),Color("030a1000"))
	rect(0,126,1600,2,Color(G,.76))
	_portrait(Vector2(62,60),A,true)
	_portrait(Vector2(1538,60),R,false)
	var life=A if d.hp*4>d.max_hp else ROSE
	txt("深潜者",122,35,23,P)
	txt("护膜  %.0f"%d.ward,240,34,17,A)
	txt("%d / %d"%[d.hp,d.max_hp],570,35,23,life,2)
	gauge(122,46,448,13,d.hp/float(d.max_hp),life,10)
	txt("压力",122,83,16,H)
	gauge(172,72,333,7,d.pressure*.01,EMBER,3)
	txt("%d%%"%d.pressure,570,84,17,H,2)
	var tags_bottom=_status_row(_player_tags(),122,586)
	var i=d.victim()
	var t=d.targets[i]
	fitted(_unit_display_name(i),1030,35,23,P,250)
	txt("%d / %d"%[maxi(t.hp,0),t.maximum],1478,35,22,Color("ff9d87"),2)
	gauge(1030,46,448,13,float(t.hp)/t.maximum,Color("f46654"),10)
	var defense="已锁定 · 已夺他部" if (d.room=="H" and i==0 and d.boss_native_locked) else ("已破拆" if t.shell<=0 else ("韧性 %d"%t.shell if t.shell_stage>=2 else "甲壳 %d"%t.shell))
	if d.zone in ["spire","furnace"] and d.room=="H" and i==0 and d.boss_native_locked:
		defense="已破拆 · 已锁定"
	if d.zone=="chamber" and d.room=="H" and i==0 and d.boss_native_locked:
		defense=("韧性 %d"%t.shell if t.shell_stage>=2 else "替换甲 %d"%t.shell) if t.shell>0 else "已破拆 · 已锁定"
	txt(d.limb_name(d.part_at(i)),1030,83,16,H)
	gauge(1132,72,236,7,float(t.shell)/maxf(1,t.max_shell),G,5 if d.room=="H" else (4 if d.creatures[i]==3 else 3))
	txt(defense,1478,84,16,H,2)
	_header_enemy_tags(_enemy_tags(t))
	for side in [-1,1]:
		var x=800+side*195
		ln(Vector2(x,18),Vector2(x,106),Color(G,.38),1)
		rivet(Vector2(x,62),4)
		ln(Vector2(800+side*108,37),Vector2(800+side*169,37),G,1)
	txt(journey.zone_title(),800,47,32,H,1,true)
	var wave=("  ·  第 %d/%d 波"%[d.wave_idx,d.wave_total]) if d.wave_total>1 else ""
	var depth=journey.pressure_label()
	txt(depth+"  /  "+journey.room_name(d.room)+wave if demo<0 else TRIALS[demo]+"  ·  试样",800,80,18,P,1)
	txt("%02d : %02d"%[int(d.clock/6000),int(d.clock/100)%60],800,110,18,MUTED,1)
	return maxi(138,tags_bottom+10)

func _stage_notes(y):
	y+=18
	if d.room=="H" and demo<0 and not moments.fallen:
		var phase_txt=["一阶段","一阶段","二阶段","三阶段"][clampi(d.boss_phase,0,3)]
		if d.zone=="chamber":
			if d.hijack_active:fitted("三阶段 · 管路接管 %.1fs · 放压/破韧/借招倒灌！"%maxf(0,d.hijack_wind*.01),32,y,17,ROSE,515)
			elif d.hijack_reversed:fitted("三阶段 · 信号倒灌成功",32,y,17,A,515)
			elif d.grafted_active:fitted("二阶段 · 反向嫁接 (%d) · 击破夺回主臂"%d.grafted_shell,32,y,17,H,515)
			elif d.grafted_reclaimed:fitted("二阶段 · 已夺回主臂",32,y,17,A,515)
			else:fitted(phase_txt+" · 自断换装 [%s]"%{"mech":"机巧","bio":"虫群","sacred":"圣骸"}[d.boss_swap_kind],32,y,17,Color("f4ca72"),515)
		elif d.zone=="endless":
			fitted(phase_txt+" · 无尽深渊第 %d 层 · 回响「%s」"%[d.run_depth,Fight.echo_names(d.echo_modes)],32,y,17,Color("e29cff"),515)
		elif d.zone=="bell":
			fitted(phase_txt+" · "+("拆钟槌停震荡 · 留槌超频" if 4 not in d.torn else "钟槌已断 · 震荡解除"),32,y,17,G,515)
		elif d.zone in ["furnace","spire"]:
			var b_lbl="灵视菌芽" if d.zone=="spire" else "异化再生芽"
			if d.boss_bud_active:fitted("%s · 韧性 %d · 破芽爆伤160"%[b_lbl,d.boss_bud_shell],32,y,17,ROSE,515)
			elif d.boss_cauterize_end>d.clock:fitted("残肢焦封 · %.1f 秒内停长"%((d.boss_cauterize_end-d.clock)*.01),32,y,17,EMBER,515)
			elif d.boss_regen_tick>0:fitted("再生芽酝酿 %d%% · 灼烧/孢蚀/麻痹抑长"%int(d.boss_regen_tick*100/maxi(1,d.boss_regen_max)),32,y,17,ROSE,515)
			else:fitted(phase_txt+" · 拆肢后警惕"+b_lbl,32,y,17,G,515)
		else:
			fitted(phase_txt+" · 循环韧性可打断震荡",32,y,17,G,515)
		y+=29
	if not d.echo_modes.is_empty():
		var clocks:PackedStringArray=[]
		if d.next_bell>=0 and not (d.zone=="bell" and d.room=="H" and 4 in d.torn):clocks.append("钟 %.1f"%maxf(0,(d.next_bell-d.clock)*.01))
		if d.next_pool>=0:clocks.append("池 %.1f"%maxf(0,(d.next_pool-d.clock)*.01))
		if d.next_tide>=0:clocks.append(("逆潮" if d.tide_break_armed else "潮")+" %.1f"%maxf(0,(d.next_tide-d.clock)*.01))
		for timer in d.extra_timers:
			clocks.append("附"+str(Fight.ECHO_NAMES[timer.mode])+" %.1f"%maxf(0,(timer.due-d.clock)*.01))
		var origin:="深渊" if d.zone=="endless" else ("裂隙" if d.room=="X" else ("禁忌" if d.run_depth>=4 else "悬赏"))
		fitted(origin+" · "+Fight.echo_names(d.echo_modes)+"  /  "+" · ".join(clocks)+" 秒",32,y,17,H,515)
		y+=29
	elif d.zone=="bell" and d.next_bell>=0 and (d.room!="H" or 4 not in d.torn):
		txt("肋骨钟响  %.1f 秒  ·  机巧 -1.0s + 超频"%maxf(0,(d.next_bell-d.clock)*.01),32,y,17,H)
		y+=29
	elif (d.zone=="furnace" or d.echo_mode=="furnace") and d.next_pool>=0:
		txt("沸血地池  %.1f 秒  ·  引燃爆伤 +24"%maxf(0,(d.next_pool-d.clock)*.01),32,y,17,EMBER)
		y+=29
	elif (d.zone=="spire" or d.echo_mode=="spire") and d.next_tide>=0:
		txt(("神经潮汐已逆转  %.1f 秒  ·  清孢蚀震敌排" if d.tide_break_armed else "孢雾神经潮汐  %.1f 秒  ·  破拆可逆转")%maxf(0,(d.next_tide-d.clock)*.01),32,y,17,A if d.tide_break_armed else Color("d1b9ff"))
		y+=29
	if d.zone=="endless" and store.contract_active():
		txt("追猎契约  ·  "+Lab.part_name(int(store.data.hunt_contract.get("part",0))),32,y,16,H)
		y+=26
	# 10 号 §3.2：战斗中仅展示当前已激活的共鸣徽章（最多 5 枚，真实触发 0.25s 亮边脉冲）
	var act_res:Array=[]
	for item in d.active_resonances():
		if str(item.state)=="active":
			act_res.append(item)
			if act_res.size()>=5:break
	if not act_res.is_empty():
		var bx=32.0
		for item in act_res:
			var tr:Dictionary=d.resonance_triggers.get(str(item.id),{})
			var cnt=int(tr.get("count",0))
			var pulse_on=(cnt>0 and (d.clock-int(tr.get("last_tick",-9999)))<=25)
			var c:Color=item.color
			var label=str(item.name)+((" ×%d"%cnt) if cnt>0 else "")
			var bw=maxf(86.0,float(label.length())*14.5+16.0)
			rect(bx,y-14,bw,22,Color(c.r*0.24,c.g*0.24,c.b*0.24,0.86) if pulse_on else Color("08151ace"))
			ln(Vector2(bx,y-14),Vector2(bx+bw,y-14),H if pulse_on else Color(c,.75),2.0 if pulse_on else 1.0)
			ln(Vector2(bx,y+8),Vector2(bx+bw,y+8),H if pulse_on else Color(c,.75),2.0 if pulse_on else 1.0)
			txt(label,bx+bw*.5,y+2,13,H if pulse_on else c,1)
			bx+=bw+8.0
		y+=36
	if d.room=="G":
		for i in d.creatures.size():
			if d.active(i) and d.creatures[i]==3 and d.targets[i].shell>0:
				var repair_label={"bell":"调律修复","spire":"菌丝修复","furnace":"心泵修复","chamber":"法印修复"}.get(d.zone,"母虫修复")
				fitted(repair_label+"  %.1f 秒"%(maxf(0,float(d.targets[i].get("pipe_cd",0)))*.01)+(" · 优先拆心泵腺体" if d.zone=="furnace" else ""),32,y,17,H if d.zone=="bell" else LIME,510)
				y+=29
				break
	var headline=banner if ago("banner")<1.3 else (dispatch if d.clock<320 and demo<0 else "")
	if headline!="":
		fitted(headline,32,y,19,H if headline==banner else P,560)
		y+=29
	for msg in d.messages:
		if msg==headline:continue
		if y>282:break
		fitted(msg,32,y,16,MUTED,510)
		y+=25

func _boss_counter()->String:
	if d.boss_native_locked:return "破韧打断"
	return "破韧或拆部位打断"

func _swarm_counter()->String:
	var waves:=0
	for w in d.spider_swarms:
		if not w.swept and not w.hit:waves+=1
	var pending=bool(d.spider_pending_second.get("active",false))
	if waves>0:
		var action="空格放压" if d.can_discharge() else ("泄压中" if d.vent_remaining()>0 else "压力不足")
		return "幼虫 %d 拨 · "%waves+action+(" · 第二拨待发" if pending else "")
	if pending:return "第二拨待发 · 拆步足截断"
	for t in d.targets:
		if t.hp>0 and t.windup>0 and t.windup_kind=="spider_swarm":return "拆步足阻止产虫"
	return ""

func _incoming():
	var warns=d.active_warnings()
	var boss=not warns.is_empty() and warns[0].tier=="boss"
	if boss or _counter_charging():
		var col=R if boss else A
		var left=warns[0].remaining if boss else d.reversed_at-d.clock
		var duration=warns[0].duration if boss else d.reversed_at-d.reverse_started
		var title="首领  /  "+warns[0].label+"  ·  "+_boss_counter() if boss else d.limb_name(4)+" · 反击蓄力"
		cut(566,137,468,48,Color("120e10fa"),col,7)
		fitted(title,583,162,17,col,367)
		txt("%.1fs"%(left*.01),1016,162,18,P,2)
		gauge(583,170,433,6,1.0-float(left)/maxf(1,duration),col)
	else:
		var danger=d.next_hit-d.clock
		var warning="来袭"
		var tone=Color("ff957b")
		if not warns.is_empty() and int(warns[0].remaining)<danger:
			danger=warns[0].remaining
			warning=warns[0].label
			if warns[0].kind in ["combo_member","coordinated_combo"]:
				for target in d.targets:
					if target.get("uid","")==warns[0].combo_cancel_uid:
						warning="合击 · 打断"+d.species_name(target.species)
						break
			if warns[0].tier=="elite":
				tone=EMBER
				warning="精英 · "+warning
		if danger<9999:
			var label=warning+"    %.1f 秒"%maxf(0,danger*.01)
			var w=minf(374,font.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,18).x+42)
			cut(800-w*.5,135,w,33,Color("140f11ed"),tone,7)
			fitted(label,800,158,18,tone,w-22,1)

func reef_hud():
	_stage_notes(_combat_header())
	_incoming()
	if demo<0:
		LootUi.draw_combat_dock(self,buttons,mouse,trip,d,store,bag_pulse,bag_pulse_col,time)
	var swarm_hint=_swarm_counter()
	if swarm_hint!="" and hover_enemy<0 and not paused and inspect_drawer=="":
		cut(483,292,320,34,I,H,5)
		fitted(swarm_hint,643,315,16,H,300,1)
	if not d.grafts.is_empty() and not d.assisted and ended<0:
		txt("按 E 夺招  %.1f 秒"%((d.grafts[0][1]-d.clock)*.01),800,651,24,H,1)
	if demo>=0:btn("lab",32,282,215,44,"退出试样 · %.1f"%((1200-d.clock)*.01),H)
	show_slots()
	if hover_enemy>=0 and not paused and ended<0 and inspect_drawer=="":_inspect_enemy(hover_enemy)
	if loot_anim_active:
		LootUi.draw_loot_anim(self,diver,loot_anim,loot_anim_t,time)
		if bag_pulse>0.05:
			ring(LootUi.COMBAT_BAG_CENTER,26.0+(1.0-bag_pulse)*44.0,Color(bag_pulse_col,bag_pulse*0.85),2.6)
	if inspect_drawer!="":
		LootUi.draw_drawer(self,drawer_buttons,inspect_drawer,drawer_loot_page,mouse,trip,d,store,diver,enemy_draw,time)
	elif paused:
		buttons.clear()
		rect(0,0,1600,900,Color("050d16df"))
		txt("战 斗 暂 停",800,282,42,H,1,true)
		btn("pause",570,342,460,60,"继续战斗",A)
		btn("mute",570,416,460,56,"音效  "+("关  (M)" if _is_audio_muted() else "开  (M)"),P)
		if demo<0:
			btn("dock_loot",570,486,460,56,"查看本趟战利品与构筑状态",H)
			btn("menu",570,556,460,60,"回主界面 · 从本波起点续玩")
			btn("abort",570,630,460,60,"放弃本趟",R)
		else:btn("lab",570,486,460,60,"返回工坊")

func _preview_suffix(rm_key:String)->String:
	var pv:Dictionary=journey.room_preview(rm_key)
	var tag="  [追猎命中]" if bool(pv.get("has_hunt",false)) else ("  [错过追猎]" if bool(pv.get("misses_hunt",false)) else "")
	return str(pv.get("summary",""))+tag

func map_representative(key:String)->Dictionary:
	var room=key if key!="F" else ("F_C" if trip.path=="C" else "F_B")
	var waves:Array=trip.get("formations",{}).get(room,[])
	var units:Dictionary=trip.get("encounter_units",{})
	var choice:Dictionary={}
	var best=-1
	for wave in waves:
		for uid in wave:
			if not units.has(uid):continue
			var unit:Dictionary=units[uid]
			if key=="G" and journey.zone_id() in ["furnace","chamber"] and int(unit.species)==3:return unit
			var priority=1 if int(unit.species)==3 else 0
			if journey.zone_id()=="chamber" and int(unit.species)==0:priority+=3
			for limb in unit.get("limbs",[]):
				if limb.get("grafted",false):priority+=2
				if int(limb.get("drop_part",-1))==int(store.data.get("hunt",-2)):priority+=4
			if priority>best:
				choice=unit
				best=priority
	return choice

func map_draw():
	if page in ["start","fork","rest"]:
		journey.ensure_segment_frozen()
	for edge in ["AB","AC","BD","CD","DE","DF","EG","FG","GH"]:
		var a=TRACK[edge[0]]
		var b=TRACK[edge[1]]
		var done=edge[0] in trip.visited and edge[1] in trip.visited
		ln(a,b,I,16)
		ln(a,b,A if done else BR,6)
		ln(a,b,H,1)
		if edge[1] in options():disk(a.lerp(b,fposmod(elapsed*.5,1.)),6,H)
	for key in TRACK:
		var p=TRACK[key]
		var active=key in options()
		var tint=H if active else (A if key in trip.visited else MUTED)
		if active:glow(p,125,G,.78)
		disk(p,65,I)
		ring(p,63,tint,3)
		ring(p,56,BR,1)
		if key=="E":
			rect(p.x-6,p.y-29,12,58,LIME)
			rect(p.x-29,p.y-6,58,12,LIME)
		elif key=="H" and journey.boss_is_hidden():
			var bpulse:=0.55+0.45*sin(time*3.2)
			glow(p,96,Color("9a6bff",0.22+0.20*bpulse))
			disk(p,44,Color("160e26ee"))
			ring(p,44,Color("c89eff",0.65+0.25*bpulse),2.6)
			ring(p,32,Color("59e5db",0.45+0.20*bpulse),1.6)
			txt("？",p.x,p.y+15,44,H,1,true)
		elif key=="H" and str(trip.get("boss_variant",""))!="":
			enemy_draw.draw_variant_boss(self,str(trip.boss_variant),p+Vector2(0,48),0.15,time,{"miniature":true,"side":int(trip.side)})
		elif journey.zone_id()=="furnace":
			if key=="H":
				enemy_draw.draw_matron(self,{},p+Vector2(-9,50),.16,time,{"miniature":true})
			else:
				var unit=map_representative(key)
				match int(unit.get("species",0)):
					0:enemy_draw.draw_hound(self,unit,p,.21,time)
					1:enemy_draw.draw_sentinel(self,unit,p,.24,time)
					2:enemy_draw.draw_spider(self,unit,p,.26,time)
					3:enemy_draw.draw_pump_priest(self,unit,p,.41,time,0,0,true)
		elif journey.zone_id()=="spire":
			if key=="H":
				enemy_draw.draw_priest(self,p+Vector2(0,51),.21,time,{"miniature":true})
			else:
				var unit=map_representative(key)
				var species=int(unit.get("species",{"A":0,"B":1,"C":2,"D":0,"F":2,"G":3}.get(key,0)))
				enemy_draw.draw_spire(self,species,unit,p,.39,time,0,0,true)
		elif journey.zone_id()=="chamber" and key!="H":
			var unit=map_representative(key)
			var species=int(unit.get("species",0))
			var sc=[.32,.36,.36,.36][species]
			draw_chamber_unit(unit,species,p-Vector2(6,0) if species==0 else p,sc,0,0)
		elif journey.zone_id()=="endless":
			if key=="H":
				enemy_draw.draw_endless_sovereign(self,p+Vector2(4,54),.18,time,{"miniature":true,"echo_mode":"bell"})
			else:
				var unit=map_representative(key)
				var sp_e=int(unit.get("species",{"A":0,"B":1,"C":2,"D":0,"F":2,"G":3}.get(key,0)))
				if sp_e==2:enemy_draw.draw_spire(self,2,unit,p,.36,time,0,0,true)
				else:enemy_draw.draw_bell_chassis(self,sp_e,unit,p,.34,time)
		elif key=="H":
			if journey.zone_id()=="chamber":
				enemy_draw.draw_creator(self,p+Vector2(7,51),.065,time,{"miniature":true})
			elif journey.zone_id()=="bell" and overseer_tex:
				draw_set_transform(p+Vector2(0,4),0,Vector2.ONE*.145)
				draw_texture_rect_region(overseer_tex,Rect2(-OVERSEER_BODY.size*.5,OVERSEER_BODY.size),OVERSEER_BODY,Color.WHITE)
				draw_set_transform(Vector2.ZERO)
			elif boss_tex:
				draw_set_transform(p+Vector2(2,6),0,Vector2.ONE*.145)
				draw_texture_rect_region(boss_tex,Rect2(-WARDEN_BODY.size*.5,WARDEN_BODY.size),WARDEN_BODY,Color.WHITE)
				draw_set_transform(Vector2.ZERO)
			else:auger(p+Vector2(40,0),PI,87,.42,elapsed,0,false)
		else:
			var sp_idx=({"A":0,"B":0,"C":1,"D":1,"F":2 if trip.path=="C" else 0,"G":3}[key] if journey.zone_id()=="bell" else {"A":0,"B":1,"C":2,"D":0,"F":2 if trip.path=="C" else 1,"G":3}[key])
			if journey.zone_id()=="bell":enemy_draw.draw_bell_chassis(self,sp_idx,{"shell":0 if key in trip.visited else 1},p,.36,time)
			else:creature(sp_idx,p,.34,key in trip.visited)
		txt(journey.room_name(key),p.x,p.y+95,23,tint,1,true)
		if active:buttons[key]=Rect2(p-Vector2(77,72),Vector2(154,177))
		if key in trip.visited:txt("✓",p.x+45,p.y-43,25,A)
		var h_rooms:Array=trip.get("hunt_rooms",[])
		var mark_key=("F_B" if trip.path=="B" else "F_C") if key=="F" else key
		if (not h_rooms.is_empty() and (mark_key in h_rooms)) or (h_rooms.is_empty() and trip.goal=={"B":1,"C":2,"G":3}.get(key,-2)):
			txt("追猎",p.x+80,p.y-44,19,H)

func options():
	if page=="rest" and bool(trip.get("rift_open",false)) and not bool(trip.get("rift_cleared",false)):
		return ["E","F","X"]
	return {"start":["A"],"fork":["B","C"],"rest":["E","F"]}.get(page,[page])

func card(key,x,title,subtitle,tone):
	var area=Rect2(x,611,698,130)
	var selected=area.has_point(mouse) or (timeout>0 and auto_room()==key)
	cut(x,611,698,130,I.lerp(tone,.16 if selected else .04),tone if selected else M,14)
	rect(x+17,639,4,72,tone)
	txt(title,x+48,664,30,tone,0,true)
	fitted(subtitle,x+48,710,21,P,575)
	txt("›",x+652,696,49,tone,1)
	buttons["pick"+key]=area

func _draw():
	_draw_page()
	if review_open:ReportUI.draw(self,trip.last_review)
	if store.save_error!="":
		rect(340,812,920,52,Color("291312f5"))
		if pending_settle_retry:
			txt(store.save_error+" · 结算未切房",690,846,20,R,1)
			var rbtn=Rect2(1070,818,175,40)
			cut(rbtn.position.x,rbtn.position.y,rbtn.size.x,rbtn.size.y,Color("4a1c19f5"),R,10)
			txt("重试保存结算",rbtn.position.x+rbtn.size.x*0.5,rbtn.position.y+28,18,H,1,true)
			buttons["retry_settle"]=rbtn
		else:
			txt(store.save_error+" · 请重试当前操作",800,846,20,R,1)

func _draw_page():
	if page!="fight":ArmFusion.CoupledVfx.begin_frame(self)
	if ward_edge!=null:ward_edge.visible=false
	if page=="":
		if bg_layer!=null:bg_layer.visible=false
		return
	if page=="fight":
		super._draw()
		return
	buttons.clear()
	var bg_chapter:=Fight.scene_chapter(journey.zone_id(),int(trip.depth))
	var map_bg=bell_bg if bg_chapter=="bell" and bell_bg else curtain
	if bg_chapter=="chamber":map_bg=enemy_draw.tex(EnemyDraw.CHAMBER_BG)
	if bg_chapter=="furnace":map_bg=enemy_draw.tex(EnemyDraw.FOUNDRY_BG)
	if bg_chapter=="spire":map_bg=enemy_draw.tex(EnemyDraw.SPIRE_BG)
	_set_bg_layer(map_bg,Rect2(0,0,1600,900),bg_chapter,true)
	rect(0,0,1600,900,Color("0a142bad") if journey.zone_id()=="chamber" else (Color("120820b2") if journey.zone_id()=="endless" else (Color("1a090cad") if journey.zone_id()=="furnace" else (Color("0a1118ad") if journey.zone_id()=="bell" else Color("07151ab2")))))
	rect(0,0,1600,129,Color("081015e9"))
	txt(journey.zone_title(),68,67,40,H,0,true)
	var zone_note="   ·   回响循环 · 追猎契约" if journey.zone_id()=="endless" else ("   ·   反向嫁接 · 三阶段终战" if journey.zone_id()=="chamber" else ("   ·   神经潮汐" if journey.zone_id()=="spire" else ("   ·   沸血地池" if journey.zone_id()=="furnace" else ("   ·   肋骨钟摆" if journey.zone_id()=="bell" else ""))))
	fitted((("无尽   /   第 %d 层"%trip.depth) if journey.zone_id()=="endless" else ["","常压   /   01","加压   /   02","超压   /   03","禁忌深度   /   04"][clampi(int(trip.depth),1,4)]) + zone_note,72,106,19,G,316)
	var mhp:int=journey._player_max_hp()
	var ward_val:float=float(trip.get("ward",0.0))
	txt("生命 %d/%d"%[int(trip.hp),mhp],395,60,19,P)
	if ward_val>0.5:
		txt("护膜 +%.0f"%ward_val,615,60,15,A,2)
	meter(395,82,220,10,float(trip.hp)/maxf(1.0,float(mhp)),A)
	var heart_id:String=str(store.data.get("heart","heart_embryo"))
	var heart_short:String=str(Lab.HEARTS.get(heart_id,{}).get("short","原生心"))
	var seed_cnt:int=0
	for sk in ["frame","dermal","gland"]:
		if str(store.data.get("gene_seeds",{}).get(sk,""))!="":seed_cnt+=1
	fitted("%s · 种子 %d/3"%[heart_short,seed_cnt],632,58,17,H,206)
	var growing=store.growth_active()
	var info="活性槽为空"
	if growing:
		var o=store.organ(int(store.data.growth.uid))
		info=Lab.part_name(int(o.part))+" %d/2"%store.data.growth.steps
	fitted(info,632,88,17,LIME if growing else MUTED,206)
	if page not in ["demo","confirm"]:
		LootUi.draw_route_dock(self,buttons,mouse,trip,store,bag_pulse,bag_pulse_col,recent_loot_glow,elapsed)
		btn("menu" if page!="start" else "lab",1314,38,219,56,"保存并离开" if page!="start" else "返回实验室",G)
	if page in ["start","fork","rest","D","G","H"]:
		map_draw()
		var echo_info:=""
		if journey.zone_id()=="endless":
			echo_info=str(Fight.CHAPTER_NAMES[bg_chapter])+" · 深渊回响  "+Fight.echo_names(Fight.endless_echoes(int(trip.depth)))
		elif int(trip.depth)>=4:
			echo_info="禁忌深度 · 跨章回响  "+str(Fight.ECHO_NAMES[Fight.pressure_echo(trip)])+"  /  首领房治疗−25%"
		var bounty:Dictionary=store.data.get("tide_bounty",{})
		if bounty.get("accepted",false) and bounty.get("zone","")==journey.zone_id():
			echo_info+=("    /    " if echo_info!="" else "")+"悬赏  "+str(Fight.ECHO_NAMES.get(bounty.get("echo",""),""))
		if echo_info!="":
			cut(445,134,710,32,I,H,8)
			fitted(echo_info,800,156,17,H,674,1)
		rect(0,579,1600,321,Color("081015ee"))
		if page=="start":
			var departure:="当前六槽配装  ·  自动战斗，Tab 锁定，空格放压"
			if 28 in store.circuit_parts():
				var embryo:=store.selected_embryo()
				var empty_ward:=20 if store.combat_effects().get(4,{}).get("branch","")=="shell_thick_ward" else 14
				departure="育婴背囊 · 空舱，每波 %d 基础护膜"%empty_ward if embryo.is_empty() else "育婴背囊 · %s %d/%d · 基础进度 ×3"%[Lab.OrganGen.recipe(embryo.recipe_id).name,embryo.progress,embryo.target]
			card("A",80,"01   开闸下潜",departure,A)
			card("kit",822,"02   整备身体","切换收藏或从已装实物选择活性目标",H)
			btn("route",80,780,220,60,"选路 · "+["手动","保命","追猎"][int(trip.route)],P)
			btn("break_pref",316,780,260,60,"偏好 · "+str(Lab.BREAK_PREF_NAMES.get(store.break_pref(),"智能破拆")),A)
			btn("goal",592,780,248,60,"登记 · "+("无" if trip.goal<0 else journey.limb_names()[int(trip.goal)]),LIME)
			btn("side",856,780,236,60,"首领 · 拆"+journey.boss_limb_name(int(trip.side)),H)
			if journey.can_reserve_chain():btn("chain",1108,780,412,60,["潜钟停留","再潜加压 ≥50% · 不押生长","再潜加压 ≥50% · 押注生长"][chain],G)
			elif journey.can_toggle_boss_blind():
				var cur_blind:bool=bool(trip.get("boss_blind",false))
				var pref_blind:bool=store.boss_blind_enabled(journey.zone_id())
				var blind_lbl:String="首领暗牌 · 胜得诱变酶 +1（点此改明牌）" if cur_blind else ("下段暗牌 · 本段已明牌（点此改回明牌）" if pref_blind else "首领明牌 · 备战克制（点此设下段暗牌）")
				btn("toggle_blind",1108,780,412,60,blind_lbl,Color("c89eff") if cur_blind else G)
			else:txt("常压出发且已通本章加压可预约",1314,818,19,MUTED,1)
		elif page=="fork":
			var b_sub=_preview_suffix("B")
			var c_sub=_preview_suffix("C")
			if journey.zone_id()=="bell":
				card("B",80,"01   齿轮车间",b_sub+"  ·  主轴井机巧减半 CD",H)
				card("C",822,"02   悬骨回廊",c_sub+"  ·  主轴井敌方流血",ROSE)
			elif journey.zone_id()=="furnace":
				card("B",80,"01   高压血池",b_sub+"  ·  汇流井狂怒预热",EMBER)
				card("C",822,"02   异端育炉",c_sub+"  ·  汇流井敌方灼烧",ROSE)
			else:
				card("B",80,"01   "+journey.room_name("B"),b_sub+"  ·  "+journey.room_name("D")+"获护膜",H)
				card("C",822,"02   "+journey.room_name("C"),c_sub+"  ·  "+journey.room_name("D")+"释毒液",LIME)
			var hw=str(trip.get("hunt_warning",""))
			if hw!="":txt(hw,800,772,20,H,1)
		elif page=="rest":
			var f_key="F_B" if trip.path=="B" else "F_C"
			var f_sub=_preview_suffix(f_key)
			var e_mhp:int=journey._player_max_hp()
			var e_next_hp:int=mini(e_mhp,int(trip.hp)+25)
			var e_ward:float=maxf(0.0,(float(trip.hp)+25.0-float(e_mhp))*0.5)
			var e_desc:String="恢复至 %d / %d   /   精英战护膜 +%.1f"%[e_next_hp,e_mhp,e_ward]
			if journey.zone_id()=="bell":
				card("E",80,"01   静钟室",e_desc,A)
				card("F",822,"02   共振腔","放弃治疗 · 50% 掉武器 · "+f_sub,H)
			elif journey.zone_id()=="furnace":
				card("E",80,"01   冷血槽",e_desc,A)
				card("F",822,"02   二连血槽","放弃治疗 · 50% 掉武器 · "+f_sub,EMBER)
			else:
				card("E",80,"01   "+journey.room_name("E"),e_desc,A)
				card("F",822,"02   "+journey.room_name("F"),"放弃治疗 · 50% 掉武器 · "+f_sub,H)
			if bool(trip.get("rift_open",false)) and not bool(trip.get("rift_cleared",false)):
				var rift_name:=str(Fight.CHAPTER_NAMES.get(trip.get("rift_source",""),"跨章"))
				var rift_effect:=str(Fight.ECHO_NAMES.get(trip.get("rift_echo",""),"未知"))
				btn("X",80,748,1440,46,"03   章节裂隙  ·  %s双波  ·  回响「%s」  ·  禁忌畸变液 ×1 ＋ 该章变体 ＋ 蓝品以上武器"%[rift_name,rift_effect],Color("d484ff"))
		else:
			btn(page,318,637,964,74,"前进   /   "+journey.room_name(page)+"    ·    "+{"D":"猎场效果生效","G":"首次修复 %d 秒 · 先拆后排核心"%(3 if int(trip.depth)>=2 else 4),"H":"锁定"+journey.boss_limb_name(int(trip.side))+" · Tab 切换"}[page],A)
		if page!="start" and trip.log.size():
			var rec_box=Rect2(78,798,650,40)
			buttons["recent_loot"]=rec_box
			var rec_ov=rec_box.has_point(mouse)
			if rec_ov:rect(rec_box.position.x,rec_box.position.y,rec_box.size.x,rec_box.size.y,Color("11232cb8"))
			fitted("最近收获    "+trip.log[0]+"   [点击查看战利品]",85,826,20,H if rec_ov else P,636)
	else:draw_result()
	if _can_review() and page!="lost":
		if page=="mutate":btn("review",1170,718,250,52,"上场战报   R",A)
		else:btn("review",749,799,202,48,"上场战报   R",A)
	if timeout>0 and inspect_drawer=="":btn("cancel",975,795,545,55,"%.1f 秒后自动%s    /    点击取消"%[timeout,"下潜" if page=="bell" else "前进"],H)
	if inspect_drawer!="":
		LootUi.draw_drawer(self,drawer_buttons,inspect_drawer,drawer_loot_page,mouse,trip,null,store,diver,enemy_draw,elapsed)

func _draw_wrapped(text:String, x:float, y:float, w:float, sz:int, col:Color, line_h:int=28):
	var cur=""
	var ly=y
	for i in text.length():
		var ch=text[i]
		var nxt=cur+ch
		if font.get_string_size(nxt,HORIZONTAL_ALIGNMENT_LEFT,-1,sz).x>w and cur!="":
			txt(cur,x,ly,sz,col)
			ly+=line_h
			cur=ch
		else:
			cur=nxt
	if cur!="":
		txt(cur,x,ly,sz,col)

func draw_mutate():
	var offer:Array=trip.get("pending_mutation_offer",[])
	var held:Array=trip.get("mutations",[])
	var cap=journey.mutation_cap()
	txt("深 渊 代 谢 畸 变    /    2 + 1 临 时 强 化",800,192,38,H,1,true)
	txt("已持有 %d / %d 条  ·  仅本趟生效，返航或战败清空"%[held.size(),cap],800,236,21,P,1)
	if replace_pick!="":
		var nd=Fight.mutation_def(replace_pick)
		cut(160,275,1280,380,Color("0b171ef8"),H,16)
		txt("畸变槽已满  ·  选择要替换的旧畸变（新卡："+str(nd.get("name",replace_pick))+"）",800,335,26,H,1,true)
		for i in held.size():
			var od=Fight.mutation_def(str(held[i]))
			var bx=210+(i%3)*400
			var by=380+int(i/3)*95
			btn("mut_rep_"+str(i),bx,by,370,74,"替换 · "+str(od.get("name",held[i])),EMBER)
		btn("mut_rep_cancel",580,575,440,56,"取消替换，返回三选一",G)
	else:
		var n=offer.size()
		var cw=432.0
		var gap=34.0
		var total_w=n*cw+maxi(0,n-1)*gap
		var start_x=(1600.0-total_w)*0.5
		var frame_tex=enemy_draw.tex(EnemyDraw.MUTATION_FRAMES)
		for i in n:
			var mid=str(offer[i])
			var md=Fight.mutation_def(mid)
			var st=str(md.get("slot_type","tactic"))
			var tone=A if st=="catalyst" else (H if st=="tactic" else ROSE)
			var st_lbl="引擎催化 · 左位" if st=="catalyst" else ("战术破局 · 中位" if st=="tactic" else "深渊契约 · 右位")
			var cx=start_x+i*(cw+gap)
			var cy=254.0
			var ch=432.0
			var area=Rect2(cx,cy,cw,ch)
			var hov=area.has_point(mouse)
			cut(cx,cy,cw,ch,I.lerp(tone,0.16 if hov else 0.06),tone if hov else Color(tone,.72),16)
			if frame_tex and EnemyDraw.MUTATION_FRAME_REGIONS.has(st):
				draw_texture_rect_region(frame_tex,Rect2(cx-8,cy-8,cw+16,ch+16),EnemyDraw.MUTATION_FRAME_REGIONS[st],Color(1.0,1.0,1.0,0.96 if hov else 0.86))
			txt(st_lbl,cx+cw*0.5,cy+46,17,tone,1)
			# 18 张专属畸变卡图标徽章
			var ic_center=Vector2(cx+cw*0.5,cy+106)
			glow(ic_center,52,Color(tone,0.34 if hov else 0.22))
			disk(ic_center,44,Color("081116e6"))
			ring(ic_center,44,Color(tone,0.75),2.0)
			if EnemyDraw.MUTATION_ICON_REGIONS.has(mid):
				var ic_info:Dictionary=EnemyDraw.MUTATION_ICON_REGIONS[mid]
				var ic_tex=enemy_draw.tex(str(ic_info.atlas))
				if ic_tex:
					var ic_r:Rect2=ic_info.rect
					var ic_dim=ic_r.size*(78.0/maxf(1.0,maxf(ic_r.size.x,ic_r.size.y)))
					draw_texture_rect_region(ic_tex,Rect2(ic_center-ic_dim*0.5,ic_dim),ic_r,Color.WHITE)
			txt(str(md.get("name",mid)),cx+cw*0.5,cy+178,28,P,1,true)
			ln(Vector2(cx+32,cy+194),Vector2(cx+cw-32,cy+194),Color(tone,.45),1.5)
			txt("增益效果",cx+34,cy+220,16,LIME)
			_draw_wrapped(str(md.get("desc","")),cx+34,cy+248,cw-68,18,P,26)
			var db=str(md.get("drawback",""))
			if db!="":
				rect(cx+26,cy+304,cw-52,58,Color("2a0d12d8"))
				txt("代价",cx+36,cy+323,14,ROSE)
				_draw_wrapped(db,cx+36,cy+345,cw-72,16,Color("ffb4b0"),21)
			btn("mut_pick_"+mid,cx+46,cy+ch-56,cw-92,42,"替换槽位" if held.size()>=cap else "接纳此畸变",tone)
		if n==0:
			txt("当前可用畸变卡已耗尽，请领取保底回复",800,455,26,P,1)
	btn("mut_fallback",520,716,560,60,"放弃选卡 · 保底回复 (+18% 生命 / +20 护膜)",A)
	if not held.is_empty():
		var h_names:Array=[]
		for hm in held:h_names.append(str(Fight.mutation_def(str(hm)).get("name",hm)))
		txt("当前已持有："+" · ".join(h_names),800,818,19,G,1)

func draw_ending_choice():
	txt("第 五 层 终 局    /    选 择 你 的 归 宿",800,190,40,H,1,true)
	txt("半苏醒造物主已倒伏于心室中央  ·  身体与实验室存档完整保留，可重打造物主体验全部三结局",800,234,20,P,1)
	var unlocked:Array=store.unlocked_endings()
	var ids=["return","usurp","sever"]
	var cw=444.0
	var gap=32.0
	var sx=(1600.0-(3*cw+2*gap))*0.5
	for i in 3:
		var eid:String=ids[i]
		var edef:Dictionary=Lab.ENDINGS[eid]
		var tone:=Color(str(edef.color))
		var done:=eid in unlocked
		var cx=sx+i*(cw+gap)
		var cy=268.0
		var ch=428.0
		var hov:=Rect2(cx,cy,cw,ch).has_point(mouse)
		cut(cx,cy,cw,ch,I.lerp(tone,0.18 if hov else 0.06),tone if hov else Color(tone,0.72),18)
		rect(cx+24,cy+18,cw-48,4,tone)
		txt("已收录" if done else "未达成",cx+cw*0.5,cy+52,17,LIME if done else MUTED,1)
		var emblem=Vector2(cx+cw*0.5,cy+124)
		glow(emblem,64,Color(tone,0.28+0.10*sin(elapsed*2.4+i)))
		ring(emblem,46,tone,2.6)
		if eid=="return":
			ring(emblem,28+6*sin(elapsed*3.2),Color(tone,0.85),2.2)
			disk(emblem,12,tone)
		elif eid=="usurp":
			shape([emblem.x,emblem.y-30,emblem.x+24,emblem.y+8,emblem.x,emblem.y+28,emblem.x-24,emblem.y+8],tone,I,2)
		else:
			ln(emblem+Vector2(-26,-16),emblem+Vector2(-4,-3),tone,5)
			ln(emblem+Vector2(6,4),emblem+Vector2(26,18),tone,5)
			ln(emblem+Vector2(-10,22),emblem+Vector2(14,-22),Color("ffffffcc"),2.5)
		txt(str(edef.title),cx+cw*0.5,cy+212,38,P,1,true)
		txt(str(edef.short),cx+cw*0.5,cy+250,21,tone,1)
		ln(Vector2(cx+36,cy+268),Vector2(cx+cw-36,cy+268),Color(tone,0.42),1.5)
		_draw_wrapped(str(edef.summary),cx+36,cy+300,cw-72,19,P,28)
		btn("end_"+eid,cx+48,cy+ch-62,cw-96,46,"选择 · "+str(edef.title).replace(" ",""),tone)
	btn("end_skip",570,728,460,54,"暂缓抉择 · 先看潜钟收获（已解锁 %d / 3）"%unlocked.size(),G)

func draw_ending_epilogue():
	var eid:String=active_ending if Lab.ENDINGS.has(active_ending) else "return"
	var edef:Dictionary=Lab.ENDINGS[eid]
	var tone:=Color(str(edef.color))
	cut(105,158,1390,646,Color("060d14f8"),tone,22)
	var center=Vector2(800,342)
	if eid=="return":
		for k in 5:
			var ph:=fposmod(elapsed*0.42+k*0.2,1.0)
			ring(center,44+ph*230,Color(tone,(1.0-ph)*0.65),3.2*(1.0-ph*0.5))
		glow(center,138,Color(tone,0.42+0.16*sin(elapsed*2.6)))
		disk(center,30+4*sin(elapsed*2.6),tone)
	elif eid=="usurp":
		glow(center+Vector2(0,-20),170,Color(tone,0.34+0.12*sin(elapsed*3.0)))
		var shift:=sin(elapsed*1.6)*14.0
		var ridge=PackedVector2Array([
			Vector2(210,455),Vector2(360,365-shift),Vector2(510,415),
			Vector2(690,320+shift),Vector2(860,395),Vector2(1050,310-shift*0.8),
			Vector2(1240,382),Vector2(1390,455)
		])
		draw_colored_polygon(ridge,Color("1a1510e8"))
		draw_polyline(ridge,Color(tone,0.75),2.5,true)
		disk(center+Vector2(0,-42),28,tone)
	else:
		var drift:=clampf(elapsed*16.0,0.0,64.0)
		ln(Vector2(240,330),Vector2(760-drift,342),Color("9fd8d6"),6)
		ln(Vector2(840+drift,342),Vector2(1360,354),Color("9fd8d6"),6)
		var ecg:=PackedVector2Array()
		for i in 80:
			var fx:=320.0+i*12.0
			var ph:=fposmod(i*0.09-elapsed*1.4,1.0)
			var spike:=0.0
			if absf(ph-0.5)<0.04:spike=-48.0
			elif absf(ph-0.55)<0.03:spike=24.0
			ecg.append(Vector2(fx,392.0+spike))
		draw_polyline(ecg,tone,2.8,true)
	txt("终 局    ·    "+str(edef.title)+"    （"+str(edef.short)+"）",800,218,38,tone,1,true)
	var lines:Array=edef.get("lines",[])
	for i in lines.size():
		txt(str(lines[i]),800,510+i*42,23,P,1)
	var unlocked:Array=store.unlocked_endings()
	txt("终局图鉴已收录  %d / 3  ·  所有器官与实验室进度已完整保留"%unlocked.size(),800,664,19,LIME,1)
	btn("end_to_bell",355,708,410,60,"进入潜钟整备",H)
	btn("finish",835,708,410,60,"保存并返回实验室",A)

func draw_result():
	if page=="mutate":
		draw_mutate()
		return
	if page=="ending_choice":
		draw_ending_choice()
		return
	if page=="ending_epilogue":
		draw_ending_epilogue()
		return
	cut(105,172,1390,593,Color("09151cf7"),BR,20)
	if page=="kit":
		txt("六 席 整 备    /    载入后保留生命与生长",180,245,30,H)
		for j in 6:
			var x=179+(j%3)*423
			var y=283+int(j/3)*86
			var label=store.work_label(j)
			if label!="":btn("wear"+str(j),x,y,396,66,label,P)
			else:txt("第 %d 席   ·   未收藏"%(j+1),x+193,y+42,22,MUTED,1)
		txt("选择一件已装实物放入活性槽" if not store.growth_active() else "本趟已绑定活性目标",180,510,24,A)
		if not store.growth_active():
			for j in 6:
				var uid=store.slot_uid(int(store.data.active_preset),j)
				if uid>=0:btn("slot"+str(j),180+202*j,542,190,56,Lab.part_name(int(store.organ(uid).part)),H)
		btn("back",565,656,470,65,"返回航线",G)
		return
	if page=="confirm" or page=="demo":
		txt("放弃会清空本趟未固化生长，已得实物保留" if page=="confirm" else "试样结束   ·   12 秒伤害  %d"%d.dealt,800,388,32,H,1)
		btn("resume" if page=="confirm" else "again",375,481,390,69,"继续战斗" if page=="confirm" else "再试一次",A)
		btn("lose" if page=="confirm" else "lab",835,481,390,69,"确认放弃" if page=="confirm" else "返回工坊",P)
		return
	var lost=page=="lost"
	var review=trip.get("last_review",{})
	txt("潜 钟   /   "+(("主动撤离" if ReportUI.valid(review) and review.retreat else "战败撤离") if lost else "段尾整备"),166,254,42,R if lost else H,0,true)
	txt("永久入库   ·   营养液 +%d    /    已胜 %d 段"%[trip.amount,trip.wins],168,315,24,A)
	LootUi.draw_settlement_log(self,buttons,mouse,trip,diver,log_offset)
	ln(Vector2(675,220),Vector2(675,708),M,2)
	if lost:
		if ReportUI.valid(review):
			txt("主动撤离" if review.retreat else "致命一击",746,253,26,H if review.retreat else R)
			if not review.fatal.is_empty():
				var last=review.fatal
				fitted(last.source,746,308,30,P,637)
				txt("%.2f 秒    /    生命 %d → 0"%[last.tick*0.01,last.before],746,351,20,G)
			else:txt("已停止本场战斗" if review.retreat else "没有记录到致命攻击",746,310,24,P)
			_draw_wrapped(review.tip,746,404,638,21,A,30)
			btn("review",746,478,642,58,"查看部位贡献与最近失血    R",H)
		txt("未固化生长已清零，实物和样本保留",746,595,21,P)
		btn("finish",746,633,642,65,"返回实验室",A)
		return
	var opts=journey.candidates()
	txt("返航   /   选择一条本能固化",741,251,29,H)
	var held_m:Array=trip.get("mutations",[])
	if not held_m.is_empty():
		txt("返航将清空 %d 条临时畸变 · 继续下潜保留"%held_m.size(),1386,251,16,ROSE,2)
	if opts.is_empty():btn("finish",742,288,645,64,"安全返航  ·  暂无新候选",A)
	for i in opts.size():
		btn("take_"+opts[i],743+i*329,288,313,64,"固化"+str(Lab.instinct_info(str(opts[i]))[0])+"并返航",A)
	var max_p_z:int=maxi(2,store.max_pressure_for(journey.zone_id()))
	if int(trip.depth)<max_p_z or journey.zone_id()=="endless":
		var zid=journey.zone_id()
		var is_bell_z=zid=="bell"
		var is_furnace_z=zid=="furnace"
		var is_spire_z=zid=="spire"
		var is_chamber_z=zid=="chamber"
		var is_endless_z=zid=="endless"
		var nxt_d:int=int(trip.depth)+1
		var nxt_p_lbl:String=["","","加压 Ⅱ","超压 Ⅲ","禁忌深度 Ⅳ"][clampi(nxt_d,2,4)]
		var sub_txt="无尽深渊 · 下一层敌人强化 + 最高记录 %d 层"%int(store.data.get("endless_best",0)) if is_endless_z else ("下一档：%s · 敌群属性与触媒掉落全面提升"%nxt_p_lbl if nxt_d>=3 else ("加压心室 · 三阶段造物主强化" if is_chamber_z else ("加压菌塔 · 神经潮汐 4.8s · 三阶特性词条" if is_spire_z else ("加压熔炉 · 沸血地池 5.2s · 泵房圣母双波再生芽" if is_furnace_z else ("加压骨钟 · 钟摆 4.5s · 调律虫第 3 秒首次修复" if is_bell_z else "加压肉渠 · 母虫首次修复提前至第 3 秒")))))
		if is_endless_z:
			sub_txt="第 %d 层 · %s · 回响「%s」"%[nxt_d,Fight.CHAPTER_NAMES[Fight.scene_chapter("endless",nxt_d)],Fight.echo_names(Fight.endless_echoes(nxt_d))]
		elif nxt_d==4:
			sub_txt="禁忌深度 Ⅳ · 跨章回响「%s」"%Fight.ECHO_NAMES[Fight.pressure_echo({"zone":zid,"depth":4,"seed":trip.seed})]
		fitted(sub_txt,745,420,22,H,650)
		txt("再败会失去未固化生长" if store.growth_active() and not opts.is_empty() else "生命与伤势延续，永久收获不受影响",745,464,21,P)
		if store.growth_active():
			var part=store.organ(int(store.data.growth.uid)).part
			if "jealous" not in store.species_instincts(part):txt("再胜一段可选「嫉妒」",745,502,20,LIME)
		btn("kit",742,540,248,60,"整备换身",P)
		btn("deeper",1008,540,380,60,("继续下潜 · 第 %d 层 ↓"%nxt_d) if is_endless_z else ("继续下潜 · %s ↓"%nxt_p_lbl),H)
		if zid=="reef" and bool(store.data.bell_unlocked):
			btn("cross_bell",742,614,646,56,"跨区下潜 · Ⅱ 骨钟工坊（肋骨钟摆 · 机巧加速）",A)
		elif is_bell_z and bool(store.data.get("furnace_unlocked",false)):
			btn("cross_furnace",742,614,646,56,"跨区下潜 · Ⅲ 炼血熔炉（沸血地池 · 再生芽 · +8 强化）",EMBER)
		elif is_furnace_z and bool(store.data.get("spire_unlocked",false)):
			btn("cross_spire",742,614,646,56,"跨区下潜 · Ⅳ 灵视菌塔（神经潮汐 · 敌方特性 · +10 终局）",Color("b28cff"))
		elif is_spire_z and bool(store.data.get("chamber_unlocked",false)):
			btn("cross_chamber",742,614,646,56,"跨区下潜 · Ⅴ 造物主心室（反向嫁接 · 三阶段终战）",Color("f4ca72"))
		elif is_chamber_z and bool(store.data.get("endless_unlocked",false)):
			btn("cross_endless",742,614,386,56,"跨区下潜 · ∞ 无尽深渊",Color("d46cff"))
			btn("reopen_ending",1140,614,248,56,"心室终局 (%d/3)"%store.unlocked_endings().size(),Color("f4ca72"))
		txt(trip.stop,746,704,21,G)
	else:txt(("加压心室已通过" if journey.zone_id()=="chamber" else ("加压菌塔已通过" if journey.zone_id()=="spire" else ("加压熔炉已通过" if journey.zone_id()=="furnace" else ("加压骨钟已通过" if journey.zone_id()=="bell" else "加压已通过"))))+"   ·   本趟抵达最深处",745,509,27,LIME)
