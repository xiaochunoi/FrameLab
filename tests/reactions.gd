extends SceneTree
const Reaction=preload("res://battle/reactions.gd")
var g
var ui
var checks=0
var errors=0
func _initialize():
	# Deterministic default for tests that do not request their own RNG.
	root.child_entered_tree.connect(func(node):
		if node.get("arcade")!=null: node.arcade.rng.seed=31415
	)
	call_deferred("run")

func expect(test,context):
	checks+=1
	if not test:
		printerr("FAIL ",context)
		errors+=1

func key(k):
	for pressed in [true,false]:
		var e=InputEventKey.new()
		e.keycode=k
		e.pressed=pressed
		ui._input(e)

func settle():
	for i in 2:
		await process_frame
		await RenderingServer.frame_post_draw

func snap(id):
	if DisplayServer.get_name()=="headless": return
	g.refresh()
	await settle()
	root.get_texture().get_image().save_png("res://.local/"+id+".png")

func run():
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://.local"))
	ui=preload("res://main.tscn").instantiate()
	root.add_child(ui)
	ui.seq=preload("res://sequence.gd").new()
	root.size=Vector2i(1600,960)
	key(KEY_TAB)
	g=ui.arena
	g.set_physics_process(false)
	g.muted=true
	for i in range(1,Reaction.NAMES.size()):
		var seen={}
		for t in 21:
			var k=Reaction.key(i,t,21)
			expect(k.size()==17 and k[0]<=t,"valid pose")
			seen[k[0]]=true
		expect(seen.size()==Reaction.TRACKS[i].size(),"all poses reachable")
	var recoil=Reaction.key(5,2,21)
	var fold=Reaction.key(5,9,21)
	var recover=Reaction.key(5,20,21)
	expect(recoil[4]<0 and recoil[8]<-40,"shoulder and head recoil")
	expect(fold[4]>0 and fold[8]>45 and fold[3]>recoil[3],"fold and sink")
	expect(recover.slice(2)==Reaction.key(1,20,21).slice(2),"return to guard")
	for pose in Reaction.TRACKS[5]:
		expect(pose.slice(13)==[-31,0,29,0],"both feet anchored")
	for d in [false,true]:
		g.mirrored=d
		for i in Reaction.NAMES.size():
			g.reset()
			g.activate("pose"+str(i))
			var c=g.fighters[1]
			var x=c.x
			key(KEY_J)
			for t in 36:
				g.step()
				if t<9: expect(c.state=="idle","startup")
				elif t<35:
					expect(c.state=="hurt" and c.tick==maxi(0,t-14),"equal timing")
				else: expect(c.state=="idle","recovery")
			expect(g.damage==16 and g.hits==1 and c.x==x,"same impact")
	g.mirrored=false
	g.reset()
	key(KEY_H)
	key(KEY_G)
	expect(g.compare and g.views.size()==4,"split enabled")
	key(KEY_J)
	for t in 10: g._physics_process(1.0/60)
	var c=g.fighters[1]
	expect(g.paused and c.tick==0 and g.stop==5,"auto freeze")
	var clock=g.clock
	g._physics_process(1.0/60)
	expect(g.clock==clock,"stays frozen")
	await snap("quad0")
	for i in 5: key(KEY_N)
	expect(c.tick==0 and g.stop==0,"hit stop before hurt")
	for i in range(1,21):
		key(KEY_N)
		expect(c.tick==i and g.hits==1,"advance one")
		if i in [3,6,9,12,16,19]: await snap("quad"+str(i))
		if i==6:
			if DisplayServer.get_name()!="headless":
				var poses={}
				for v in g.views:
					var image=v.get_texture().get_image()
					poses[hash(image.get_data())]=true
				expect(poses.size()==4,"four distinct rendered poses")
				var click=InputEventMouseButton.new()
				click.position=Vector2(162,503)
				click.pressed=true
				click.button_index=MOUSE_BUTTON_LEFT
				ui._gui_input(click)
				expect(not g.compare and g.reaction==3,"click quadrant")
			for style in Reaction.NAMES.size():
				key(KEY_C)
				expect(c.tick==6 and g.damage==16 and not g.compare,"switch on paused frame")
			key(KEY_T)
			expect(g.layout=="trio" and c.tick==6 and g.hits==1,"open trio on same frame")
			expect(g.views[3].render_target_update_mode==SubViewport.UPDATE_DISABLED,"fourth panel off")
			await snap("trio6")
			for panel in 3:
				expect(g.views[panel].get_child(0).reaction_override==[1,2,5][panel],"trio order")
			if DisplayServer.get_name()!="headless":
				var click=InputEventMouseButton.new()
				click.position=Vector2(870,300)
				click.pressed=true
				click.button_index=MOUSE_BUTTON_LEFT
				ui._gui_input(click)
				expect(not g.compare and g.reaction==5 and c.tick==6,"enlarge combination")
				await snap("solo6")
				key(KEY_T)
			key(KEY_G)
			expect(g.layout=="compare" and g.views[2].size.y==296 and g.views[2].get_child(0).reaction_override==3,"restore grid")
			key(KEY_T)
			key(KEY_T)
			expect(not g.compare and g.reaction==5 and c.tick==6,"trio shortcut returns to single")
			key(KEY_G)
	key(KEY_N)
	expect(c.state=="idle","complete")
	for action in ["armor","ai1","distance2"]:
		g.activate("ai0")
		g.activate(action)
		key(KEY_J)
		for i in 30: g._physics_process(1.0/60)
		expect(not g.paused and g.fighters[1].state!="hurt",action)
		if action=="armor": g.activate("armor")
	key(KEY_T)
	g.fighters[0].x=38
	g.fighters[1].x=442
	g.refresh()
	var camera=g.views[2].get_child(0)
	for fighter in g.fighters:
		var screen=camera.transform*fighter.pos()
		expect(screen.x>35 and screen.x<561,"long range framing")
	key(KEY_TAB)
	expect(not g.active,"back to lab")
	for v in g.views: expect(v.render_target_update_mode==SubViewport.UPDATE_DISABLED,"no background rendering")
	print("Boss reactions: ",checks," checks, ",errors," failures")
	quit(int(errors>0))
