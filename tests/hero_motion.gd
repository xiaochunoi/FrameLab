extends "res://tests/arcade.gd"
# Run from the project root with ./tools/regression.ps1 -Only hero_motion
const STRIPS=["idle","forward","backward","run","brake","turn","pivot",
	"crouch","rise","jump_up","jump_fwd","jump_back","fall","land","dash","retreat"]
const ATTACKS=["low_punch","low_kick","air_punch","fly"]
var motion

func inspect_colors(cell,bounds,label):
	# Detect empty copies, opaque backgrounds and obvious palette substitutions.
	# Broad ranges leave individual highlights and textile shading up to the art.
	var blue=0
	var white=0
	var opaque=0
	var transparent=0
	for y in range(bounds.position.y,bounds.end.y,4):
		for x in range(bounds.position.x,bounds.end.x,4):
			var color=cell.get_pixel(x,y)
			if color.a<0.5:
				transparent+=1
				continue
			opaque+=1
			if color.b>color.r+0.13 and color.b>color.g: blue+=1
			if minf(color.r,minf(color.g,color.b))>0.75: white+=1
	expect(transparent>opaque*0.1,"transparent edges "+label)
	expect(opaque>120 and blue>opaque*0.1 and white>opaque*0.01,"blue and white silhouette "+label)

func artwork():
	for id in STRIPS+ATTACKS:
		var count=motion.count(id)
		expect(count>=2 and motion.strips.has(id),"motion strip loaded: "+id)
		if count<2 or not motion.strips.has(id): continue
		var sheet=motion.strips[id].get_image()
		expect(sheet.get_size()==Vector2i(384*count,288),"384x288 cells: "+id)
		var drawings={}
		for i in count:
			var cell=sheet.get_region(Rect2i(i*384,0,384,288))
			var bounds=cell.get_used_rect()
			var label="%s[%d]"%[id,i]
			expect(bounds.size.y>70 and bounds.position.y>0 and bounds.end.y<288,"vertical margins "+label)
			expect(bounds.position.x>0 and bounds.end.x<384,"horizontal margins "+label)
			if id in ["idle","crouch","rise","turn","brake","low_punch","low_kick","land"]:
				expect(bounds.end.y==264,"shoe line "+label)
			inspect_colors(cell,bounds,label)
			drawings[hash(cell.get_data())]=true
		expect(drawings.size()>1,"animated strip: "+id)
	return true

func sample(id,face=0):
	var image=motion.pose(g,p)
	expect(image.get("id","")==id,"expected %s, got %s at %d"%[id,image,g.clock])
	var index=image.get("frame",-1)
	expect(index>=0 and index<motion.count(id),"valid frame: "+id)
	if face: expect(image.get("face",0)==face,"facing: "+id)
	return index

func space_out():
	reset()
	p.x=240-p.face*65
	c.x=240+p.face*155

func movement(side):
	g.mirrored=side<0
	var front=KEY_D if side==1 else KEY_A
	var back=KEY_A if side==1 else KEY_D
	space_out()
	expect(motion.pose(g,c).is_empty(),"boss keeps its own art")
	var idle={}
	for i in 80:
		idle[sample("idle",side)]=true
		advance(1)
	expect(idle.size()>1,"idle plays without input")
	for direction in [front,back]:
		space_out()
		var start=p.x
		hold(direction)
		var frames={}
		for i in 32:
			advance(1)
			frames[sample("forward" if direction==front else "backward",side)]=true
		expect(frames.size()>1,"step cycle advances")
		var speed=p.WALK_SPEED if direction==front else -p.RETREAT_SPEED
		expect(is_equal_approx((p.x-start)*side,32.0*speed),"unchanged walk speed")
		hold(direction,false)
		space_out()
		chord([direction,KEY_E])
		advance(6)
		sample("dash" if direction==front else "retreat",side)
	for reverse in [false,true]:
		space_out()
		key(front)
		hold(front)
		advance(7)
		sample("run",side)
		var held_pose=motion.pose(g,p)
		g.freeze_left=Vector2i(4,4)
		advance(4)
		expect(motion.pose(g,p)==held_pose,"hit-stop freezes the drawing")
		hold(front,false)
		if reverse: hold(back)
		advance(7)
		sample("pivot" if reverse else "brake")
		advance(14)
		sample("run" if reverse else "idle",-side if reverse else side)
		hold(back,false)
	space_out()
	c.x=p.x-100*side
	advance(1)
	sample("turn")
	advance(18)
	sample("idle",-side)
	for axis in [0,front,back]:
		space_out()
		if axis: hold(axis)
		key(KEY_W)
		advance(1)
		if axis: hold(axis,false)
		advance(14)
		sample("jump_up" if not axis else "jump_fwd" if axis==front else "jump_back",side)
		advance(14)
		sample("fall",side)
		advance(14)
		expect(p.y==0,"land on original tick")
		sample("land",side)
		advance(16)
		sample("idle",side)
	return true

