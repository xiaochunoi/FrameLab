extends RefCounted

# The only observations are the fighters on the stage. A tell must have been
# visible for several simulation ticks before it becomes a defensive cue.
const DRILLS=["jab","kick","burst","cross"]
var seen={}
var previous=""
var previous_at=-200
var repeats=0
var guard=0
var riposte=false
var batched=0
var last_attack=""
var straight_count=0
var feint=0
var last_feint=-300
var initial_drill=true
var anticipated_at=-200
var last_escape=-400
var escapes=0
var intercept_at=-500

# Count a roll only after the player has visibly emerged on the other side.
# Engaging again clears the read. One regular corner escape is always free.
func track_retreat(b,c,p):
	if not p.move.is_empty() and p.move.damage>0 and p.tick>=3:
		escapes=0
		return
	if p.move.get("id","")!="roll" or p.tick!=19: return
	if (p.x-c.x)*p.face<=0: return
	escapes=escapes+1 if b.a.clock-last_escape<360 else 1
	last_escape=b.a.clock

func intercept(b,c,p,gap):
	if b.easy or escapes<2 or b.a.clock-last_escape>360 or c.hp*p.max_hp>=p.hp*c.max_hp:
		return false
	if gap>124 or b.a.cooldown>0 or last_attack=="cross" or b.a.clock-intercept_at<150:
		return false
	# Stop outside roll range once the retreat has reached a wall. Use the
	# normal practice-room telegraph, reach and recovery; no steering or armor.
	var space=442-p.x if p.x>c.x else p.x-38
	if space>24: return false
	b.tell("追拳  ·  防住再反击")
	intercept_at=b.a.clock
	strike(b,c,p,"cross")
	return true

func observe(b,p,c,gap):
	if p.move.is_empty() or p.move.damage<=0: return
	var id=p.move.get("id","heavy")
	if is_same(seen,p.move) or p.tick<(7 if b.easy else 3): return
	seen=p.move
	repeats=repeats+1 if id==previous and b.a.clock-previous_at<120 else 1
	previous=id
	previous_at=b.a.clock
	if gap>152 or p.tick>=p.move.start or not c.free_to_act() or c.y<0: return
	# A lone five-frame tap is too fast to identify on reaction. A known
	# pattern, however, can be guarded pre-emptively on return to neutral.
	var chance=0.0 if p.move.start<7 else (0.16 if b.phase==1 else 0.24)
	if repeats>=2: chance=0.95
	if b.easy: chance*=0.37
	if b.rng.randf()<chance:
		guard=b.rng.randi_range(14,24)
		feint=0

func blocked():
	riposte=true
	guard=0

func strike(b,c,p,id,counter=false):
	if counter and last_attack=="jab" and straight_count>=2:
		id="cross" if b.phase==2 else "kick"
	c.face=1 if p.x>c.x else -1
	if id=="burst": c.energy=100
	c.attack(id)
	c.move.id=id
	# High jab can be ducked. Cross is the delayed, advancing body blow.
	var windup={"jab":10,"kick":26,"burst":32,"cross":21}[id]
	var recover={"jab":19,"kick":31,"burst":39,"cross":24}[id]
	if b.easy: windup+=6 if id=="jab" else 10
	if id=="cross":
		c.move.y=-42
		c.move.damage=13
		c.move.guard=28
	if id=="jab": c.move.y=-62
	if id=="burst":
		if not b.milestones.has("burst"): b.milestones.burst=b.a.clock
		c.move.advance=4.0
	elif id=="cross" or counter:
		# Lock both distance and side on commitment. A roll can evade the lunge.
		c.move.lunge=clampf(absf(p.x-c.x)-58,0.0,80.0)
		c.move.advance=0.0
	c.move.start=windup
	c.duration=windup+c.move.active+recover
	c.move.end=c.duration
	b.record_event(1,id,"start")
	straight_count=straight_count+1 if last_attack==id else 1
	last_attack=id
	batched+=1
	b.a.cooldown=c.duration+b.rng.randi_range(9,18)+(18 if b.easy else 0)
	if b.drill!="": b.a.cooldown=c.duration+(b.rng.randi_range(20,62) if b.drill_random else 32)

func next_attack(b,c,p,gap):
	if c.energy>=100 and last_attack!="burst": return "burst"
	if b.phase==2 and last_attack!="cross" and (gap>94 or batched%3==0): return "cross"
	if last_attack=="jab" and straight_count>=2: return "kick"
	if last_attack=="kick" or gap<=78 and batched%3==0: return "jab"
	return "kick"

func step(b,c,p):
	var a=b.a
	var gap=absf(c.x-p.x)
	var dir=1 if p.x>c.x else -1
	a.cooldown-=1
	guard=maxi(0,guard-1)
	var ready=c.free_to_act() and c.y>=0
	if ready and c.hp<=250 and c.hp>0 and b.phase==1:
		b.phase=2
		b.phase_flash=80
		b.cue("phase")
		b.record_event(1,"phase_2","start")
	if b.drill in DRILLS:
		if initial_drill:
			initial_drill=false
			if b.drill_random: a.cooldown=b.rng.randi_range(22,60)
		if ready and gap<=73 and a.cooldown<=0:
			strike(b,c,p,b.drill)
			return
		c.step(p,dir if ready and gap>73 else 0,false)
		return
	observe(b,p,c,gap)
	track_retreat(b,c,p)
	var predictable=repeats>=2 and a.clock-previous_at<98 and not b.easy and previous!="throw"
	if not ready:
		guard=0
		riposte=false
		feint=0
		var recover=predictable and c.duration>0 and c.tick+1>=c.duration and c.y>=0
		if recover:
			guard=b.rng.randi_range(16,29)
			anticipated_at=previous_at
		c.step(p,0,recover)
		c.perfect=0
		return
	if riposte:
		riposte=false
		if gap<158 and (not b.easy or b.rng.randf()<0.42):
			strike(b,c,p,"jab",true)
			return
	if predictable and anticipated_at!=previous_at and gap<152 and (p.connected or p.move.is_empty()):
		anticipated_at=previous_at
		guard=b.rng.randi_range(15,26)
	if guard>0:
		c.step(p,0,true)
		c.perfect=0
		return
	if intercept(b,c,p,gap): return
	# Take the space left by a missed swing. A visible recovery can still
	# bait the approach if the player returns to guard in time.
	var missed=not p.move.is_empty() and p.move.damage>0 and not p.connected and p.tick>=p.move.start+p.move.active
	if gap<=150 and missed and not b.easy and a.cooldown<=0 and (repeats>=2 or b.rng.randf()<0.14):
		strike(b,c,p,"jab",true)
		return
	var behind=c.hp*p.max_hp<p.hp*c.max_hp
	var pursue=not b.easy and (behind or b.phase==2)
	if feint>0:
		feint-=1
		c.step(p,-dir,false)
		return
	var distance=139 if c.energy>=100 and last_attack!="burst" else (127 if b.phase==2 and last_attack!="cross" else 76)
	if gap<=distance and a.cooldown<=0:
		if b.phase==2 and not b.easy and a.clock-last_feint>=180 and b.rng.randf()<0.26:
			last_feint=a.clock
			feint=7
			c.step(p,-dir,false)
			return
		strike(b,c,p,next_attack(b,c,p,gap))
		return
	c.chasing=pursue and gap>88
	c.step(p,dir if gap>69 else 0,false)
