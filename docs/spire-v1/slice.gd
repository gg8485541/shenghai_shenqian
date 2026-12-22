extends SceneTree
# Split the overlapping rectangular bounds at transparent gutters between sprites.
func _init():
	var src=Image.load_from_file("res://docs/spire-v1/priest-source.png")
	for name in ["body","crown","lung","bud"]:
		var rect:Rect2i={
			"body":Rect2i(0,0,1004,1024),
			"crown":Rect2i(904,0,632,343),
			"lung":Rect2i(955,318,545,406),
			"bud":Rect2i(1075,690,320,334)
		}[name]
		var img=src.get_region(rect)
		for y in img.get_height():
			for x in img.get_width():
				var p=rect.position+Vector2i(x,y)
				var col=img.get_pixel(x,y)
				# Suppress the source's translucent pale matte on dark stages.
				col.a=smoothstep(0.70,0.94,col.a)
				match name:
					"body":
						if p.x>=900 and p.y<765:col.a=0
						# Pale matte trapped between root tips and inside the rib cage.
						if p.y>890 or Rect2i(365,310,122,150).has_point(p) or (p.x>680 and p.y>375):
							var chroma=maxf(col.r,maxf(col.g,col.b))-minf(col.r,minf(col.g,col.b))
							col.a*=1.0-smoothstep(0.62,0.80,col.g)*(1.0-smoothstep(0.04,0.10,chroma))
					"crown":
						if p.y>310 and p.x>1130 and p.x<1320:col.a=0
					"lung":
						if p.y<350 and (p.x<1140 or p.x>1320):col.a=0
						if p.y>687 and p.x>1195 and p.x<1370:col.a=0
					"bud":
						if p.y<730 and (p.x<1195 or p.x>1370):col.a=0
				img.set_pixel(x,y,col)
		img.fix_alpha_edges()
		if img.save_png("res://art/spire/"+name+".png")!=OK:
			quit(1)
			return
	quit()
