extends RefCounted
# All timings are simulation ticks at 60 Hz. Hit-stop freezes this clock.
const Sequence=preload("res://sequence.gd")
const SCALE=0.46
var seq
var immortal=true
var no_push=false
var armor=false
var fixed_guard=false
var last_damage=0
var last_row=2
const MOVES = {
	"jab":   {"start":5, "active":3, "end":17, "reach":63, "y":-57, "damage":6, "push":1.5, "stun":16, "stop":4, "guard":16},
	"cross": {"start":7, "active":4, "end":23, "reach":70, "y":-61, "damage":8, "push":2.0, "stun":21, "stop":5, "guard":21},
	"kick":  {"start":15,"active":5, "end":39, "reach":80, "y":-50, "damage":15,"push":7.0, "stun":27, "stop":8, "guard":45},
	"air":   {"start":6, "active":9, "end":25, "reach":66, "y":-21, "damage":10,"push":2.5, "stun":19, "stop":5, "guard":25},
	"burst": {"start":13,"active":9, "end":47, "reach":80, "y":-55, "damage":27,"push":10.0,"stun":41, "stop":11,"guard":100}
}
const FRAMES = {"idle":6,"walk":8,"jump":4,"guard":2,"dash":3,"jab":5,"cross":5,"kick":6,"air":5,"burst":6,"hurt":3,"down":4,"win":3}
const FLOOR_Y = 219
var cpu:bool
var x:float
var y := 0.0
var vy := 0.0
var vx := 0.0
var face:int
const PLAYER_HP=100
const BOSS_HP=5*PLAYER_HP
var max_hp:int
var hp:int
var trail:float
var energy := 0
var shield := 100.0
var guard_wait := 0
var guard_cool := 0
var perfect := 0
var dash_cool := 0
var invul := 0
var flash := 0
var state := "idle"
var tick := 0
var duration := 0
var move := {}
var connected := false
var swept := false
var buffered := ""
var buffer_life := 0
var combo := 0
var combo_clock := 0
var combo_dmg := 0
var juggle_hits := 0
var tag := ""
var tag_time := 0
var air_used := false
var dash_sign := 1
var dash_intent := 0
var low_guard := false
var chasing := false
var shield_broken := false
var events := []
var step_clock := 0
var walk_back := false
var walk_distance := 0.0
var walk_side := 0
const WALK_SPEED=2.45
const RETREAT_SPEED=WALK_SPEED*0.82

# Called after both the stage clamp and the body-to-body separation.
func track_walk(before:float, axis:int):
	if state!="walk" or not axis:
		walk_side=0
		walk_distance=0.0
		return
	var retreat=axis!=face
	if walk_side!=face: walk_distance=0.0
	elif walk_back!=retreat:
		var prior_speed=RETREAT_SPEED if walk_back else WALK_SPEED
		walk_distance=(32.0-walk_distance/prior_speed)*(RETREAT_SPEED if retreat else WALK_SPEED)
	walk_back=retreat
	walk_side=face
	var speed=RETREAT_SPEED if retreat else WALK_SPEED
	walk_distance=fposmod(walk_distance+clampf((x-before)*axis,0.0,speed),32.0*speed)
var last_opener := ""
var repeated := 0
var quiet_ticks := 0

func _init(is_cpu:bool):
	cpu = is_cpu
	max_hp=BOSS_HP if cpu else PLAYER_HP
	hp=max_hp
	trail=float(max_hp)
	x = 343 if cpu else 137
	face = -1 if cpu else 1

func pos() -> Vector2:
	return Vector2(round(x), FLOOR_Y + round(y))

func change(s:String, length:=0):
	state = s
	swept = false
	tick = 0
	duration = length
	connected = false
	move = {}

func say(t:String):
	tag = t
	tag_time = 40

func store(cmd:String):
	if cmd == "": return
	buffered = cmd
	buffer_life = 11

# Capture the full motion when J starts. No hit-stop is spent on a whiff.

func prepare_punch():
	last_row=seq.row
	var hit=Sequence.HIT[last_row]
	var frames=seq.track(last_row)
	var time=0
	var poses=[]
	var start=0
	for idx in frames.size():
		var f=frames[idx]
		var src=seq.source(last_row,idx)
		if idx==hit: start=time
		time+=f.ticks
		poses.append({"end":time,"src":src,"offset":Vector2(f.x,f.y)})
	return {"start":start,"end":time,"active":mini(3,frames[hit].ticks),"poses":poses,
		"stop":seq.current().stop,"boss_stop":seq.hit_stops().y,"stun":21,"push":4.2,"damage":16,"guard":36,"advance":0.0}

func punch_center() -> Vector2:
	if move.has("knuckle"): return pos()+move.knuckle*Vector2(face,1)*SCALE
	var pose=move.poses[Sequence.HIT[last_row]]
	var local=(Sequence.FISTS[pose.src.x]+pose.offset-Vector2(192,264))*SCALE
	return pos()+Vector2(local.x*face,local.y)

