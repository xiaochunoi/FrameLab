extends SceneTree

func _initialize():
	var ids=OS.get_cmdline_user_args()
	var w=152
	var h=117
	var sheet=Image.create(w*6,h*ids.size(),false,Image.FORMAT_RGBA8)
	sheet.fill(Color("202c42"))
	var ok=true
	for j in ids.size():
		var id=ids[j]
		var file="res://art/act_"+id+".png"
		if not FileAccess.file_exists(file):
			ok=false
			continue
		var im=Image.load_from_file(ProjectSettings.globalize_path(file))
		if not im or im.get_size()!=Vector2i(2304,288):
			ok=false
			continue
		for k in 6:
			var c=im.get_region(Rect2i(384*k,0,384,288))
			var b=c.get_used_rect()
			if b.position.x<=0 or b.position.y<=0 or b.end.x>=384 or b.end.y!=264 or b.size.y<70:
				ok=false
				print("Check ",id,k,b)
			c.resize(w,114,Image.INTERPOLATE_LANCZOS)
			var p=Vector2i(k*w,j*h)
			sheet.fill_rect(Rect2i(p+Vector2i(0,105),Vector2i(w,1)),Color("3b5168"))
			sheet.fill_rect(Rect2i(p+Vector2i(76,0),Vector2i(1,114)),Color("2d425b"))
			sheet.blend_rect(c,Rect2i(0,0,w,114),p)
	sheet.save_png("res://.local/acts-"+ids[0]+".png")
	quit(0 if ok else 1)
