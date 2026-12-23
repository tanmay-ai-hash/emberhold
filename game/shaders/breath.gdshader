shader_type spatial;
render_mode blend_mix, unshaded, cull_disabled, depth_draw_never, shadows_disabled;
// Breath freezing in the air. One puff per person, hung from the mouth. INSTANCE_CUSTOM.w = seed
#include "noise.gdshaderinc"
global uniform float storm;
uniform vec3 lit : source_color = vec3(0.6);
varying float a_v; varying float s_v;
void vertex(){ float seed=INSTANCE_CUSTOM.w, u=fract(TIME/(2.9+seed)+seed*13.0)/0.6; float k=clamp(u,0.0,1.0); a_v=smoothstep(0.0,0.12,u)*pow(1.0-k,1.4)*(1.0-0.7*storm)*INSTANCE_CUSTOM.z; s_v=seed*40.0+floor(TIME/(2.9+seed));
	vec3 c=(MODEL_MATRIX*vec4(0.0,0.10*k*k,0.05+0.42*(1.0-pow(1.0-k,2.0)),1.0)).xyz+vec3(0.12,0.0,0.04)*k*(1.0+6.0*storm); float r=mix(0.05,0.30,sqrt(k))*step(u,1.0)*step(0.01,a_v); VERTEX=(VIEW_MATRIX*vec4(c,1.0)).xyz+vec3(VERTEX.xy*r,0.0); MODELVIEW_MATRIX=mat4(1.0); }
void fragment(){ vec2 p=UV*2.0-1.0; float n=fbm(UV*3.5+s_v); ALBEDO=lit*(0.8+0.4*n); ALPHA=smoothstep(1.0,0.1,length(p)+(n-0.45)*0.9)*a_v*0.42*smoothstep(1.0,3.0,length(VERTEX)); }
