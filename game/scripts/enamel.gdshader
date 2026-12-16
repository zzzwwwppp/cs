shader_type spatial;
render_mode specular_schlick_ggx;
void fragment() {
	vec3 albedo=COLOR.rgb;
	float trim=smoothstep(.38,.70,max(albedo.r,max(albedo.g,albedo.b))-min(albedo.r,min(albedo.g,albedo.b)));
	ALBEDO=albedo;
	ROUGHNESS=.61;
	METALLIC=.12;
	EMISSION=albedo*(.065+trim*.46);
}