func transitions():
	g.mirrored=false
	for button in [KEY_J,KEY_K]:
		reset()
		hold(KEY_S)
		advance(25)
		var low=sample("crouch")
		key(button)
		advance(4)
		var id="low_punch" if button==KEY_J else "low_kick"
		expect(p.move.get("id","")==id,"held low input: "+id)
		var drawing=motion.pose(g,p)
		expect(drawing.get("id","")==id or (drawing.get("id","")=="crouch" and drawing.frame==low),"stay low: "+id)
		advance(28)
		expect(g.hits==1 and sample("crouch")==low,"recover low: "+id)
		hold(KEY_S,false)
		advance(6)
		sample("rise")
		space_out()
		key(KEY_W)
		advance(18)
		key(button)
		advance(1)
		id="air_punch" if button==KEY_J else "fly"
		expect(p.move.get("id","")==id and p.y<0,"air input: "+id)
		expect(motion.pose(g,p).get("id","") in ["jump_up","jump_fwd","jump_back","fall",id],"air transition: "+id)
		expect(not g.fx.any(func(e): return e.kind=="dust" and e.p.y<219),"no midair dust")
		# Release down during the strike. Recovery should rise from the knees,
		# without a standing flash followed by another crouch.
		reset()
		hold(KEY_S)
		advance(25)
		key(button)
		advance(5)
		hold(KEY_S,false)
		for t in 48:
			if p.state!="tech": break
			advance(1)
		expect(p.state=="idle" and g.hits==1,"low strike completes after release")
		sample("rise",1)
		advance(19)
		sample("idle",1)
	return true

func attacks(side):
	g.mirrored=side<0
	for id in ATTACKS:
		# Use the original timings even when the number of drawings changes.
		var preset=ui.studio.book.by_id[id]
		var low=id.begins_with("low_")
		var button=KEY_J if id.ends_with("punch") else KEY_K
		for hit in [true,false]:
			if hit: reset()
			else: space_out()
			if low: hold(KEY_S)
			else: key(KEY_W)
			advance(25 if low else 1 if hit else 18)
			key(button)
			advance(4 if low else 1)
			var tag="%s face=%d hit=%s"%[id,side,hit]
			expect(p.move.get("id","")==id and p.tick==0,"original input delay "+tag)
			var frames={}
			var stopped=false
			for tick in 60:
				if p.state!="tech": break
				var drawing=motion.pose(g,p)
				if drawing.get("id","")==id:
					frames[sample(id,side)]=true
				if p.tick>=preset.start and p.tick<preset.start+preset.active:
					expect(drawing.get("id","")==id,"dedicated active drawing "+tag)
					expect(p.y==0 if low else p.y<0,"strike altitude "+tag)
				if g.freeze_left.x>0:
					expect(hit and p.tick==preset.start,"original contact tick "+tag)
					advance(g.freeze_left.x)
					expect(motion.pose(g,p)==drawing,"contact freeze "+tag)
					stopped=true
				advance(1)
			expect(frames.size()>1,"distinct attack frames "+tag)
			expect(stopped==hit and g.hits==int(hit) and g.damage==(preset.damage if hit else 0),"single contact "+tag)
			expect(p.state=="idle" and p.y==0,"recover to ground "+tag)
			if low:
				expect(sample("crouch",side)==motion.count("crouch")-1,"do not stand between low attacks "+tag)
				hold(KEY_S,false)
			else:
				advance(18)
				sample("idle",side)
	return true

