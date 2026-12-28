extends "res://tests/arcade.gd"

# Simulate a player who waits for a visible windup and responds after a
# reaction delay. No teleport, HP, energy, hit-stop or AI overrides.
func duel(seed_value,beginner,verbose=false):
	b.rng.seed=seed_value
	reset()
	b.easy=beginner
	advance(90)
	var index=0
	var react=0
	var seen={}
	var next=0
	var timing=RandomNumberGenerator.new()
	timing.seed=200+seed_value
	var seen_phase=false
	var old_hp=p.hp
	var old_hits=0
	var guard=false
	for i in 6070:
		var dist=absf(c.x-p.x)
		var fwd=KEY_D if c.x>p.x else KEY_A
		if b.phase==2: seen_phase=true
		if not c.move.is_empty() and not is_same(c.move,seen):
			seen=c.move
			react=timing.randi_range(11,14)
		# Wait in a normal standing guard. After a heavy tell, release and
		# re-guard near impact. A real jab is too fast to parry on reaction.
		var heavy=c.state in ["kick","burst"]
		var blocking=index==0 and (not heavy or c.tick<react or c.tick>=c.move.start-3)
		if guard!=blocking:
			hold(KEY_SPACE,blocking)
			guard=blocking
		if index==0:
			var opening=c.state=="hurt" or c.connected and c.tick>=c.move.start+3
			if opening and p.free_to_act() and i>=next:
				hold(KEY_SPACE,false)
				guard=false
				if dist<83: chord([KEY_J])
				elif dist<134: chord([fwd,KEY_L])
				elif b.meter>=150: chord([KEY_Y])
				else: chord([fwd,KEY_L])
				index=1
				next=i+8
		elif g.hits>old_hits:
			next=i+timing.randi_range(5,9)
		elif i>=next and c.state=="hurt" and p.connected:
			var id=p.move.get("id","")
			match id:
				"jab": chord([fwd,KEY_J])
				"straight": chord([KEY_L])
				"tail": chord([fwd,KEY_L])
				"tide":
					if b.meter>=150: chord([KEY_Y])
					elif b.meter>=50 and c.hp<50: chord([KEY_O])
					else: index=0
				_: index=0
			next=i+20
		elif (p.free_to_act() and b.queue.is_empty()) or p.state=="hurt": index=0
		if verbose and (old_hp!=p.hp or g.hits>old_hits):
			print("AUDIT ",i," ",p.state," ",c.state," hp ",p.hp," ",c.hp," d ",int(dist)," ",p.move.get("id",""))
		old_hp=p.hp
		old_hits=g.hits
		b.tick()
		if b.result!="": break
	if seed_value==1: print("AUDIT sampled reaction ",beginner," ",b.result," hp ",p.hp," boss ",c.hp," milestones ",b.milestones," s ",snappedf(g.clock/60.0,0.1))
	expect(seen_phase or b.result=="败北","winner reached second phase")
	return b.result=="胜利"

func run():
	ui=preload("res://main.tscn").instantiate()
	root.add_child(ui)
	ui.set_process(false)
	b=ui.arcade
	b.home(ui)
	b.enter(false)
	g=b.a
	g.set_physics_process(false)
	g.muted=true
	for beginner in [false,true]:
		var wins=0
		for k in 12:
			if duel(k+1,beginner): wins+=1
		print("AUDIT reactive wins ",wins," of 12 easy=",beginner)
		expect(wins>=8,"read-and-punish should be viable")
	print("Boss play: ",checks," checks, ",errors," failures")
	quit(int(errors>0))
