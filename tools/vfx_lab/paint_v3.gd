extends SceneTree
# Offline masks in a 3 x 2 sheet. Runtime always samples the same painted grain.
const N=384
func _init():
	var atlas=Image.create(N*3,N*2,false,Image.FORMAT_RGBA8)
	var grain=FastNoiseLite.new()
	grain.seed=734
	grain.frequency=0.028
	grain.fractal_octaves=5
	for y in N:
		for x in N:
			var p=(Vector2(x,y)+Vector2.ONE*0.5)*2.0/N-Vector2.ONE
			var r=p.length()
			var a=p.angle()
			var f=(1+p.x)*0.5
			var v=p.y
			var n=grain.get_noise_2d(x,y)
			var rough=grain.get_noise_2d(x*3.0,y*3.0)
			var sw=grain.get_noise_2d(90*r,105*a)
			var flow=grain.get_noise_2d(x*0.31,y*2.8+sin(p.x*3.0)*26)
			var taper=sin(f*PI)
			var band=absf(v+0.14*sin(5*f)+0.04*flow)
			var streak=pow(taper,0.52)*smoothstep(-0.1,0.26,(0.42-0.25*f)*taper-band+flow*0.31)
			var blade=exp(-absf(r-0.75+n*0.032)*13.0)*smoothstep(0,0.65,p.x+0.15)*clampf(0.87+sw*1.16+rough*0.5,0,1)
			var smoke=pow(maxf(0,1-r),1.65)*smoothstep(-0.45,0.44,0.2+n+rough*0.4)
			var rings=exp(-absf(r-0.80)*76)+0.48*exp(-absf(r-0.71)*104)+0.68*exp(-absf(r-0.86)*165)
			var motif=absf(sin(a*12.0))*0.095
			rings+=smoothstep(0.025,0,absf(r-0.71-motif))*0.83+exp(-absf(r-0.775)*32)*0.32
			var rays=pow(maxf(0,sin(13*a+sin(7*a)*3.5)),24)*pow(maxf(0,1-r),1.25)
			rays+=0.76*pow(maxf(0,sin(32*a+cos(a*13)*2)),15)*pow(maxf(0,1-r),2)
			var shell=exp(-absf(r-0.78)*11.0)*clampf(0.64+n*0.64+rough*0.21,0.0,1.0)
			shell+=smoothstep(0.035,0.0,absf(r-0.82+n*0.025))*0.53
			for i in 6:
				var opacity:float=[streak,blade,smoke,rings,rays,shell][i]
				var edge:=1-smoothstep(0.89,0.99,maxf(absf(p.x),absf(v)) if i==0 else r)
				atlas.set_pixel(x+N*(i%3),y+N*int(i/3),Color(1,1,1,clampf(edge*opacity,0,1)))
	quit(atlas.save_png("res://art/vfx/weapon_paint.png"))
