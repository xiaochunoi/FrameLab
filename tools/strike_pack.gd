extends "res://tools/pack_motion_v2.gd"
## Godot --headless --path . --script res://tools/strike_pack.gd -- res://source/motion_v2/strike_pack.json
## contact 0..8 selects strike_contacts. 9..12 selects strike_focus.
## Keep the same scale / registration / transparency rules as movement.

var contacts: Array = []

func build(im:Image,cuts:Array,strip:Dictionary,threshold:int) -> Array:
	var selected := cuts.duplicate()
	for f in strip.frames:
		if not f.has("contact"): continue
		if contacts.is_empty():
			var src := Image.load_from_file("res://source/motion_v2/strike_contacts.png")
			if not src or src.is_empty(): return []
			src.convert(Image.FORMAT_RGBA8)
			contacts=silhouettes(src,3,3,threshold)
			if contacts.size()!=9: return []
			var focus := Image.load_from_file("res://source/motion_v2/strike_focus.png")
			if not focus or focus.is_empty(): return []
			focus.convert(Image.FORMAT_RGBA8)
			contacts.append_array(silhouettes(focus,2,2,threshold))
		if contacts.size()!=13 or int(f.contact) not in range(13): return []
		selected[int(f.i)]=contacts[int(f.contact)]
	var packed := super.build(im,selected,strip,threshold)
	if packed.is_empty() or not strip.has("impact"): return packed
	# Check the final pixels after resampling. Impact is in 384 × 288 source
	# coordinates. Side kick has 10 px of forward registration in the renderer.
	var info: Dictionary = strip.impact
	var frame := int(info.frame)
	if frame<0 or frame>=packed.size(): return []
	var target := Vector2i(int(info.x)-int(info.get("shift",0)),int(info.y))
	var image := Image.load_from_file(strip.output)
	if not image or image.get_size()!=Vector2i(CELL.x*packed.size(),CELL.y): return []
	for i in packed.size():
		var cell := image.get_region(Rect2i(i*CELL.x,0,CELL.x,CELL.y))
		var bounds := cell.get_used_rect()
		if not bounds.has_area() or bounds.end.y!=PIVOT.y or bounds.position.x<=0 or bounds.end.x>=CELL.x:
			printerr(strip.output," frame ",i,": invalid margins or baseline ",bounds)
			return []
		if i==frame and (not bounds.has_point(target) or cell.get_pixelv(target).a<0.99):
			printerr(strip.output," frame ",i,": no contact at ",target)
			return []
	print("Verified ",strip.output,": ",packed.size()," frames, contact #",frame," at ",target)
	return packed
