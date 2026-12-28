extends RefCounted
# At 60 Hz, stop is the attacker's pause. Lag is additional pause on the receiver.
# Reaction, camera and spark index the lab's existing libraries. Speed is measured
# in stage pixels/tick. Scale and recoil affect presentation only.
const PRESETS={
	"light":{"title":"轻击","stop":3,"lag":0,"camera":0,"strength":0,"reaction":1,
		"spark":0,"scale":Vector2(0.74,0.74),"angle":0.0,"recoil":1,
		"sound":[["strike_light",1.0,-7.0]],"push":1.1,"lift":0.0},
	"pierce":{"title":"穿透","stop":5,"lag":1,"camera":1,"strength":0,"reaction":2,
		"spark":3,"scale":Vector2(1.08,0.63),"angle":0.0,"recoil":2,
		"sound":[["strike_pierce",1.0,-4.5]],"push":2.1,"lift":0.0},
	"heavy":{"title":"重击","stop":8,"lag":2,"camera":1,"strength":1,"reaction":5,
		"spark":1,"scale":Vector2(1.1,1.1),"angle":0.0,"recoil":4,
		"sound":[["strike_heavy",1.0,-6.8]],"push":4.2,"lift":0.0},
	"spin":{"title":"旋转","stop":7,"lag":1,"camera":3,"strength":1,"reaction":4,
		"spark":2,"scale":Vector2(1.18,0.8),"angle":-0.38,"recoil":3,
		"sound":[["strike_spin",1.0,-3.5],["strike_light",0.83,-9.0]],"push":5.0,"lift":-2.0},
	"launch":{"title":"挑飞","stop":8,"lag":1,"camera":2,"strength":1,"reaction":1,
		"spark":3,"scale":Vector2(1.18,0.70),"angle":-1.34,"recoil":2,
		"sound":[["strike_launch",1.18,-15.5],["strike_heavy",1.18,-7.5]],"push":1.3,"lift":-5.8},
	"sweep":{"title":"扫倒","stop":6,"lag":1,"camera":1,"strength":0,"reaction":3,
		"spark":1,"scale":Vector2(1.24,0.44),"angle":0.0,"recoil":2,
		"sound":[["strike_sweep",1.0,-3.0],["strike_spin",0.72,-10.0]],"push":3.8,"lift":0.0},
	"burst":{"title":"爆发","stop":11,"lag":2,"camera":4,"strength":1,"reaction":5,
		"spark":1,"scale":Vector2(1.26,1.18),"angle":0.0,"recoil":5,
		"sound":[["strike_burst",1.0,-3.8]],"push":10.0,"lift":-4.1},
	"final":{"title":"终结","stop":15,"lag":3,"camera":4,"strength":2,"reaction":4,
		"spark":4,"scale":Vector2(1.34,1.25),"angle":0.0,"recoil":6,
		"sound":[["deep_hit",1.0,0.0]],"push":13.0,"lift":-5.0}
}
# Each technique inherits exactly one preset. Overrides protect follow-up range
# and distinguish close, airborne and finishing blows within the same family.
const MOVES={
	"jab":{"kind":"light"},
	"straight":{"kind":"pierce"},
	"swing":{"kind":"spin"},
	"hook":{"kind":"heavy","stop":6,"push":3.4,"strength":0,"reaction":2,"recoil":3},
	"upper":{"kind":"launch","stun":36},
	"low_punch":{"kind":"light","stop":4,"reaction":2,"push":1.7},
	"air_punch":{"kind":"pierce","push":1.8,"angle":0.52},
	"heavy":{"kind":"heavy","stun":25},
	"light_kick":{"kind":"light","stop":4,"push":1.8,"reaction":4},
	"heavy_kick":{"kind":"heavy","push":7.0,"lift":-3.4,"strength":2},
	"sweep":{"kind":"sweep","trip":true},
	"side_kick":{"kind":"pierce","stop":6,"push":7.6,"strength":1,"reaction":4},
	"spin":{"kind":"spin","stop":9,"push":8.4,"lift":-3.6},
	"fly":{"kind":"heavy","stop":7,"push":5.0,"angle":0.36,"camera":3},
	"low_kick":{"kind":"sweep","stop":4,"push":2.0,"recoil":1},
	"knee":{"kind":"heavy","stop":6,"reaction":2,"push":2.8,"strength":0},
	"tail":{"kind":"spin","push":2.6,"lift":-1.8,"angle":0.22},
	"tide":{"kind":"pierce","stop":6,"push":2.6,"spark":2,"strength":1},
	"geyser":{"kind":"launch","spark":2,"push":3.1,"lift":-6.6,"stun":39},
	"charge":{"kind":"burst"},
	# The grab has a light catch. The body slam plays on floor contact.
	"throw":{"kind":"heavy","stop":4,"lag":0,"camera":0,"spark":0,"recoil":0,
		"sound":[["strike_grip",1.0,-4.0]]},
	"finisher":{"kind":"burst","stop":12,"spark":2,"push":10.5,"lift":-4.6},
	"super_wave":{"kind":"final"}
}
const RIVAL={
	"jab":{"kind":"light","stop":4,"push":1.5},
	"cross":{"kind":"pierce","push":2.0},
	"kick":{"kind":"heavy","push":7.0,"lift":-4.1},
	"air":{"kind":"pierce","angle":0.50,"push":2.5},
	"burst":{"kind":"burst"}
}

