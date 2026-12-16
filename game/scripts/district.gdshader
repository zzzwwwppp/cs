shader_type spatial;
render_mode specular_schlick_ggx;
uniform sampler2D ground : filter_linear_mipmap, repeat_enable;
uniform int zone;
uniform bool fine;
varying vec3 location;
varying vec3 axis;

void vertex() {
	location=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	axis=MODEL_NORMAL_MATRIX*NORMAL;
}

float seam(vec2 p){
	vec2 width=max(fwidth(p),vec2(.0001));
	vec2 edge=abs(fract(p+.5)-.5);
	vec2 band=1.-smoothstep(.002-width*.5,.002+width*.8,edge);
	return max(band.x,band.y)*clamp(.015/max(width.x,width.y),0.,1.);
}
void fragment() {
	vec3 base=COLOR.rgb;
	vec2 p=location.xz;
	float h=location.y;
	float noise=texture(ground,p*.034).g-.5;
	float illum=mix(.81,1.,smoothstep(.0,2.7,h));
	if (axis.y>.82 && abs(h)<.055) {
		float ao=texture(ground,(p+vec2(24.,30.))/vec2(48.,60.)).r;
		illum=ao;
		if(fine) {
			float grain=texture(ground,p*.154).g-.5;
			illum*=1.+.081*noise+.049*grain;
			if(zone==1) {
				illum*=1.-.13*seam(p/vec2(1.52,1.1)+vec2(.5*mod(floor(p.y/1.1),2.),0.));
				illum*=.96+.035*sin(p.x*1.8+p.y+noise*.17);
			} else if(zone==2) {
				illum*=.97+.024*sin(p.x*2.6+p.y*1.35+3.*noise);
			} else if(zone==3 || zone==4) {
				illum*=1.-.21*seam(p/3.45);
			}
		}
	}
	if(zone==4){
		float bright=max(max(base.r,base.g),base.b);
		float tint=bright-min(min(base.r,base.g),base.b);
		float neon=smoothstep(.37,.84,tint)*smoothstep(.49,.89,bright);
		EMISSION=base*neon*.88 + vec3(.022,.04,.083)*smoothstep(-.6,.15,h);
		if (fine && axis.y>.95 && abs(h)<.013) {
			float ripple=texture(ground,p*vec2(.021,.185)).g;
			float wet=pow(ripple,1.6)*.48;
			vec3 pool=mix(vec3(.02,.55,.93),vec3(.94,.04,.64),smoothstep(-5.,7.,p.x));
			EMISSION+=pool*wet*(.45+.55*cos(p.x*2.4+noise*.32));
		}
	}
	ALBEDO=base*illum;
	ROUGHNESS=.83;
}
