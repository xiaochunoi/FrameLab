extends "res://tools/pack_dash.gd"
# Godot --headless --path . --script res://tools/pack_jump_fwd.gd [-- a b c d]
# Feet remain at y=264 even in flight. The arena owns the trajectory.
const REGISTRATION = {
	"a": [-16,-12,-15,-15,-15,-15],
	"b": [-15,-17,-14,-19,-20,-17],
	"c": [-19,-17,-16,-12,-9,-4],
	"d": [-16,-17,-16,-14,-15,-16],
}
# The initial crouches were drawn larger than the airborne silhouettes.
const CROUCH_SCALE = {"a":0.91,"b":0.95,"c":0.92,"d":0.90}

func _initialize():
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://.local"))
	var args = OS.get_cmdline_user_args()
	var ok = true
	for tag in "abcd":
		if args.is_empty() or tag in args:
			if not pack_forward_jump(tag):
				printerr("Check jump_fwd_", tag)
				ok = false
	quit(0 if ok else 1)

# The raw C6 crop truncates the top of the hair curl. Restore its cap from C5.
func complete_curl(src, donor):
	var top = src.get_region(Rect2i(0,0,src.get_width(),1)).get_used_rect()
	if top.size.x < 50: return src
	var height = 13
	var cap = donor.get_region(Rect2i(0,0,donor.get_width(),height+1))
	var join = cap.get_region(Rect2i(0,height,cap.get_width(),1)).get_used_rect()
	var result = Image.create(src.get_width(),src.get_height()+height,false,Image.FORMAT_RGBA8)
	result.blit_rect(cap,Rect2i(Vector2i.ZERO,cap.get_size()),Vector2i(top.get_center().x-join.get_center().x,0))
	result.blend_rect(src,Rect2i(Vector2i.ZERO,src.get_size()),Vector2i(0,height))
	return result

func pack_forward_jump(tag):
	var id = "jump_fwd_" + tag
	var tiles = extract(id)
	if tiles.size() != 6: return false
	if tag == "c": tiles[5] = complete_curl(tiles[5],tiles[4])
	# Use the stretched takeoff to calibrate the airborne drawings.
	var factor = 229.0 / maxi(tiles[1].get_height(), tiles[2].get_height())
	var strip = Image.create(SIZE.x*6, SIZE.y, false, Image.FORMAT_RGBA8)
	var check = Image.create(SIZE.x*3, SIZE.y*2, false, Image.FORMAT_RGBA8)
	check.fill(Color("22344b"))
	for i in 6:
		var cut = normalize(tiles[i], factor * (CROUCH_SCALE[tag] if i==0 else 1.0))
		var rect = Rect2i(Vector2i.ZERO, cut.get_size())
		var offset = PIVOT - Vector2i(rect.size.x/2, rect.size.y)
		offset.x += REGISTRATION[tag][i]
		var box = Rect2i(offset, rect.size)
		print(id, " #", i+1, " ", box)
		if box.position.x <= 0 or box.position.y <= 0 or box.end.x >= SIZE.x or box.size.y < 100: return false
		var base = Vector2i(i*SIZE.x, 0)
		strip.blit_rect(cut, rect, base+offset)
		if strip.get_region(Rect2i(base,SIZE)).get_used_rect().end.y != PIVOT.y: return false
		var at = Vector2i((i%3)*SIZE.x,(i/3)*SIZE.y)
		check.blend_rect(cut, rect, at+offset)
		check.fill_rect(Rect2i(at+Vector2i(0,PIVOT.y), Vector2i(SIZE.x,1)), Color("6689a3"))
		check.fill_rect(Rect2i(at+Vector2i(PIVOT.x,0), Vector2i(1,SIZE.y)), Color("6689a3"))
	if check.save_png("res://.local/"+id+".png") != OK: return false
	return strip.save_png("res://art/"+id+".png") == OK
