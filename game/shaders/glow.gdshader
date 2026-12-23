shader_type spatial;
// Panes and fire mouths. COLOR is the light colour; UV2.x is 1 for open fire.
#include "noise.gdshaderinc"
uniform float power = 1.0;
void fragment(){
	float fire=UV2.x; float f=fbm(vec2(UV.x*2.5,UV.y*1.8-TIME*1.7)); 
	float pane=0.65+0.5*fbm(UV*2.0); float fl=0.55+1.3*f*f*2.0;
	vec3 c=mix(COLOR.rgb,mix(vec3(1.0,0.13,0.01),vec3(1.0,0.45,0.08),f),fire);
	ALBEDO=vec3(0.02); EMISSION=c*mix(pane*1.35,fl*2.6,fire)*power; ROUGHNESS=0.3;
}
