shader_type spatial;
render_mode specular_schlick_ggx;
uniform sampler2D pigment : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normals : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D packed_orm : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D irradiance : filter_linear_mipmap, repeat_disable;
uniform sampler2D aggregate : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D wear : source_color, filter_linear_mipmap, repeat_enable;
uniform vec4 tuning; // pigment gain, desaturation, metalness floor, emissive intensity
uniform int family; // 0 architectural, 1 deck, 2 glazing, 3 leaves, 4 road markings
uniform int zone;
uniform int quality;
varying vec3 world;
varying vec3 axis;
void vertex(){
	world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	axis=MODEL_NORMAL_MATRIX*NORMAL;
	if (family==3) VERTEX.x+=.053*sin(TIME*1.74+world.z+world.y*2.)*max(0.,world.y-3.);
}
void fragment(){
	vec3 tex=texture(pigment,UV).rgb;
	vec3 orm=texture(packed_orm,UV).rgb;
	vec3 paint=COLOR.rgb;
	vec2 pos=world.xz;
	float height=world.y;
	vec3 baked=texture(irradiance,vec2(pos.x/48.+.5,pos.y/60.+.5)).rgb;
	float dirt=texture(wear,vec2(world.x+world.z,world.y+world.z*.31)*.19).r;
	float nrm=.78;
	float wet=0.;
	vec3 extra=vec3(0.);
	float l=dot(tex,vec3(.25,.63,.12));
	vec3 tinted=mix(tex,vec3(l),tuning.g)*tuning.r;
	vec3 base=paint*tinted;
	if(family==1){
		float macro=texture(aggregate,UV*.32).r;
		float f=smoothstep(.29,.68,macro);
		vec2 rotated=vec2(UV.y,-UV.x)*.81+vec2(.3,.55);
		vec3 second=texture(pigment,rotated).rgb;
		base=mix(tinted,mix(second,vec3(second.r),tuning.g)*tuning.r,f*.68);
		if(zone==0||zone==3){
			float apron=zone==0?abs(pos.x)-9.8:7.-abs(pos.x);
			float edge=smoothstep(-.38,.38,apron+(macro-.5)*1.2);
			vec3 other=texture(aggregate,pos*.145).rgb;
			base=mix(base,other*vec3(1.,1.08,1.19),edge);
			float joints=min(abs(fract(pos.x*.25)-.5),abs(fract(pos.y*.25)-.5));
			base*=1.-edge*.33*(1.-smoothstep(.001,.004+fwidth(joints),joints));
		}
		base*=.84+.32*macro;
		wet=baked.b;
		if(zone==4) wet=.52+.48*wet;
		if(zone==2)wet*=.46;
		base*=1.-wet*.38;
		nrm=1.23-wet*.91;
		if(zone==4){
			vec3 e=vec3(0.);
			for(int j=0;j<4;j++){
				float s=mod(float(j),2.)*2.-1.;
				vec2 center=j<2?vec2(-10.,s*6.3):vec2(15.,s*7.2);
				vec3 col=j<2?vec3(.01,.68,.94):vec3(1.,.06,.36);
				vec2 r=(pos-center)*vec2(.27,.123);
				e+=col/(1.+dot(r,r)*2.);
			}
			extra=e*wet*(.28+.78*dirt);
		}
	} else if(family==2){
		base=paint*.69+vec3(.016,.05,.08);
		orm.g=.15;
		orm.b=.48;
		nrm=.09;
	} else if(family==4){
		base=paint*mix(.42,1.,smoothstep(.21,.55,dirt));
		nrm=.18;
	} else {
		float rust=smoothstep(.56,.78,texture(wear,UV*.58).r)*tuning.b;
		base=mix(base,vec3(.32,.123,.052),rust*.26);
		base*=mix(.84,1.,smoothstep(.0,.66,height)+.02);
		if(tuning.a>0.)base=paint;
	}
	float influence=(1.-smoothstep(.15,4.,abs(height)))*float(abs(pos.x)<23.&&abs(pos.y)<29.);
	if(family!=1)influence*=.54;
	float occlusion=mix(1.,baked.r,influence);
	ALBEDO=clamp(base*occlusion,vec3(0.),vec3(1.));
	AO=mix(.64,1.,orm.r)*occlusion;
	METALLIC=max(orm.b*.57,tuning.b)*(1.-wet*.34);
	ROUGHNESS=mix(clamp(orm.g,.16,.95),.075,wet);
	if(quality>0){
		NORMAL_MAP=texture(normals,UV).rgb;
		NORMAL_MAP_DEPTH=nrm;
	}
	vec3 bounce=baked.g*base*influence*(zone==2?vec3(.52,.86,1.):vec3(.95,.79,.55));
	EMISSION=paint*tuning.a+extra+bounce*.74;
}