func attack(s:String):
	if not cpu and s!="heavy": return
	var data:Dictionary
	if cpu:
		data=MOVES[s].duplicate()
		var delay = {"jab":5,"cross":5,"kick":11,"burst":13,"air":2}[s]
		data.start+=delay
		data.end+=delay
		data.damage+=2
	else:
		data=prepare_punch()
	if s=="burst":
		energy=0
		events.append("power")
	if s=="air": air_used=true
	change(s,data.end)
	move=data
	buffered=""

func free_to_act() -> bool:
	return state in ["idle","walk","guard","jump"]

func step(other, direction:int, blocking:bool, arena=null):
	tick += 1
	step_clock += 1
	quiet_ticks += 1
	guard_cool = maxi(0,guard_cool-1)
	dash_cool = maxi(0,dash_cool-1)
	perfect = maxi(0,perfect-1)
	invul = maxi(0,invul-1)
	flash = maxi(0,flash-1)
	guard_wait = maxi(0,guard_wait-1)
	if guard_wait == 0 and state != "guard": shield = minf(100,shield+0.55)
	if duration > 0 and tick >= duration:
		if shield_broken:
			shield=maxf(shield,55)
			shield_broken=false
		change("jump" if y < 0 else "idle")
	if free_to_act():
		var flying=arena!=null and arena.flight.airborne and state=="jump"
		if absf(other.x-x)>1: face = 1 if other.x>x else -1
		if y >= 0 and not flying and blocking:
			if state != "guard":
				change("guard")
				if guard_cool == 0: perfect = 6
				guard_cool = 23
			buffered = ""
		else:
			perfect = 0
			var base = "jump" if y < 0 or flying else ("walk" if direction else "idle")
			if cpu: walk_back=direction!=0 and direction!=face
			if base != state: change(base)
			if cpu and buffered in ["jab","kick"] and y < 0 and not air_used:
				attack("air")
			elif y >= 0 and not flying:
				match buffered:
					"jump":
						change("jump")
						if arena!=null: arena.flight.start(arena.ui.studio,self,direction)
						else: vy = -7.3
						events.append("dust")
						buffered = ""
					"dash":
						if dash_cool == 0:
							change("dash",16)
							dash_cool = 42
							dash_sign = dash_intent if dash_intent else (direction if direction else face)
							dash_intent = 0
							invul = 3 if arena and arena.matchplay else 9
							buffered = ""
							events.append("dash")
					"jab","cross","kick","heavy": attack(buffered)
					"burst":
						if energy >= 100: attack("burst")
						else:
							say("气力不足")
							buffered = ""
	elif cpu and state in ["jab","cross"] and connected and tick >= move.start + move.get("cancel",3):
		if buffered == "jab" and state == "jab": attack("cross")
		elif buffered == "kick": attack("kick")
		elif buffered == "burst" and energy >= 100: attack("burst")
	buffer_life -= 1
	if buffer_life <= 0: buffered = ""
	var travelling=arena!=null and arena.sprint.move_player(self,arena.ui.studio,direction,arena.held.get(KEY_CTRL,false) and not direction)
	var jumping=arena!=null and arena.flight.advance(arena.ui.studio,self,direction)
	if not travelling and not jumping and state in ["walk","jump","air"]:
		x += direction * ((2.95 if chasing else 1.78) if cpu else WALK_SPEED) * (0.82 if direction != face else 1.0)
	if not travelling and state == "dash" and tick < 11: x += dash_sign * 6.2
	if state=="tech":
		jumping=arena.kit.move_player(self,arena.ui.studio.book)
	elif not move.is_empty():
		if move.has("lunge") and tick>=move.start-7 and tick<move.start:
			x+=face*move.lunge/7.0
		if tick == move.start-2: events.append("swing")
		if tick >= move.start-4 and tick < move.start + (move.active if state == "burst" else 0):
			x += face * move.get("advance",{"heavy":0.0,"jab":1.0,"cross":2.7,"kick":2.4,"burst":8.0,"air":0.0}[state])
	x += vx
	vx *= 0.9
	if not jumping and (y < 0 or vy < 0):
		y += vy
		vy += 0.36
		if y >= 0:
			y = 0
			vy = 0
			air_used = false
			events.append("dust")
			if state in ["jump","air"]: change("idle")
	x = clampf(x,38,442)

func fall_pose() -> int:
	if not swept or state!="hurt": return -1
	var segment=tick*10/maxi(1,duration)
	return [-1,-1,1,2,3,3,3,2,1,-1][clampi(segment,0,9)]

