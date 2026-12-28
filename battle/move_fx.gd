extends RefCounted
# All positions are relative to the fighter's foot pivot, in 480 x 270 stage units.
const ICE=Color("e2ffff")
const FOAM=Color("6dfcfd")
const SEA=Color("2796ea")
const DEEP=Color("1553b4")
const SUN=Color("ffbb66")

static func trail(c,points,z,alpha):
	var strip=PackedVector2Array()
	for p in points: strip.append(p*z)
	c.draw_polyline(strip,Color(DEEP,0.62*alpha),9*z)
	c.draw_polyline(strip,Color(FOAM,0.85*alpha),4*z)
	c.draw_polyline(strip,Color(ICE,alpha),1.5*z)

static func shape(c,points,base,z,col):
	var poly=PackedVector2Array()
	for i in range(0,points.size(),2):
		poly.append((base+Vector2(points[i],points[i+1]))*z)
	c.draw_colored_polygon(poly,col)

static func whale(c,p,z,a):
	# Crescent flukes and a bright ventral stripe make the wave readable in silhouette.
	shape(c,[-74,6,-97,-2,-109,-21,-98,-18,-85,-10,-81,-24,-71,-34,-70,-12,-64,1],p,z,Color(SEA,a))
	shape(c,[-84,-7,-57,1,-27,-18,-8,-22,12,-21,26,-14,33,-4,32,5,23,14,8,20,-11,20,-36,15,-63,7,-83,1],p,z,Color(SEA,a))
	shape(c,[-65,5,-29,10,1,12,24,8,32,3,24,14,9,20,-11,20,-38,14],p,z,Color(ICE,a))
	shape(c,[-39,4,-7,6,-24,20,-52,27,-43,18],p,z,Color(DEEP,a))
	trail(c,[p+Vector2(-72,1),p+Vector2(-50,-4),p+Vector2(-20,-20),p+Vector2(6,-22),p+Vector2(24,-14)],z,a)
	c.draw_circle((p+Vector2(14,-4))*z,3*z,Color(DEEP,a))
	c.draw_circle((p+Vector2(15,-5))*z,1.4*z,Color(ICE,a))

static func paint(c,m,t,z):
	var id=m.id
	var windup=t<m.start
	if id in ["tide","geyser","finisher","super_wave","charge"] and windup and t>=m.times[1]:
		var p=Vector2(24,-49)
		var r=float(t-m.times[1])/(m.start-m.times[1])
		var col=SUN if id=="charge" else FOAM
		for i in 8:
			var v=Vector2.from_angle(i*PI/4+t*0.24)
			var at=p+v*(6+(1-r)*32)
			c.draw_line(at*z,(at+v*6)*z,Color(col,0.9),z*1.8)
		c.draw_arc(p*z,z*(8+10*r),0,TAU,22,Color(col,0.7),z*2)
		return
	if t<m.start-2 or t>=m.times[4]+5: return
	var f=clampf(float(t-m.start+2)/(m.active+2),0,1)
	var a=clampf(float(m.times[4]+5-t)/6,0,1)
	if id=="parry" or id=="block":
		var x=(41+8*f)*z
		c.draw_arc(Vector2(x-31*z,-57*z),z*35,-1,1,19,Color(FOAM if id=="parry" else SUN,a),z*3)
		if id=="parry": c.draw_arc(Vector2(x-31*z,-57*z),z*40,-0.7,0.7,18,Color(ICE,a),z)
		return
	if id in ["swing","hook","upper","spin","tail","sweep"]:
		var line=[]
		for i in 10:
			var q=f*float(i)/9
			match id:
				"hook": line.append(Vector2(17+39*sin(q*2.2),-26-27*q))
				"upper": line.append(Vector2(27+17*sin(q*PI),-36-65*q))
				"swing": line.append(Vector2(-7+68*sin(q*1.8),-67-13*sin(q*PI)))
				_: line.append(Vector2(-23+q*m.reach,m.y+10*sin(q*PI)))
		if f>0.0:
			for i in range(1,10):
				c.draw_line(line[i-1]*z,line[i]*z,Color(FOAM if id=="tail" else ICE,a*i/12.0),z*(0.6+i*0.22))
		return
	if id not in ["tide","geyser","finisher","super_wave","charge"]: return
	var tip=Vector2(m.reach,-47)
	match id:
		"tide":
			tip=Vector2(51+27*f,-59)
			for j in 2:
				var line=[]
				for i in 14:
					var q=i/13.0
					line.append(Vector2(6+q*(tip.x-6),-59+sin(7*q-t*0.8+j*PI)*(1-q)*13))
				trail(c,line,z,a)
		"geyser":
			tip=Vector2(48,35-150*f)
			for j in 3:
				var line=[]
				for i in 12:
					var q=i/11.0
					line.append(Vector2(48+sin(q*5+t*0.5+j*2)*(5+12*q),lerpf(37,tip.y,q)))
				trail(c,line,z,a)
		"finisher":
			tip=Vector2(64+f*54,-100)
			for j in 3:
				var line=[]
				for i in 23:
					var q=i/22.0
					var angle=q*10+j*2+t*0.66
					line.append(Vector2(tip.x+sin(angle)*(9+q*26),-q*105+cos(angle)*5))
				trail(c,line,z,a)
		"super_wave":
			tip=Vector2(62+185*f,-49-19*sin(PI*f))
			for j in 3:
				var line=[]
				for i in 20:
					var q=i/19.0
					line.append(Vector2(34+(tip.x-34)*q,-6-31*q*q+sin(q*10-t*0.55+j*2)*9))
				trail(c,line,z,0.8*a)
			whale(c,tip-Vector2(28,0),z,a)
		"charge": tip=Vector2(57,-7)
	for i in 14:
		var v=Vector2.from_angle(i*2.4+0.5)
		var d=8+f*(10+3*(i%5))
		c.draw_line((tip+v*d)*z,(tip+v*(d+3+i%6))*z,Color(SUN if id=="charge" else ICE,a),z*(1+i%2))
