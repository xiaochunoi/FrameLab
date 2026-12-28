extends Node
# Compare only the player's contact sound. All fighting events keep their original clock.
const STYLES=["原声","街机脆击","厚重拳"]
const IMPACTS=["heavy","arcade","weight"]
# Offsets measured with the same 250 ms preroll and 1.2 s EBU R128 window.
const TRIM_DB=[0.0,-3.1,-2.3]
const BUS="FrameLab SFX"
const Feel=preload("res://battle/impact_profiles.gd")
const BUSES={"master":"FrameLab Mix","sfx":BUS,"music":"FrameLab Music","ambience":"FrameLab Wind","ui":"FrameLab UI"}
const UI={
	"select":["rook_jade",1.38,-12.5], "confirm":["rook_jade",1.08,-6.0],
	"back":["rook_jade",0.76,-8.0], "pause":["rook_jade",0.60,-10.0],
	"resume":["rook_jade",1.24,-8.0], "round":["rook_mail",0.82,-7.0],
	"countdown":["rook_jade",0.88,-9.0], "go":["rook_stomp",1.19,-4.0],
	"guard_break":["rook_mail",1.45,-5.0], "phase":["rook_warn",0.73,-4.6],
	"full":["parry",0.74,-13.0], "victory":["rook_warn",1.38,-6.0],
	"defeat":["rook_stomp",0.64,-5.0],
}
var shake_strength=1.0
var flash_strength=1.0
var signals=[]
var beds=[]
var last_select=-100
var paused=false
var charge_warning
static var missing=[]
var style=1
var clips = {}
var voices = []
var cursor := 0

func add_voices(count):
	for i in count:
		var v=AudioStreamPlayer.new()
		v.bus=BUS
		add_child(v)
		voices.append(v)

func setup_mix():
	for channel in BUSES:
		var bus=BUSES[channel]
		if AudioServer.get_bus_index(bus)>=0: continue
		AudioServer.add_bus()
		var idx=AudioServer.bus_count-1
		AudioServer.set_bus_name(idx,bus)
		AudioServer.set_bus_send(idx,"Master" if channel=="master" else BUSES.master)
		if channel=="master":
			var limiter=AudioEffectHardLimiter.new()
			limiter.ceiling_db=-1.3
			AudioServer.add_bus_effect(idx,limiter)

func set_volume(channel:String,gain:float):
	if not BUSES.has(channel): return
	var idx=AudioServer.get_bus_index(BUSES[channel])
	if idx<0: return
	AudioServer.set_bus_volume_db(idx,linear_to_db(clampf(gain,0.0001,1)))
	AudioServer.set_bus_mute(idx,gain<=0)

func read_clip(id):
	var path="res://battle/audio/"+id+".wav"
	if FileAccess.file_exists(path):
		var audio=AudioStreamWAV.load_from_file(path)
		if audio and audio.get_length()>0: return audio
	if path not in missing:
		missing.append(path)
		push_warning("音频缺失或损坏，请重新解压游戏文件 "+path)
	var fallback=AudioStreamWAV.new()
	fallback.format=AudioStreamWAV.FORMAT_16_BITS
	fallback.mix_rate=22050
	var samples=PackedByteArray()
	samples.resize(440)
	fallback.data=samples
	return fallback

