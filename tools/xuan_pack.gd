extends "res://tools/pack_motion_v2.gd"
## godot --headless --path . --script res://tools/xuan_pack.gd
## All colour work happens at bake time. Both palettes share identical alpha.
const SRC="res://source/motion_v2/xuan_"
const OUT="res://art/motion_v2/xuan_"

func heat(atlas:Image)->void:
	var bytes=atlas.get_data()
	for n in range(0,bytes.size(),4):
		if not bytes[n+3]: continue
		var r=bytes[n]
		var g=bytes[n+1]
		var b=bytes[n+2]
		if g>r+8 and b>r+5 and g+12>b:
			# Jade plate to ember. Leave the scarf, pants and ink intact.
			bytes[n]=clampi(roundi(g*1.85+4),0,255)
			bytes[n+1]=clampi(roundi(g*0.6+r*0.34),0,255)
			bytes[n+2]=clampi(roundi(b*0.39),0,255)
		elif r>200 and g>180 and b>145:
			bytes[n]=255
			bytes[n+1]=maxi(143,g-26)
			bytes[n+2]=maxi(53,b-115)
	atlas.set_data(atlas.get_width(),atlas.get_height(),false,Image.FORMAT_RGBA8,bytes)

func make_sheet(id:String,positions:Array)->bool:
	var input=Image.load_from_file(SRC+id+".png")
	if not input: return false
	input.convert(Image.FORMAT_RGBA8)
	var pieces=silhouettes(input,4,3,155)
	if pieces.size()!=12 or positions.size()!=12: return false
	var atlas=Image.create(1536,864,false,Image.FORMAT_RGBA8)
	for i in 12:
		var entry=positions[i]
		var sprite=resize_pose(pieces[i].image,int(entry[0]),false)
		if not sprite: return false
		var anch=entry[1] if entry.size()>1 else measure(pieces[i]).anchor
		var offset=int(entry[2]) if entry.size()>2 else 0
		var pos=PIVOT-Vector2i(roundi(anch*sprite.get_width()),sprite.get_height()-offset)
		if not Rect2i(Vector2i.ZERO,CELL).grow(-1).encloses(Rect2i(pos,sprite.get_size())):
			printerr("Outside cell ",id," ",i)
			return false
		atlas.blit_rect(sprite,Rect2i(Vector2i.ZERO,sprite.get_size()),pos+Vector2i(i%4,i/4)*CELL)
	if not save(atlas,OUT+id+".png"): return false
	if id!="awaken":
		heat(atlas)
		if not save(atlas,OUT+id+"_hot.png"): return false
	print(id,": 12 frames")
	return true

func _initialize()->void:
	var config=JSON.parse_string(FileAccess.get_file_as_string(SRC+"pack.json"))
	for id in ["footwork","punch","kick","hurt","awaken"]:
		if not make_sheet(id,config[id]):
			printerr("Cannot bake ",id)
			quit(1)
			return
	quit(0)
