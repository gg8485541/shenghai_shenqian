extends SceneTree
# godot --audio-driver Dummy --script bell_split_preview.gd
class Board extends Node2D:
	var ed := preload("res://enemy_draw.gd").new()

	func _draw():
		draw_rect(Rect2(0, 0, 1600, 900), Color("101c22"))
		for sp in 4:
			var x := 260 + sp * 375
			draw_string(ThemeDB.fallback_font, Vector2(x - 90, 43), ed.CHASSIS_SPECS[ed.chassis_id_for("bell", sp)].name, HORIZONTAL_ALIGNMENT_CENTER, 180, 24, Color("f2cd91"))
			for row in 3:
				var p := Vector2(x, 185 + row * 277)
				if sp == 0:
					draw_string(ThemeDB.fallback_font, Vector2(22, p.y), ["原生", "破拆", "嫁接"][row], HORIZONTAL_ALIGNMENT_LEFT, -1, 21, Color("98beb8"))
					draw_line(Vector2(90, p.y + 133), Vector2(1550, p.y + 133), Color("344249"))
				var limb := {"broken": row == 1, "grafted": row == 2}
				if row == 2:
					limb.limb_part = ["arm_shield", "arm_drill", "back_hive", "gland_eye"][sp]
					limb.faction_variant = ["bone_court", "brass_order", "brass_order", "deep_abyss"][sp]
				ed.draw_bell_chassis(self, sp, {"limbs":[limb], "shell":1}, p, 0.89, 0.6)

func _init():
	call_deferred("render")

func render():
	root.size = Vector2i(1600, 900)
	root.add_child(Board.new())
	await RenderingServer.frame_post_draw
	quit(root.get_texture().get_image().save_png("res://build/bell-split.png"))
