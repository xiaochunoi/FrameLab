extends "res://tests/arcade.gd"
const Profiles=preload("res://battle/impact_profiles.gd")
const EXAMPLES=["jab","straight","heavy","spin","upper","sweep","finisher","super_wave"]

func place():
	reset()
	b.countdown=0
	p.x=205
	c.x=270
	g.behavior=0
	g.cooldown=999

func attack(id):
	if id=="heavy":
		p.attack("heavy")
		p.tick=-1
	else:
		g.kit.start(g,p,c,ui.studio.book.by_id[id])
	for t in 64:
		b.tick()
		if g.hits+g.blocks>0: return

func run():
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://.local"))
	ui=preload("res://main.tscn").instantiate()
	root.add_child(ui)
	ui.set_process(false)
	root.size=Vector2i(1600,960)
	b=ui.arcade
	b.home(ui)
	b.enter(true)
	g=b.a
	g.set_physics_process(false)
	# Run the actual mixers on Godot's dummy driver in tests.
	g.muted=false
	var ids=["heavy"]
	for m in ui.studio.book.moves:
		if m.damage>0: ids.append(m.id)
	expect(ids.size()==23 and Profiles.MOVES.size()==23,"all offensive player commands")
	expect(Profiles.PRESETS.size()==8,"eight templates")
	var used={}
	for training in [true,false]:
		b.enter(training)
		for id in ids:
			place()
			attack(id)
			var f=b.last_player_hit
			expect(g.hits==1 and f.get("id","")==id,"contact "+id)
			if f.is_empty(): continue
			used[f.kind]=true
			expect(g.freeze_left==Vector2i(f.stop,f.stop+f.lag),"hit-stop "+id)
			expect(g.camera_style==f.camera and g.reaction==f.reaction,"response "+id)
			expect(g.fx[-1 if f.kind!="sweep" else -2].feedback.kind==f.kind,"fx "+id)
			expect(c.hp==(500 if training else 500-g.damage),"damage "+id)
			if f.kind=="light": expect(g.camera_offset()==Vector2.ZERO,"light camera")
			if f.kind=="launch": expect(c.vy<0,"launch "+id)
			for layer in f.sound:
				expect(g.sound.clips.has(layer[0]),"loaded "+layer[0])
			var voice=g.sound.voices[posmod(g.sound.cursor-1,g.sound.voices.size())]
			expect(voice.stream==g.sound.clips[f.sound[-1][0]] and is_equal_approx(voice.pitch_scale,f.sound[-1][1]),"mixer "+id)
			advance(2)
			if f.recoil>0: expect(g.stage.world_pos(p).x<p.pos().x,"recoil "+id)
			if training and id in EXAMPLES: await snap("feel-"+id)
			if id=="super_wave":
				expect(b.zoom_region().size.x<960,"zoom")
				advance(13)
				if training: await snap("feel-wave")
			if id=="throw":
				advance(18)
				expect(g.kit.grabbed==0 and g.stop==5 and g.hits==1 and p.combo==1,"throw follow-up")
				if training: await snap("feel-slam")
			if id=="sweep":
				advance(19)
				expect(c.fall_pose()==3 and c.hurtbox().size.y==37,"grounded reaction")
				if training: await snap("feel-ground")
			advance(110)
			expect(g.hits==1 and g.stop==0 and g.camera_offset()==Vector2.ZERO,"one hit and settle "+id)
			expect(c.y==0 and c.fall_pose()==-1 and p.y==0,"land and recover "+id)
			expect(b.zoom_region().size==Vector2(960,540),"zoom release")
	expect(used.size()==8,"all templates exercised")
	for id in g.Fighter.MOVES:
		place()
		c.attack(id)
		# Trigger the same contact path even for the AI's airborne-only move.
		g.impact(c,p,c.move,p.pos()+Vector2(7,-42))
		var f=Profiles.resolve(id,true)
		expect(b.last_strike.get("id","")==id and g.freeze_left==Vector2i(f.stop+f.lag,f.stop),"rival "+id)
		expect(b.last_player_hit.is_empty(),"separate player feedback")
	b.enter(true)
	place()
	c.fixed_guard=true
	g.behavior=1
	c.change("guard")
	attack("spin")
	expect(g.hits==0 and g.blocks==1 and b.last_strike.is_empty(),"block doesn't play hit")
	place()
	c.x=440
	attack("heavy")
	expect(g.hits==0 and b.last_strike.is_empty(),"whiff")
	place()
	key(KEY_F3)
	expect(not b.feedback and g.clock==0,"toggle original")
	reset()
	attack("jab")
	expect(g.freeze_left==Vector2i(4,4) and b.last_strike.is_empty(),"legacy")
	key(KEY_F3)
	reset()
	attack("jab")
	expect(g.freeze_left==Vector2i(3,3) and b.last_strike.kind=="light","restore")
	key(KEY_F3)
	b.enter(false)
	key(KEY_F3)
	expect(b.feedback,"duel always enabled")
	place()
	c.hp=1
	attack("super_wave")
	expect(b.finish_delay>0 and b.result=="" and g.fx.size()>0,"deciding contact")
	advance(20)
	expect(b.result=="胜利" and g.stop==0,"finish")
	expect(Profiles.resolve("charge",false,42).stop>Profiles.resolve("charge").stop,"stronger held punch")
	expect(Profiles.PRESETS.burst.stop==11 and Profiles.PRESETS.heavy.camera==1,"presets unchanged")
	await drain_audio()
	print("Impact profiles: ",checks," checks, ",errors," failures")
	quit(int(errors>0))
