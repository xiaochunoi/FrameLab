extends "res://tools/pack_crouch.gd"
# Godot 4.8 --headless --path . --script res://tools/pack_dash.gd [-- a b c d]
# Reuse the 3-by-2 chroma slicer. Do not pin a sprint to the trailing shoe.
const LIFT = {
	"a": [0,0,0,0,0,0],
	"b": [0,0,0,0,0,0],
	"c": [0,0,13,28,0,0],
	"d": [0,0,0,18,0,0]
}
# Per-drawing registration in pixels from the silhouette center. At takeoff
# favor the pushing heel, at touchdown the leading shoe. Avoid tail-driven drift.
const OFFSET = {
	"a": [0,-6,-12,-14,-7,0],
	"b": [0,-20,-17,-16,6,0],
	"c": [0,-14,-17,-15,-11,0],
	"d": [0,2,-10,-6,-6,0]
}

func _initialize():
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://.local"))
	var idle = Image.load_from_file(ProjectSettings.globalize_path("res://source/standing_reference.png")).get_region(CELL)
	var selected = OS.get_cmdline_user_args()
	var ok = true
	for tag in "abcd":
		if selected.is_empty() or tag in selected:
			if not pack_dash(tag, idle):
				printerr("Check dash_", tag)
				ok = false
	quit(0 if ok else 1)

func normalize(cut, scale):
	cut.premultiply_alpha()
	cut.resize(roundi(cut.get_width()*scale),roundi(cut.get_height()*scale),Image.INTERPOLATE_LANCZOS)
	for y in cut.get_height():
		for x in cut.get_width():
			var c = cut.get_pixel(x,y)
			if c.a < 0.42:
				c = Color.TRANSPARENT
			else:
				c /= c.a
				c.a = 1.0
			cut.set_pixel(x,y,c)
	return cut.get_region(cut.get_used_rect())

func pack_dash(tag, idle):
	var id = "dash_" + tag
	var tiles = extract(id)
	if tiles.size() != 6: return false
	var scale = 448.0 / (tiles[0].get_height() + tiles[5].get_height())
	# Compensate for slight differences in head size across the raw sheets.
	if tag == "c": scale *= 0.96
	if tag == "d": scale *= 1.03
	var strip = Image.create(SIZE.x*6,SIZE.y,false,Image.FORMAT_RGBA8)
	var view = Image.create(SIZE.x*3,SIZE.y*2,false,Image.FORMAT_RGBA8)
	view.fill(Color("22344b"))
	for i in 6:
		var sprite = normalize(tiles[i],scale)
		var lift = LIFT[tag][i]
		var p = PIVOT - Vector2i(sprite.get_width()/2,sprite.get_height()+lift)
		p.x += OFFSET[tag][i]
		var frame = idle
		if i > 0 and i < 5:
			if p.x <= 0 or p.y <= 0 or p.x + sprite.get_width() >= SIZE.x:
				return false
			frame = Image.create(SIZE.x,SIZE.y,false,Image.FORMAT_RGBA8)
			frame.blit_rect(sprite,Rect2i(Vector2i.ZERO,sprite.get_size()),p)
		var box = frame.get_used_rect()
		if box.end.y != PIVOT.y-lift or box.size.y < 90: return false
		print(id, " #", i+1, " source ",sprite.get_size()," placed ",box)
		strip.blit_rect(frame,CELL,Vector2i(SIZE.x*i,0))
		var origin = Vector2i(SIZE.x*(i%3),SIZE.y*(i/3))
		view.fill_rect(Rect2i(origin+Vector2i(0,PIVOT.y),Vector2i(SIZE.x,1)),Color("639ca1"))
		view.fill_rect(Rect2i(origin+Vector2i(PIVOT.x,0),Vector2i(1,SIZE.y)),Color("406070"))
		view.blend_rect(frame,CELL,origin)
	view.save_png("res://.local/dash_"+tag+".png")
	return strip.save_png("res://art/"+id+".png") == OK
