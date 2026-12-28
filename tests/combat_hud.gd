extends "res://tests/arcade.gd"

func shot(id):
	if not visual: return
	g.refresh()
	await settle()
	var img=root.get_texture().get_image()
	var width=mini(1100,img.get_width())
	img.resize(width,roundi(width*float(img.get_height())/img.get_width()),Image.INTERPOLATE_LANCZOS)
	img.save_png("res://.local/hud-"+id+".png")

func run():
	ui=preload("res://main.tscn").instantiate()
	root.add_child(ui)
	ui.set_process(false)
	b=ui.arcade
	b.home(ui)
	key(KEY_1)
	g=b.a
	g.muted=true
	g.set_physics_process(false)
	for dimensions in [Vector2i(1920,990),Vector2i(1280,720),Vector2i(960,576),Vector2i(1120,840)]:
		root.size=dimensions
		reset()
		var tag=str(dimensions.x)
		await shot(tag)
		key(KEY_W)
		advance(21)
		await shot(tag+"-jump")
		reset()
		await settle()
		expect(p.hp==100 and c.hp==500 and c.immortal,"training "+tag)
		if visual:
			expect(ui.size.x>=1599 and ui.size.y>=959,"safe content area")
			for control in ui.buttons:
				expect(Rect2(Vector2.ZERO,ui.size).encloses(control[1]),"in bounds "+control[0])
			await press("guide")
			await shot(tag+"-guide")
			await press("guide")
			expect(not b.guide,"guide closes")
			await press("partner")
			expect(g.behavior==1,"guard")
			await press("partner")
			await press("partner")
			await press("switch")
		else: b.click("switch")
		reset()
		b.countdown=0
		g.behavior=0
		expect(c.hp==500 and not c.immortal,"versus "+tag)
		c.hp=250
		c.trail=250.0
		p.hp=63
		p.trail=70
		await shot(tag+"-half")
		c.hp=9
		c.trail=16
		b.remaining=9*60
		await shot(tag+"-low")
		key(KEY_ESCAPE)
		await shot(tag+"-pause")
		if visual: await press("pause")
		else: key(KEY_ESCAPE)
		expect(not b.rest,"unpause")
		b.click("switch")
	key(KEY_BACKSPACE)
	expect(root.content_scale_aspect==Window.CONTENT_SCALE_ASPECT_KEEP,"lobby safe")
	print("Combat HUD: ",checks," checks, ",errors," failures")
	quit(int(errors>0))
