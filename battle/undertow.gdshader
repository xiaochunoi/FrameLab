shader_type canvas_item;
render_mode unshaded;
uniform float depth = 0.0;
uniform float phase = 0.0;
uniform float pulse = 0.0;
uniform vec2 center = vec2(.638,.58);
uniform vec4 tint : source_color = vec4(0.05,0.30,0.55,1.0);
void fragment() {
	vec2 uv = floor(UV * vec2(480.,270.)) / vec2(480.,270.);
	vec2 p = uv - vec2(.56,.52);
	float x = uv.x + uv.y*.21 + .013*sin(uv.y*5.0+phase);
	float ray = max(0.,.6*sin(31.*x + phase) + .24*sin(67.*x-phase*.7)+.15*cos(112.*x+phase));
	float falloff = pow(1.-uv.y,2.);
	float halo = max(0.,1.-length(p*vec2(1.28,1.02))*1.8);
	vec3 sea = vec3(.009,.016,.078) + tint.rgb*(.29*halo+.20*falloff + .68*ray*falloff);
	float wave = length((uv-center)*vec2(1.78,1.));
	sea += tint.rgb*max(0.,1.-abs(wave-pulse*1.1)*10.)*(1.-pulse)*pulse*3.;
	COLOR = vec4(sea,depth);
}
