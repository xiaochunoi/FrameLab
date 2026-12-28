extends SceneTree
const Sequence=preload("res://sequence.gd")
var checks=0
var errors=0
var lab
var g

func _initialize(): call_deferred("run")

func expect(ok,reason):
	checks+=1
	if not ok:
		printerr("FAIL ",reason)
		errors+=1

func key(k):
	for down in [true,false]:
		var e=InputEventKey.new()
		e.keycode=k
		e.pressed=down
		lab._input(e)

func click_at(x,y):
	var e=InputEventMouseButton.new()
	e.button_index=MOUSE_BUTTON_LEFT
	e.pressed=true
	e.position=Vector2(x,y)
	lab._gui_input(e)
	await process_frame
	await RenderingServer.frame_post_draw

func click_button(id):
	for b in lab.buttons:
		if b[0]==id:
			var p=b[1].get_center()
			await click_at(p.x,p.y)
			return
	expect(false,"missing "+id)

func shot(id):
	if DisplayServer.get_name()=="headless": return
	g.refresh()
	await process_frame
	await RenderingServer.frame_post_draw
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://.local/"+id+".png")

func run():
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://.local"))
	lab=load("res://main.tscn").instantiate()
	root.add_child(lab)
	lab.seq=Sequence.new()
	root.size=Vector2i(1600,960)
	key(KEY_TAB)
	g=lab.arena
	g.set_physics_process(false)
	g.muted=true
	expect(g.active,"enter arena")
	var sfx=g.sound
	expect(sfx.style==1,"default arcade")
	g.muted=false
	for style in [1,2,0]:
		expect(sfx.style==style,"cycle contact style")
		var clip=sfx.clips[sfx.IMPACTS[style]]
		expect(clip!=null and clip.get_length()>0.15,"impact sample decoded")
		var cursor=sfx.cursor
		var before=[g.swings,g.hits,g.clock,g.damage]
		key(KEY_B)
		expect([g.swings,g.hits,g.clock,g.damage]==before and sfx.voices[cursor].stream==clip,"preview without action")
		for setup in ["distance2","ai1","ai0"]:
			g.activate("distance1")
			g.activate(setup)
			var voice0=sfx.cursor
			key(KEY_J)
			for t in 30: g.step()
			expect(sfx.voices[voice0].stream==sfx.clips.swing,"same swing")
			var only_swing=setup=="distance2"
			expect(sfx.cursor==(voice0+(1 if only_swing else 2))%8,"one cue per contact")
			if not only_swing:
				var expected=sfx.clips.block if setup=="ai1" else clip
				expect(sfx.voices[(voice0+1)%8].stream==expected,"guard or impact route")
			expect(g.damage==(16 if setup=="ai0" else 0),"consistent damage")
		key(KEY_V)
	key(KEY_M)
	var muted_cursor=sfx.cursor
	key(KEY_B)
	expect(g.muted and muted_cursor==sfx.cursor,"muted preview")
	g.reset()
	expect(g.stage.sheets.size()==8,"all locomotion states")
	await shot("fight_idle")
	var previous=lab.studio.book.selected
	lab.studio.book.selected=0
	key(KEY_K)
	g.step()
	expect(g.fighters[0].state=="tech" and g.fighters[0].move.id=="jab","K uses equipped technique")
	lab.studio.book.selected=previous
	g.reset()
	for k in [KEY_L,KEY_U,KEY_I]:
		key(k)
		g.step()
		expect(g.fighters[0].state=="idle","no other attacks")
	for m in 2:
		g.activate("mode"+str(m))
		for r in 4:
			for d in 2:
				g.mirrored=bool(d)
				g.reset()
				key(KEY_1+r)
				key(KEY_J)
				var p=g.fighters[0]
				var c=g.fighters[1]
				var start=c.x
				var seen={}
				for t in 29:
					g.step()
					expect(p.state=="heavy","heavy total ticks")
					expect(c.x==start and c.hp==500 and p.hp==100,"boss fixed")
					var idx=p.frame()
					seen[idx]=true
					expect(p.move.poses[idx].src==lab.seq.source(r,idx),"sheet")
					expect(g.hits==int(t>=9),"contact at 10")
					if t==9:
						expect(g.stop==5 and c.state=="hurt","hurt stop")
						if r==2 and not d and not m:
							g.muted=false
							await shot("fight_hit")
							g.diagnostic=true
							await shot("fight_boxes")
							g.diagnostic=false
							g.muted=true
				expect(seen.size()==Sequence.COUNTS[r],"complete sequence")
				expect(g.hits==1 and g.damage==16,"exactly once")
				g.step()
				expect(p.state=="idle","recovery")
	g.activate("distance2")
	key(KEY_J)
	for t in 24: g.step()
	expect(g.hits==0 and g.last=="挥空" and g.stop==0,"whiff")
	g.activate("distance1")
	g.activate("ai1")
	g.repeat=true
	for t in 300: g.step()
	expect(g.blocks>=9 and g.damage==0 and g.hits==0,"hold guard")
	g.activate("ai0")
	var origin=g.fighters[1].x
	for t in 5400: g.step()
	expect(g.hits>160 and g.fighters[1].hp==500 and g.fighters[1].x==origin and not g.ended,"90 seconds repeat")
	g.repeat=false
	g.reset()
	g.held[KEY_A]=true
	for t in 80: g.step()
	expect(g.fighters[1].x==origin,"cannot walk boss away")
	g.reset()
	g.activate("pinned")
	key(KEY_J)
	for t in 33: g.step()
	expect(absf(g.fighters[1].x-origin)>10,"knockback")
	g.activate("pinned")
	g.activate("armor")
	g.reset()
	key(KEY_J)
	for t in 10: g.step()
	expect(g.hits==1 and g.fighters[1].state=="idle","armor")
	g.activate("armor")
	g.activate("hp1")
	g.reset()
	g.repeat=true
	for t in 1800: g.step()
	expect(g.ended and not g.fighters[1].hp,"boss KO")
	g.activate("hp1")
	g.activate("hp0")
	g.activate("ai2")
	for t in 1600: g.step()
	expect(g.ended and g.fighters[0].hp==0,"AI and player KO")
	g.activate("ai0")
	key(KEY_P)
	key(KEY_J)
	expect(g.paused and g.fighters[0].tick==0,"paused attack")
	key(KEY_N)
	expect(g.fighters[0].tick==1,"advance one")
	key(KEY_TAB)
	expect(not g.active,"return editor")
	lab.seq.mode=0
	lab.seq.row=2
	lab.seq.seek(0)
	lab.seq.edit("ticks",4)
	lab.seq.edit("stop",-5)
	lab.seq.seek(13)
	lab.seq.edit("x",5)
	key(KEY_TAB)
	key(KEY_J)
	for t in 13: g.step()
	expect(g.hits==0,"edited startup")
	key(KEY_1)
	g.step()
	expect(g.hits==1 and g.stop==0 and g.fighters[0].last_row==2 and g.fighters[0].move.poses[4].offset.x==5,"edited duration, stop, offset, switch buffered")
	key(KEY_TAB)
	if DisplayServer.get_name()!="headless":
		await process_frame
		await RenderingServer.frame_post_draw
		await click_at(966,34)
		expect(g.active,"fight button")
		await click_button("audio2")
		expect(g.sound.style==2,"low impact selection")
		await click_button("audio1")
		expect(g.sound.style==1,"arcade impact selection")
		await click_button("effects")
		expect(g.layout=="effects","impact comparison button")
		await click_button("fx3")
		expect(g.layout=="" and g.spark_style==3,"impact style button")
		await click_at(1320,370)
		expect(not g.immortal[1],"toggle boss HP")
		await click_at(1320,585)
		expect(g.diagnostic,"view hitbox")
		await click_at(1412,212)
		expect(g.behavior==1,"guard mode")
		await click_at(110,35)
		expect(not g.active,"return button")
	print("Fight: ",checks," checks, ",errors," failures")
	quit(int(errors>0))
