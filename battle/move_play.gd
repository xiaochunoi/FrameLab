extends RefCounted
# A lane has independent clocks. Only the book of drawings and the K slot are shared.
var queued=false
var low=false
var guard_left=0
var reaction=""
var reaction_t=0
var drill=""
var drop_from=0.0
var grabbed=0
var grab_side=1
var grab_x=0.0
var charge_ticks=0

func before(a,p,c):
	var book=a.ui.studio.book
	if reaction!="":
		reaction_t+=1
		if reaction_t>=book.by_id[reaction].end or p.state not in ["guard","hurt","idle"]:
			reaction=""
	if guard_left>0: guard_left-=1
	if not queued: return
	queued=false
	start(a,p,c,book.current())

func start(a,p,c,m):
	var book=a.ui.studio.book
	if not p.free_to_act() or (p.y<0 and m.id not in ["air_punch","fly"]): return
	if m.group==2:
		guard_left=m.end
		drill=m.id
		# Only the stationary training partner feeds a scripted strike. Live AI
		# still has to attack and the player must time their own guard.
		if a.training and a.behavior==0 and m.id in ["block","parry","broken"] and c.free_to_act() and absf(p.x-c.x)<78:
			c.store("jab")
			p.guard_cool=0
			if m.id=="broken":
				p.shield=1.0
				p.guard_wait=35
		return
	if m.group==3 and p.dash_cool>0: return
	guard_left=0
	reaction=""
	p.buffered=""
	drop_from=p.y
	p.change("tech",m.end)
	p.move=m.duplicate()
	if a.matchplay and m.id=="super_wave": p.move.guard=100
	charge_ticks=0
	p.tick=-1
	if m.group==3:
		p.dash_cool=m.end+12
		p.events.append("dash")
	# The takeoff already raised dust. Starting a strike in the air cannot
	# produce another ground puff. A grounded geyser still has its launch FX.
	if m.id in book.AIR and (not a.matchplay or (p.y==0 and not a.flight.airborne)):
		p.events.append("dust")

func guard_input(a,p,held):
	var auto_block=guard_left>0
	if auto_block and drill=="parry" and a.training and a.behavior==0:
		# Time the guard against the partner's ten-tick jab.
		auto_block=guard_left<=a.ui.studio.book.by_id.parry.end-7
	low=(held and a.held.get(KEY_CTRL,false)) or (auto_block and drill=="low_guard")
	p.low_guard=a.matchplay!=null and (low or a.held.get(KEY_CTRL,false))
	return held or auto_block

func move_player(p,book):
	var m=p.move
	var t=p.tick
	p.x+=p.face*(book.shift(m,t+1)-book.shift(m,t))
	if m.group==3:
		if t>=m.window[0] and t<m.window[1]: p.invul=maxi(1,p.invul)
	elif t==m.start-2:
		p.events.append("power" if m.id in ["finisher","super_wave"] else "swing")
	if m.id in book.AIR:
		var previous=p.y
		p.y=-book.lift(m,t)+drop_from*(1.0-smoothstep(0.0,float(m.times[5]),float(t)))
		p.vy=p.y-previous
		if t==m.times[5]:
			p.events.append("dust")
			p.air_used=false
	return true

func hold_charge(p,held):
	if p.state!="tech" or p.move.id!="charge": return
	if held and p.tick==p.move.times[2]-1 and charge_ticks<42:
		p.tick-=1
		charge_ticks+=1
		p.move.damage=26+charge_ticks/3
		p.move.push=10.0+charge_ticks/8.0

func impact(a,src,dst,result,m):
	if src.cpu:
		if result in ["block","parry","break"]:
			reaction="broken" if result=="break" else result
			reaction_t=0
			if result=="break": guard_left=0
		else:
			reaction=""
			guard_left=0
	elif result=="hit" and m.get("id","")=="throw" and dst.state=="hurt":
		grabbed=16
		grab_side=src.face
		grab_x=src.x
		dst.vx=0
		dst.vy=0

func toss(c):
	if grabbed<=0: return
	if c.state!="hurt":
		grabbed=0
		return
	grabbed-=1
	var q=1.0-grabbed/16.0
	c.x=clampf(grab_x+grab_side*(55+48*q-45*sin(q*PI)),38,442)
	c.y=-87*sin(q*PI)
	c.vy=0
	if grabbed==0:
		c.y=0
		c.vx=grab_side*2.2
		c.events.append("dust")

func shown(p):
	if p.state=="tech": return p.move.id
	if reaction!="" and p.state in ["guard","hurt","idle"]: return reaction
	if p.state=="guard": return "low_guard" if low else "guard"
	return ""

func draw(stage,a,p,tint):
	var book=a.ui.studio.book
	var id=shown(p)
	var m=book.by_id[id]
	var t=p.tick
	if id==reaction: t=reaction_t
	elif m.group==2: t=mini(t,m.start)
	var custom_wave=id=="super_wave" and a.matchplay and a.matchplay.feedback
	var layer=a.matchplay.skill_layer() if a.matchplay else null
	var new_fx=layer and id in layer.IDS
	book.draw(stage,m,t,p.SCALE,tint,not a.reduced and not custom_wave and not new_fx)

func status(a,p):
	var id=shown(p)
	if id=="": return ""
	return a.ui.studio.book.by_id[id].title