func _ready():
	setup_mix()
	for id in ["rook_mail","rook_warn","rook_stomp","rook_jade"]:
		ocean_part(id)
	for i in 3:
		var v=AudioStreamPlayer.new()
		v.bus=BUSES.ui
		add_child(v)
		signals.append(v)
	for k in ["arcade","weight"]:
		clips[k]=read_clip(k)
	add_voices(8)
	var rng = RandomNumberGenerator.new()
	rng.seed = 3184
	for k in ["hit","heavy","block","parry","break","swing","dust","power","dash","ready","go","slice","steel"]:
		var len_s = {"hit":0.23,"heavy":0.52,"block":0.19,"parry":0.55,"break":0.4,"swing":0.115,"dust":0.12,"power":0.32,"dash":0.18,"ready":0.26,"go":0.33,"slice":0.18,"steel":0.22}[k]
		var samples = PackedByteArray()
		var n = int(len_s*22050)
		samples.resize(n*2)
		var filtered = 0.0
		for i in n:
			var t = i/22050.0
			var a = float(i)/n
			var noise = rng.randf_range(-1,1)
			filtered = lerpf(filtered,noise,0.24)
			var val = 0.0
			match k:
				"slice":
					val = (noise-filtered)*sin(PI*a)*0.72+sin(TAU*t*(1900-990*a))*sin(PI*a)*0.13
				"steel":
					val = (sin(TAU*t*2150)*0.25+sin(TAU*t*3290)*0.12+noise*0.5*exp(-t*56))
				"swing","dust","dash","power":
					val = filtered*sin(PI*a)*(0.28 if k=="dust" else 0.86)
					if k=="power": val += sin(TAU*t*(80+230*a))*a*0.22
				"parry","block","ready":
					val = sin(t*TAU*(1640 if k=="parry" else 730))*0.32+sin(t*TAU*2683)*0.13+noise*exp(-t*70)
				_:
					var bass = 100 if k=="hit" else 52
					val = 0.68*sin(TAU*(t*bass+2.4*(1-exp(-t*95)))) + filtered*0.85+noise*exp(-t*115)*0.9
					if k=="break": val += noise*0.4
			var envelope = pow(1-a,1.5 if k in ["swing","dash","power"] else 3.5)
			samples.encode_s16(i*2,int(clampf(val*envelope,-1,1)*26000))
		var clip = AudioStreamWAV.new()
		clip.format = AudioStreamWAV.FORMAT_16_BITS
		clip.mix_rate = 22050
		clip.data = samples
		clips[k] = clip

func silence():
	paused=false
	charge_warning=null
	for voice in voices+signals+beds:
		voice.stop()
		voice.stream_paused=false

func _exit_tree():
	silence()
	for voice in voices+signals+beds:
		voice.stream=null
	clips.clear()

func ui_cue(id:String):
	if not UI.has(id) or signals.is_empty(): return
	var slot=0
	if id in ["round","countdown","go","victory","defeat"]: slot=1
	if id in ["full","guard_break","phase"]: slot=2
	if id=="select":
		var now=Time.get_ticks_msec()
		if now-last_select<64: return
		last_select=now
	var voice=signals[slot]
	var settings=UI[id]
	voice.stop()
	voice.stream=clips[settings[0]]
	voice.pitch_scale=settings[1]
	voice.volume_db=settings[2]
	voice.stream_paused=false
	voice.play()

func boss_cue(f):
	if charge_warning and charge_warning.playing and f.state!="burst":
		if charge_warning.stream==clips.rook_warn: charge_warning.stop()
		charge_warning=null
	if f.state=="walk" and f.step_clock%12==5:
		impact([["rook_stomp",0.9 if f.walk_back else 1.07,-15.0]])
	if f.move.is_empty() or not Feel.CPU_SWINGS.has(f.state): return
	var t=f.tick
	var remaining=f.move.start-t
	if t==0:
		if f.state=="burst":
			charge_warning=impact([["rook_warn",1.85,-5.0]])
			duck_whale()
		elif f.state=="kick":
			impact([["rook_stomp",0.74,-6.0]])
			duck_whale()
		else: impact([["rook_mail",1.65 if f.state=="jab" else 1.16,-12.0]])
	if remaining==7 and f.state in ["kick","burst","cross"]:
		var layer=["rook_mail",1.62,-7.0] if f.state=="kick" else ["rook_mail",0.79,-7.0]
		if f.state=="cross": layer=["rook_stomp",1.42,-10.0]
		impact([layer])
	var support=Feel.SWINGS[Feel.CPU_SWINGS[f.state]]
	if remaining==support[3]:
		impact([["strike_"+support[0],support[1]*0.9,support[2]-3]])

func add_bed(id,channel):
	ocean_part(id)
	var track=clips[id]
	track.loop_end=roundi(track.get_length()*track.mix_rate)
	track.loop_mode=AudioStreamWAV.LOOP_FORWARD
	var player=AudioStreamPlayer.new()
	player.stream=track
	player.bus=BUSES[channel]
	add_child(player)
	beds.append(player)

