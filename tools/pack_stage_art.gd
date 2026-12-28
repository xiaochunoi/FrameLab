extends SceneTree
## Run with Godot --headless --path . --script res://tools/pack_stage_art.gd
## The six whales interleave. Follow the transparent channels between fins
## instead of cropping equal rows and letting a neighbouring tail bleed in.
const EDGES=[
	[0,0,1254,0],
	[0,205,517,190,629,208,717,200,819,177,1254,164],
	[0,397,457,394,528,380,601,384,687,378,764,382,1254,368],
	[0,579,356,580,421,580,510,589,573,600,632,595,697,604,771,609,1254,633],
	[0,748,358,760,487,770,567,796,685,826,786,848,862,864,1254,843],
	[0,979,387,982,483,977,552,980,652,1048,772,1086,848,1105,961,1109,1254,1099],
	[0,1254,1254,1254]
]
const BASE="res://source/motion_v2/"
const CELL=Vector2i(800,352)
func edge(row,x):
	var a=EDGES[row]
	for j in range(2,a.size(),2):
		if x<=a[j]:
			return roundi(lerpf(a[j-1],a[j+1],float(x-a[j-2])/(a[j]-a[j-2])))
	return 1254

func _initialize():
	var whale=Image.load_from_file(BASE+"leviathan.png")
	var out=Image.create(1600,1056,false,Image.FORMAT_RGBA8)
	for i in 6:
		var tile=Image.create(CELL.x,CELL.y,false,Image.FORMAT_RGBA8)
		var top=[0,163,366,573,741,966][i]
		for x in range(195,995):
			for y in range(edge(i,x),edge(i+1,x)):
				var color=whale.get_pixel(x,y)
				if color.a<0.16: continue
				tile.set_pixel(x-195,y-top,color)
		print("whale ",i,": ",tile.get_used_rect())
		out.blit_rect(tile,Rect2i(Vector2i.ZERO,CELL),Vector2i(i%2,i/2)*CELL)
	out.fix_alpha_edges()
	var ok=out.save_png("res://art/leviathan.png")==OK
	var water=Image.load_from_file(BASE+"foam.png")
	var sheet=Image.create(1296,1296,false,Image.FORMAT_RGBA8)
	for i in 9:
		var col=i%3
		var row=i/3
		var xs=[[0,386,837,1254],[0,390,827,1254],[0,395,830,1254]][row]
		var ys=[0,418,817,1254]
		var tile=water.get_region(Rect2i(xs[col],ys[row],xs[col+1]-xs[col],ys[row+1]-ys[row]))
		tile.resize(420,420,Image.INTERPOLATE_LANCZOS)
		sheet.blit_rect(tile,Rect2i(0,0,420,420),Vector2i(col*432+6,row*432+6))
	sheet.fix_alpha_edges()
	ok=ok and sheet.save_png("res://art/foam.png")==OK
	var scene=Image.load_from_file(BASE+"harbor.png")
	scene.resize(1460,556,Image.INTERPOLATE_LANCZOS)
	ok=ok and scene.save_png("res://art/harbor.png")==OK
	quit(int(not ok))