# Air movement is a separate cue so missing never produces the impact.
# Per move: source, pitch, gain (dB), frames before the first active frame.
const SWINGS={
	"jab":["fist",1.45,-15.0,4], "straight":["fist",1.19,-13.0,5],
	"low_punch":["fist",1.29,-15.0,4], "air_punch":["arc",1.56,-13.0,5],
	"swing":["arc",1.27,-11.0,7], "hook":["fist",1.06,-12.0,5],
	"upper":["rise",1.04,-9.0,8], "heavy":["fist",0.88,-12.0,5],
	"light_kick":["arc",1.52,-14.0,6], "heavy_kick":["arc",0.96,-10.0,9],
	"sweep":["arc",0.82,-12.0,10], "low_kick":["fist",0.95,-14.0,6],
	"side_kick":["arc",1.12,-12.0,8], "spin":["arc",0.78,-9.5,12],
	"fly":["rise",1.19,-10.0,7], "knee":["fist",1.13,-14.0,5],
	"tail":["surf",0.93,-11.0,10], "tide":["surf",1.34,-12.0,7],
	"geyser":["rise",1.20,-9.0,7], "charge":["fist",1.56,-12.0,2],
	"throw":["fist",0.89,-15.0,6], "finisher":["surf",0.75,-10.0,12]
}
const CPU_SWINGS={"jab":"jab","cross":"straight","kick":"heavy_kick","air":"air_punch","burst":"swing"}
# Pitch ratio, trim in dB. Each contact gets a fresh copy of its sound layers.
const TIMBRE={
	"jab":[1.10,0.0], "low_punch":[0.92,-0.5], "light_kick":[0.85,1.0],
	"straight":[1.04,0.0], "air_punch":[1.16,-0.5], "side_kick":[0.86,1.0],
	"tide":[0.97,0.0], "hook":[1.19,-1.3], "heavy_kick":[0.89,0.5],
	"fly":[1.10,0.0], "knee":[1.29,-1.8], "spin":[0.87,0.7],
	"swing":[1.16,-0.7], "tail":[0.79,-0.5], "low_kick":[1.26,-1.5],
	"geyser":[0.91,-0.5], "finisher":[1.10,0.0]
}
const WATER={"tail":[0.82,-8.0],"tide":[1.40,-10.5],"geyser":[1.09,-7.5],"finisher":[0.88,-9.0]}

static func resolve(id,cpu=false,charge_ticks=0):
	var tune=(RIVAL if cpu else MOVES).get(id,{})
	if tune.is_empty(): return {}
	var f=PRESETS[tune.kind].merged(tune,true)
	f.id=id
	f.sound=f.sound.duplicate(true)
	var adjust=[0.91,-1.5] if cpu else TIMBRE.get(id,[1.0,0.0])
	for layer in f.sound:
		layer[1]*=adjust[0]
		layer[2]+=adjust[1]
	if not cpu and WATER.has(id):
		f.sound.append(["strike_surf",WATER[id][0],WATER[id][1]])
	if id=="charge":
		var ratio=clampf(charge_ticks/42.0,0,1)
		f.sound[0][1]=lerpf(1.15,0.86,ratio)
		f.sound[0][2]=lerpf(-6.0,-3.0,ratio)
		f.push+=5.25*ratio
		f.stop+=roundi(2*ratio)
		f.scale*=1.0+0.15*ratio
		if ratio>0.65: f.strength=2
	return f

static func response(f,src,dst,outcome):
	if dst.hp<=0 or dst.armor or f.id=="throw": return
	if outcome=="hit" and f.has("stun"): dst.duration=f.stun
	if dst.no_push: return
	if f.get("trip",false) and dst.y==0: dst.swept=true
	dst.vx=f.push*src.face
	if f.id=="air_punch" and dst.y<0:
		dst.vy=-1.4
	elif f.lift!=0.0 or dst.y>=0:
		dst.vy=f.lift

static func recoil_offset(f,age):
	if age<=0 or age>f.stop+4: return 0
	var peak=mini(3,f.stop)
	var amount=smoothstep(0.0,float(peak),float(age))*(1.0-smoothstep(float(peak),float(f.stop+4),float(age)))
	return roundi(amount*f.recoil)
