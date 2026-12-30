extends RefCounted
const Brush:=preload("res://combat_brush.gd")
# 每行三件。按原画实际留白切分，避免相邻图案渗入缩略图。
const SHEETS := {
	"melee":["cleaver","lance","scythe","maul","twin","hook"],
	"guns":["gun","scatter","flamer","mortar","rail","coil"],
	"magic":["frost","sun","venom","blood","hex","storm"],
	"swords":["swords","split","hunt","halo","silence","seasons"],
	"shields":["disc","tower","thorn","mirror","ram","aegis"],
	"bows":["markbow","viper","harpoon","volley","leech","repeater"],
	"blades":["mint","dark","rose","fork","ice","fire"],
	"shots":["arrow","bolt","ember","orb","pulse","bomb"],
	"ultimate_a":["evo_jellyfish","evo_flesh_maw","evo_ocular_rifle","evo_phase_rift","evo_singularity","evo_magma_axe"],
	"ultimate_b":["evo_ocular_reliquary","evo_sacred_wheel","evo_superconduct_wall","evo_carapace_shield","evo_rail_crossbow","evo_bonewing_bow"],
	"grafts":["aegis_proto","graft_furnace","graft_flesh","graft_brood","graft_sacred","graft_abyss"]
}
static var textures := {}

static func texture(key:String)->Texture2D:
	if textures.has(key):return textures[key]
	for sheet in SHEETS:
		if key not in SHEETS[sheet]:continue
		var img:=Image.new()
		var path:String="res://art/weapons/"+sheet+".png"
		if img.load_png_from_buffer(FileAccess.get_file_as_bytes(path))!=OK:
			push_error("无法读取 "+path)
			return null
		for i in 6:
			var tile:=img.get_region(Rect2i((i%3)*512,0 if i<3 else 512,512,512))
			var bounds:=tile.get_used_rect()
			if not bounds.has_area():continue
			tile=tile.get_region(bounds)
			tile.fix_alpha_edges()
			# 实际显示最大约 68px，保留双倍以上分辨率供旋转缩放。
			var ratio:=minf(1.0,192.0/maxi(bounds.size.x,bounds.size.y))
			tile.resize(roundi(bounds.size.x*ratio),roundi(bounds.size.y*ratio),Image.INTERPOLATE_LANCZOS)
			tile.generate_mipmaps()
			textures[SHEETS[sheet][i]]=ImageTexture.create_from_image(tile)
		return textures.get(key)
	return null

static func sprite(c,key:String,p:Vector2,angle:float,size:float,tint:=Color.WHITE):
	var tex:=texture(key)
	if tex==null:return
	var dims:=tex.get_size()
	dims*=size/maxf(dims.x,dims.y)
	c.draw_set_transform(p,angle,Vector2.ONE)
	c.draw_texture_rect(tex,Rect2(-dims*0.5,dims),false,tint)
	c.draw_set_transform(Vector2.ZERO,0,Vector2.ONE)

# 手绘武器保留原轮廓。弹道只留短尾，预警和齐射期间收掉外围装饰。
static func draw_projectile(c,id:String,family:String,index:int,p:Vector2,angle:float,elem:String,compact:bool,mild:bool):
	var tint:Color=Brush.PALETTE[elem]
	if elem=="blood" and mild:tint=Color("91bcb4")
	var dir:=Vector2.from_angle(angle)
	var size:=0.81 if compact else 1.0
	match family:
		"飞剑":
			var blade:String={"split":"dark","evo_phase_rift":"dark","hunt":"rose","silence":"fork","seasons":"ice" if elem=="frost" else "fire"}.get(id,"mint")
			if not compact:Brush.shard(c,p-dir*23,p-dir*71,2.3,Color(tint,0.68))
			sprite(c,blade,p,angle,65*size)
		"弓弩":
			Brush.shard(c,p-dir*14,p-dir*47*size,1.8,Color(tint,0.8))
			sprite(c,"bolt" if id in ["harpoon","evo_rail_crossbow"] else "arrow",p,angle,53*size,Color.WHITE.lerp(tint,0.45))
		"魔法":
			# 冰梭、火核、孢群、汲血滴、咒环、双电叉。
			Brush.shard(c,p,p-dir*44*size,4.0,Color(tint,0.68))
			match id:
				"frost":
					Brush.fragment(c,"ice",p,angle+PI/2,49*size,Color.WHITE)
					Brush.shard(c,p-dir*8,p+dir*22,1.75,Brush.LIGHT)
				"sun":
					Brush.fragment(c,"flame",p-dir*10,angle-PI/2,52*size,Color.WHITE)
					sprite(c,"orb",p,angle,28*size,tint)
				"venom","blood","evo_ocular_reliquary":
					var key:="drops" if id=="blood" and not mild else "spores"
					Brush.fragment(c,key,p-dir*9,angle,44*size,Color.WHITE if not mild else tint)
					c.disk(p,8*size,Brush.INK)
					c.disk(p,6*size,tint)
					c.disk(p+dir*2,2*size,Brush.LIGHT)
				"hex","storm","evo_singularity":
					sprite(c,"orb",p,angle,29*size,tint)
					for side in [-1.0,1.0]:
						if id in ["hex","evo_singularity"]:
							Brush.rim(c,p,18*size,angle+side*0.4,angle+side*2.7,2.4,tint)
						else:
							var elbow:Vector2=p-dir*13+dir.orthogonal()*side*11*size
							Brush.shard(c,elbow,p+dir*12,1.6,Brush.LIGHT)
							Brush.shard(c,elbow,p-dir*39,2.2,tint)
		"热武器":
			match id:
				"mortar":sprite(c,"bomb",p,angle,39*size)
				"rail","coil","evo_jellyfish":
					Brush.shard(c,p,p-dir*(76 if id=="rail" else 42)*size,2.0,tint)
					sprite(c,"pulse",p,angle,49*size)
				"flamer":Brush.fragment(c,"flame",p,angle-PI/2,54*size,Color.WHITE)
				_:sprite(c,"ember",p,angle,29*size)
		_:sprite(c,id,p,angle,61*size)
