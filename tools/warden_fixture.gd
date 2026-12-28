extends "res://reef.gd"
# Isolated H-room capture. No player save, scene transitions or background music.
func _ready():
	store=Lab.new("",false)
	setup_stage()
	journey=Run.new(store)
	trip={"zone":"reef","phase":"fight","room":"H","hp":96,"ward":0,"cool":[],"charge":60,"depth":1,"path":"B","visited":"ABDEG","side":4,"log":[],"amount":0,"points":30,"seed":42,"route":0,"goal":-1,"stop":"","wins":0,"mutations":[]}
	journey.r=trip
	curtain=_load_tex("res://art/gate/canal.png")
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	enemy_tex=_load_tex("res://art/reef/enemies.png")
	boss_tex=_load_tex("res://art/gate/parts.png")
	automatic=true
	fight()
	ready_time=0
	var boss=d.targets[0]
	d.boss_phase=2
	boss.phase=2
	boss.hp=118
	boss.shell=1
	boss.sk_cd=85
	boss.sk2_cd=980
	boss.atk_cd=780
	d.boss_shock_cd=900
	d.cd[0]=296
	sound.muted=false

func save_dive(_won):pass
func _sync_bgm():pass
func _notification(_what):pass
func show_page(key):
	if key=="fight":super.show_page(key)

func take_frame(_frame:int,dt:float):
	paused=false
	super._process(dt)
	mouse=Vector2(800,450)
	landscape.view=Vector2.ZERO