func landing(side):
	g.mirrored=side<0
	for button in [KEY_J,KEY_K,KEY_S,KEY_W,KEY_D,KEY_A]:
		space_out()
		key(KEY_W)
		advance(42)
		expect(p.y<0 and g.flight.action=="fall","still airborne before touchdown")
		advance(1)
		sample("land",side)
		hold(button)
		advance(7)
		expect(g.flight.action!="land","can leave landing immediately")
		match button:
			KEY_J,KEY_K:
				expect(p.move.get("id","")==("jab" if button==KEY_J else "light_kick"),"ground attack after landing")
				expect(motion.pose(g,p).get("id","") not in STRIPS,"attack overrides locomotion")
			KEY_S: sample("crouch",side)
			KEY_W: sample("jump_up",side)
			KEY_D,KEY_A: sample("forward" if (button==KEY_D)==(side==1) else "backward",side)
		hold(button,false)
	return true

func priorities(side):
	# An input can be accepted while the old pose still hides the attack.
	# Cover both aliases for throw and super, plus held and directional inputs.
	g.mirrored=side<0
	var front=KEY_D if side==1 else KEY_A
	var back=KEY_A if side==1 else KEY_D
	for trial in [
		["guard",KEY_SPACE],["low_guard",KEY_S,KEY_SPACE],["roll",KEY_S,KEY_SHIFT],
		["dodge_in",KEY_SHIFT],["dodge_out",back,KEY_SHIFT],["sweep",KEY_S,KEY_I],
		["upper",front,KEY_U],["heavy",KEY_U],["throw",KEY_H],["throw",KEY_J,KEY_K],
		["super_wave",KEY_Y],["super_wave",KEY_L,KEY_O]]:
		reset()
		var id=trial[0]
		var buttons=trial.slice(1)
		for button in buttons: hold(button)
		advance(5)
		var shown=g.kit.shown(p)
		expect((p.state if shown=="" else shown)==id,"original input "+id)
		expect(motion.pose(g,p).get("id","") not in STRIPS,"movement yields to "+id)
		for button in buttons: hold(button,false)
	return true

func reversal_pixels(id,side):
	var frame_index=sample(id,side)
	return motion.strips[id].get_image().get_region(Rect2i(frame_index*384,0,384,288)).get_data()

func crouch_reversals(side):
	g.mirrored=side<0
	reset()
	hold(KEY_S)
	for tick in range(g.stance.LAST+1):
		advance(1)
		var pixels=reversal_pixels("crouch",side)
		hold(KEY_S,false)
		advance(1)
		expect(reversal_pixels("rise",side)==pixels,"release keeps exact drawing at tick %d"%tick)
		hold(KEY_S)
		advance(1)
		expect(reversal_pixels("crouch",side)==pixels,"repeat keeps exact drawing at tick %d"%tick)
	hold(KEY_S,false)
	advance(g.stance.LAST+2)
	sample("idle",side)
	return true

