extends "res://battle/puppet.gd"
var rand = RandomNumberGenerator.new()
var moving_lanterns=false

static func lanterns(s,clock,storm,quiet,center=Vector2.ZERO):
	var sway=0.0 if quiet else 0.22 if storm else 0.095
	for side in [-1,1]:
		for k in 2:
			var u=240+side*(222-(15+k*23))
			var angle=sin(clock*0.043+k*1.31+side)*sway
			s.draw_set_transform(center+Vector2(u,95),angle)
			s.box(-1,0,2,11,INK)
			s.box(-4,8,9,16,INK)
			s.box(-5,10,11,12,Color("e04242"))
			s.box(-3,10,7,11,Color("ff8b45"))
			s.box(-1,11,3,8,Color("ffdfa0"))
			s.box(0,24,1,6,Color("ca4343"))
	s.draw_set_transform(center)
	if storm and not quiet:
		for j in 24:
			var x=fposmod(j*87-clock*0.75,492)-6
			var y=181+sin(clock*0.044+j)*4
			s.box(x,y,5+j%7,1,Color(1.0,0.71,0.62,0.31))

func tower(x,y,s,c):
	box(x-1,y-53*s,2,52*s,c)
	for j in 4:
		var w = (13+j*5)*s
		var v = y+(j*14-34)*s
		box(x-w*0.52,v,w*1.04,18*s,c)
		poly([x-w,v-3,x-w*0.55,v-4,x,v-13*s,x+w*0.55,v-4,x+w,v-3,x+w+3,v-7,x+w-1,v+1,x+w*0.55,v+4,x-w*0.55,v+4,x-w+1,v+1,x-w-3,v-7],c)
		for a in [-1,0,1]:
			box(x+a*w*0.3-1,v+5*s,2*s,4*s,Color("ffad67") if j%2==0 else Color("d87160"))

func ridge(base,amp,seedval,col):
	var noise = FastNoiseLite.new()
	noise.seed = seedval
	noise.frequency = 0.013
	for i in range(-132,613):
		var h = round(base+noise.get_noise_1d(i)*amp - abs(i-240)*0.11)
		box(i,h,1,225-h,col)

func _draw():
	rand.seed = 71
	var tones = [Color("28295d"),Color("654880"),Color("c66078"),Color("ff925e"),Color("ffd284"),Color("ee876c")]
	for i in range(-8,211):
		var r = clampf(i/38.0,0,4.99)
		box(-132,i,744,1,tones[int(r)].lerp(tones[int(r)+1],fmod(r,1)))
	for i in 70:
		var x=rand.randi_range(-5,490)
		var y=rand.randi_range(4,100)
		box(x,y,1,1,Color("76ffdfaa"))
	for radius in range(100,34,-3):
		disc(Vector2(239,119),radius,Color(1,0.68,0.28,0.023))
	disc(Vector2(239,119),39,Color("ffdf82"))
	disc(Vector2(239,118),37,Color("fff5b2"))
	for j in 26:
		var x = rand.randi_range(-15,490)
		var y = rand.randi_range(32,150)
		var col=Color(0.45,0.24,0.44,0.31) if y<81 else Color(1,0.52,0.38,0.42)
		for k in 7:
			var w = rand.randi_range(18,76)
			var u = rand.randi_range(-27,24)
			box(x+u-w/2,y+k*2,w,2,col)
		box(x-35,y+14,64,1,Color(1,0.73,0.51,0.52))
	ridge(167,44,2,Color("c57378"))
	ridge(178,52,578,Color("a35b72"))
	ridge(188,43,111,Color("734e72"))
	tower(379,154,0.59,Color("855372"))
	tower(58,143,1.1,Color("533b60"))
	ridge(202,32,529,Color("533b60"))
	for x in range(-8,490,4):
		var h = rand.randi_range(3,18)
		if x>145 and x<320: h/=2
		box(x,193-h,5,h+10,Color("393355"))
		if rand.randf()<0.3: box(x+2,195-h,1,2,Color("ffbc80"))
	for i in 3:
		var x=457+i*19
		var y=149-i*14
		box(x-8,y,16,54,Color("262443"))
		for k in 9:
			var a = y-rand.randi_range(3,30)
			var b = x+rand.randi_range(-23,23)
			disc(Vector2(b,a),rand.randi_range(7,18),Color("383057"))
			disc(Vector2(b+2,a+3),rand.randi_range(7,16),Color("272541"))
	for side in [0,1]:
		var x=18+444*side
		box(x-4,82,8,121,INK)
		box(x-3,84,2,111,Color("723957"))
		box(x-13,80,26,5,INK)
		box(x-6,74,12,7,INK)
		var d=1 if side==0 else -1
		for j in 47:
			box(x+d*j,86+sin(j/46.0*2.5)*10,2,2,INK)
	if not moving_lanterns: lanterns(self,0,false,true)
	box(-132,190,744,4,Color("251f39"))
	box(-132,189,744,1,Color("d57664"))
	for x in range(-143,619,23):
		box(x,189,4,16,Color("28213b"))
		box(x-1,187,6,3,INK)
	box(-132,202,744,76,Color("211f38"))
	box(-132,202,744,2,Color("ffad75"))
	for row in 5:
		var y = [204,211,221,235,252][row]
		var h = [6,9,13,16,20][row]
		for j in range(-6,6):
			var w = 61+row*16
			var x = 240+j*w-(row%2)*w/2
			var col = Color("63445b").lerp(Color("211d36"),row*0.24)
			box(x,y,w-2,h,col)
			box(x,y,w-2,1,col.lightened(0.16))
			for k in 6:
				box(x+rand.randi_range(0,w-22),y+rand.randi_range(1,h-1),rand.randi_range(3,19),1,col.darkened(0.16))
	for j in 65:
		var x=rand.randfn(236,44)
		box(x,rand.randi_range(204,235),rand.randi_range(2,22),1,Color(1,0.55,0.32,0.23))
	for side in [-1,1]:
		var edge=0 if side<0 else 480
		for j in 31:
			var h=rand.randi_range(7,23)
			var x=edge+side*(j*4+9)
			box(x,189-h,5,h,Color("393355"))
			if j%3==1: box(x+1,195-h,2,2,Color("ffc782"))
			box(edge+side*rand.randi_range(1,130),rand.randi_range(10,85),1,1,Color("fffade99"))
		tower(edge+side*61,147,0.94,Color("4c3556"))