func hurtbox() -> Rect2:
	if fall_pose()>=2: return Rect2(pos()+Vector2(-30,-40),Vector2(60,37))
	if low_guard and state in ["idle","guard"]: return Rect2(pos()+Vector2(-18,-44),Vector2(36,41))
	return Rect2(pos()+Vector2(-18,-91 if cpu else -84),Vector2(36,88 if cpu else 81))

func attack_boxes(for_display:=false) -> Array:
	if move.is_empty() or (connected and not for_display) or tick < move.start or tick >= move.start+move.active: return []
	if state=="heavy": return [Rect2(punch_center()-Vector2(24,18)*SCALE,Vector2(48,36)*SCALE)]
	if state=="tech":
		if move.damage<=0: return []
		var reach=move.reach
		var top=move.y-13
		var height=26
		match move.id:
			"super_wave":
				reach=62+185*clampf(float(tick-move.start+2)/(move.active+2),0.0,1.0)
				top=-86
				height=82
			"finisher":
				top=-102
				height=102
			"geyser","upper":
				top=-101
				height=104
			"charge":
				top=-60
				height=60
		return [Rect2(pos()+Vector2(4 if face>0 else -reach,top),Vector2(reach-4,height))]
	var start_x:float = 5.0 if face > 0 else -move.reach
	return [Rect2(pos()+Vector2(start_x,move.y-12),Vector2(move.reach-5,24))]

func hitbox() -> Rect2:
	var boxes = attack_boxes()
	if boxes.is_empty(): return Rect2()
	var bounds:Rect2 = boxes[0]
	for b in boxes: bounds = bounds.merge(b)
	return bounds

func contact(other) -> Rect2:
	if other.hp<=0 or other.invul>0: return Rect2()
	var target = other.hurtbox()
	for box in attack_boxes():
		if box.intersects(target): return box.intersection(target)
	return Rect2()

func can_hit(other) -> bool:
	return contact(other).has_area()

func receive(src, data:Dictionary) -> String:
	last_damage=0
	var d:int = src.face
	var blocked:bool = state == "guard" and face != d and data.get("id","")!="throw"
	if blocked and fixed_guard: return "block"
	if blocked and perfect>0:
		src.change("hurt",34)
		src.buffered = ""
		src.vx = -d*2.3
		energy = mini(100,energy+35)
		perfect = 0
		say("完美格挡")
		return "parry"
	if blocked:
		shield = maxf(0,shield-data.guard)
		guard_wait = 72
		if shield>0:
			vx = d*(0.5 if data.get("id","")=="jab" else 1.0 if cpu else 3.0)
			energy = mini(100,energy+8)
			src.energy = mini(100,src.energy+6)
			src.combo = 0
			return "block"
		say("破 防")
		shield_broken=true
		guard_wait = 90
	elif not move.is_empty() and tick < move.start:
		src.say("截 击")
	if state != "hurt" or src.combo_clock<=0:
		src.combo = 0
		src.combo_dmg = 0
		src.juggle_hits=0
	src.combo += 1
	if y<0: src.juggle_hits+=1
	src.combo_clock = 60
	var dmg:int = roundi(data.damage * maxf(0.68,1.0-(src.combo-1)*0.1))
	src.combo_dmg += dmg
	last_damage=dmg
	if not immortal: hp = maxi(0,hp-dmg)
	energy = mini(100,energy+12)
	if data.guard < 100: src.energy = mini(100,src.energy+16)
	invul = 5
	vx = 0.0 if no_push else d*data.push
	flash = 4
	if armor and hp>0: return "hit"
	if (not no_push and data.push >= 6) or hp == 0: vy = -4.1 if hp else -5.0
	buffered = ""
	change("hurt" if hp or data.get("id","")=="throw" else "down", 42 if blocked else data.stun)
	return "break" if blocked else "hit"

# Sprite frame index is shared by the procedural puppet and PNG replacement.

func frame() -> int:
	if state=="tech":
		for i in 6:
			if tick<move.times[i+1]: return i
		return 5
	if state=="heavy":
		if move.has("bridge") and tick<move.start: return move.bridge[tick]
		for i in move.poses.size():
			if tick<move.poses[i].end: return i
		return move.poses.size()-1
	match state:
		"idle": return (step_clock/8)%6
		"walk": return (step_clock/4)%8
		"jump": return 0 if vy < -4 else (1 if vy < 0 else (2 if vy<4 else 3))
		"guard": return 0 if perfect>0 else 1
		"dash": return mini(tick/5,2)
		"hurt": return mini(2,tick*3/maxi(1,duration))
		"down": return mini(3,tick/8)
		"win": return mini(2,tick/10)
	if not move.is_empty():
		var impact:int = FRAMES[state]-3
		if tick < move.start: return tick*impact/move.start
		if tick < move.start+move.active: return impact
		return impact+1+mini(1,(tick-move.start-move.active)*2/(move.end-move.start-move.active))
	return 0