# Optional rendered run. Capture the live stage at its native resolution,
# including effects and camera transforms. The grid follows STRIPS + ATTACKS.
func stage_grid():
	var tile=Vector2i(360,308)
	var result=Image.create(tile.x*4,tile.y*5,false,Image.FORMAT_RGBA8)
	g.mirrored=false
	for id in STRIPS+ATTACKS:
		space_out()
		match id:
			"idle": advance(15)
			"forward","backward":
				hold(KEY_D if id=="forward" else KEY_A)
				advance(11)
			"run","brake","pivot":
				key(KEY_D)
				hold(KEY_D)
				advance(9)
				if id!="run":
					hold(KEY_D,false)
					if id=="pivot": hold(KEY_A)
					advance(8)
			"turn":
				p.x=280
				c.x=p.x-200
				advance(9)
			"crouch","rise","low_punch","low_kick":
				hold(KEY_S)
				advance(23)
				if id=="rise":
					hold(KEY_S,false)
					advance(10)
				elif id in ATTACKS:
					key(KEY_J if id=="low_punch" else KEY_K)
					advance(4+ui.studio.book.by_id[id].start)
			"dash","retreat":
				chord([KEY_D if id=="dash" else KEY_A,KEY_E])
				advance(8)
			_:
				if id in ["jump_fwd","jump_back"]: hold(KEY_D if id=="jump_fwd" else KEY_A)
				key(KEY_W)
				advance({"fall":34,"land":48}.get(id,17))
				if id in ATTACKS:
					key(KEY_J if id=="air_punch" else KEY_K)
					advance(1+ui.studio.book.by_id[id].start)
		sample(id)
		g.refresh()
		await settle()
		var stage=g.ring.get_texture().get_image()
		var pos=Vector2i(g.stage.to_global(p.pos()))-Vector2i(tile.x/2,242)
		pos=pos.clamp(Vector2i.ZERO,stage.get_size()-tile)
		var index=(STRIPS+ATTACKS).find(id)
		result.blit_rect(stage,Rect2i(pos,tile),Vector2i(index%4*tile.x,index/4*tile.y))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://.local"))
	return result.save_png("res://.local/hero-motion-stage.png")==OK

func run():
	ui=preload("res://main.tscn").instantiate()
	root.add_child(ui)
	ui.set_process(false)
	b=ui.arcade
	b.home(ui)
	key(KEY_1)
	g=b.a
	g.set_physics_process(false)
	g.muted=true
	motion=g.stage.get("motion")
	expect(motion!=null,"training stage has hero motion")
	if motion:
		expect(artwork()==true,"all motion cells inspected")
		for side in [1,-1]:
			expect(movement(side)==true,"movement completed")
			expect(attacks(side)==true,"attack transitions completed")
			expect(landing(side)==true,"landing transitions completed")
			expect(priorities(side)==true,"combat priority completed")
			expect(crouch_reversals(side)==true,"all crouch reversal frames checked")
		if visual: expect(await stage_grid()==true,"rendered stage samples")
		expect(transitions()==true,"transitions completed")
		space_out()
		hold(KEY_D)
		advance(9)
		var snapshot=motion.pose(g,p)
		var before=[p.x,p.tick,p.walk_distance,g.clock,g.hits]
		key(KEY_F7)
		expect(motion.pose(g,p).is_empty(),"training can compare the original art")
		key(KEY_F7)
		expect(motion.pose(g,p)==snapshot,"toggle restores current drawing")
		expect(before==[p.x,p.tick,p.walk_distance,g.clock,g.hits],"art toggle has no gameplay cost")
		hold(KEY_D,false)
		key(KEY_F7)
		b.click("switch")
		reset()
		expect(not b.practice and b.countdown==90,"versus mode")
		sample("idle",1)
		key(KEY_BACKSPACE)
		key(KEY_5)
		var replica=b.workshop.second.get_child(0)
		expect(is_same(replica.motion,b.a.stage.motion),"A and B share live motion textures")
		var actor=b.a.fighters[0]
		var a_pose=b.a.stage.motion.pose(b.a,actor)
		expect(a_pose.get("id","")=="idle" and replica.motion.pose(b.a,actor)==a_pose,"both previews start on the same drawing")
		key(KEY_ESCAPE)
		key(KEY_3)
		expect(ui.studio.page=="menu" and ui.studio.menu.ITEMS.size()==34,"34 research entries")
		key(KEY_M)
		expect(ui.studio.page=="moves" and ui.studio.book.moves.size()==30,"original move book")
		ui.studio.open(ui,"fight")
		ui.arena.set_physics_process(false)
		expect(motion.pose(ui.arena,ui.arena.fighters[0]).is_empty(),"original research renderer")
	await drain_audio()
	print("Hero motion: ",checks," checks, ",errors," failures")
	quit(int(errors>0))