func ocean_part(id):
	# Only load the selected comparison set. Live supers use the separate D mix.
	if not clips.has(id):
		clips[id]=read_clip(id)

func ocean_rate(ids,rate):
	for voice in voices:
		if not voice.playing and not voice.stream_paused: continue
		if clips.find_key(voice.stream) in ids: voice.pitch_scale=rate

func load_abyss():
	# Only the live mixer needs space for long echoes during follow-up combos.
	add_voices(20-voices.size())
	if beds.is_empty():
		add_bed("rook_wind","ambience")
		add_bed("rooftop","music")
	for part in ["charge","rush","hit","wash"]:
		var id="deep_"+part
		clips[id]=read_clip(id)
	clips["deep_call"]=read_clip("strike_whalesong")
	for part in ["light","pierce","heavy","spin","launch","sweep","burst","fist","arc","rise","surf","slam","grip","focus"]:
		var id="strike_"+part
		clips[id]=read_clip(id)

func stop_clip(id):
	for voice in voices:
		if voice.stream==clips[id]:
			voice.stop()

func duck_whale():
	# Leave the attack transient clear, then bring the echo back under the surf.
	for voice in voices:
		if voice.stream==clips.deep_call and voice.playing:
			voice.volume_db=-17.0

func _process(dt):
	if not clips.has("deep_call"): return
	var a=get_parent()
	var b=a.matchplay
	if b and not paused:
		var enabled=a.active and not a.muted and b.playing() and not b.ocean and not b.workshop and not b.rest and not b.guide
		for bed in beds:
			if not enabled:
				if bed.playing: bed.stop()
				continue
			var gain=-12.0 if bed.bus==BUSES.ambience else -16.0 if b.phase==2 else -19.0
			if b.sea.live: gain-=7.0
			if not bed.playing:
				bed.volume_db=-60
				bed.play()
			bed.volume_db=move_toward(bed.volume_db,gain,dt*58.0)
	for voice in voices:
		if voice.stream!=clips.deep_call or not voice.playing or voice.stream_paused: continue
		if voice.volume_db < -7.0 and voice.get_playback_position()>0.72:
			voice.volume_db=move_toward(voice.volume_db,-7.0,dt*22.0)

func cut_windup():
	for voice in voices:
		if voice.stream in [clips.deep_call,clips.deep_charge,clips.deep_rush]:
			voice.stop()

func pause_abyss(value):
	paused=value
	for voice in voices+signals+beds:
		if voice.playing or voice.stream_paused:
			voice.stream_paused=value

func take_voice():
	var slot=voices[cursor]
	# Keep the complete call through long combos without increasing the pool
	# or skipping any cursor slots used by the comparative sound studies.
	if clips.has("deep_call") and slot.stream==clips.deep_call and slot.playing:
		var other=(cursor+1)%voices.size()
		for i in range(1,voices.size()):
			var idx=(cursor+i)%voices.size()
			if not voices[idx].playing:
				other=idx
				break
		voices[cursor]=voices[other]
		voices[other]=slot
		slot=voices[cursor]
	cursor=(cursor+1)%voices.size()
	return slot

func impact(layers):
	# Fixed pitch and calibrated gain per layer. Leave the lab selector alone.
	for layer in layers:
		if layer[0]=="deep_hit": duck_whale()
		if layer[0]=="deep_call": stop_clip("deep_call")
		var voice=take_voice()
		voice.stream=clips[layer[0]]
		voice.stream_paused=false
		voice.pitch_scale=layer[1]
		voice.volume_db=layer[2]
		voice.play()
	return voices[posmod(cursor-1,voices.size())]

func cue(k):
	var name_key=IMPACTS[style] if k=="heavy" else k
	var clip=clips.get(name_key)
	if not clip:
		push_warning("Missing effect "+name_key)
		return
	var voice=take_voice()
	voice.stream=clip
	voice.stream_paused=false
	# The player's whoosh and impact stay at a fixed pitch for repeatable comparisons.
	voice.pitch_scale=1.0 if k in ["swing","heavy"] else randf_range(0.94,1.05)
	voice.volume_db=-6.0+(TRIM_DB[style] if k=="heavy" else 0.0)
	voice.play()
