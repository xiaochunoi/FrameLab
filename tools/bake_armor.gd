extends SceneTree
# Standalone pre-flight step. Run only on the untrimmed export, before packaging.
# Stage playback uses finished PNGs and never iterates over image pixels.
const FILES=preload("res://battle/character_atlas.gd").FILES

func _initialize():
	for file in FILES:
		var src=Image.load_from_file("res://.local/actor_sources/"+file+".png")
		if not src or src.is_empty():
			quit(1)
			return
		src.convert(Image.FORMAT_RGBA8)
		var pixels=src.get_data()
		# Remove diffuse matte/shadow, preserve the original opaque pixel edge.
		for i in range(3,pixels.size(),4):
			pixels[i]=255 if pixels[i]>=136 else 0
		src.set_data(src.get_width(),src.get_height(),false,Image.FORMAT_RGBA8,pixels)
		if src.save_png("res://art/"+file+".png")!=OK:
			quit(1)
			return
		if file==FILES[2]: continue
		# Stage two heats only the teal armor and the ivory horns. Cloth, skin
		# and dark outlines retain their ordinary contrast, even with FX off.
		for i in range(0,pixels.size(),4):
			if not pixels[i+3]: continue
			var r=pixels[i]
			var g=pixels[i+1]
			var b=pixels[i+2]
			if g>r+10 and b>r+9 and g+13>b:
				pixels[i]=mini(255,roundi(g*1.55))
				pixels[i+1]=clampi(roundi(0.65*g+0.28*r),0,255)
				pixels[i+2]=mini(255,roundi(0.48*b))
			elif r>200 and g>180 and b>145:
				pixels[i]=255
				pixels[i+1]=maxi(150,g-23)
				pixels[i+2]=maxi(65,b-99)
		src.set_data(src.get_width(),src.get_height(),false,Image.FORMAT_RGBA8,pixels)
		if src.save_png("res://art/"+file+"_heated.png")!=OK:
			quit(1)
			return
	quit()
