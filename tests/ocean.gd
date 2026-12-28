extends "res://tests/arcade.gd"

func run():
	ui=preload("res://main.tscn").instantiate()
	root.add_child(ui)
	ui.set_process(false)
	root.size=Vector2i(1600,960)
	b=ui.arcade
	b.home(ui)
	await snap("ocean-home")
	key(KEY_4)
	g=b.a
	g.set_physics_process(false)
	g.muted=true
	var o=b.ocean
	expect(o.sprites.size()==8 and g.sound.clips.whale!=null,"atlas and call")
	for i in 4:
		key(KEY_A+i)
		expect(o.variant==i and o.frame==0,"choose "+str(i))
		advance(29)
		await snap("ocean-%d-wind"%i)
		advance(9)
		await snap("ocean-%d-dive"%i)
		if visual:
			# Sample above and between the fighters. Detect missing blue VFX even
			# when the hit logic and the timing checks are still passing.
			var pic=root.get_texture().get_image()
			var lit=0
			for y in range(110,540,4):
				for x in range(650,900,4):
					var px=pic.get_pixel(x,y)
					if px.b>0.71 and px.g>0.46 and px.r<0.68: lit+=1
			expect(lit>35,"missing ocean layer %d: %d"%( [i,lit] ))
		for j in 10:
			if g.hits>0: break
			advance(1)
		print("shot ",i," at ",o.frame," contact ",b.focus)
		expect(g.hits==1 and g.damage==42 and o.age()==0,"contact")
		if i==3: await snap("ocean-flash")
		advance(3)
		await snap("ocean-%d-contact"%i)
		advance(10)
		await snap("ocean-%d-end"%i)
		advance(70)
		expect(g.hits==1 and g.damage==42,"no duplicate hit")
		expect(g.fighters[0].free_to_act(),"recovered")
	key(KEY_SPACE)
	advance(15)
	key(KEY_P)
	advance(20)
	expect(o.frame==15 and b.rest,"pause")
	key(KEY_P)
	key(KEY_F)
	advance(20)
	expect(o.frame==25 and o.slow,"slow")
	key(KEY_F)
	key(KEY_T)
	advance(o.duration())
	expect(o.frame==o.END and g.hits==1,"single play")
	key(KEY_T)
	advance(5)
	expect(o.frame==4 and g.hits==0,"loop")
	await press("v1")
	expect(o.variant==1 and o.frame==0,"mouse select")
	key(KEY_ESCAPE)
	await settle()
	expect(b.page=="home" and b.ocean==null,"leave")
	key(KEY_1)
	chord([KEY_L,KEY_O])
	advance(50)
	expect(g.hits==1 and b.ocean==null and b.sea.live and b.sea.variant==3,"training uses D outside the study")
	key(KEY_BACKSPACE)
	await press("go3")
	expect(b.ocean!=null,"re-open")
	key(KEY_ESCAPE)
	key(KEY_2)
	expect(b.ocean==null and not b.practice,"versus independent")
	print("Ocean: ",checks," checks, ",errors," failures")
	quit(int(errors>0))
