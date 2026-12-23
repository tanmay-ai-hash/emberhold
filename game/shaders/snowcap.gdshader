shader_type spatial;
// Snow lying on roofs and ledges.
#include "noise.gdshaderinc"
#include "scan.gdshaderinc"
uniform sampler2D drift_c : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D drift_d : filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 wp;
void vertex(){ wp=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; }
void fragment(){ float d=length(VERTEX),near=1.0-smoothstep(25.0,80.0,d); vec2 u=wp.xz*0.36+wp.y*0.11, v=wp.zx*0.13+0.4; float n=tn(wp.xz*0.8+wp.y); vec3 c=mix(texture(drift_c,u).rgb,texture(drift_c,v).rgb,0.45); c=mix(vec3(0.62,0.63,0.66),c,0.25); vec4 q=texture(drift_d,u),q2=texture(drift_d,v);
	ALBEDO=c*mix(vec3(0.98,1.04,1.13),vec3(1.14,1.16,1.19),n); ROUGHNESS=0.72; SPECULAR=0.35; BACKLIGHT=vec3(0.05,0.075,0.11); float g=step(0.996,ih(ivec2(floor(wp.xz*22.0+wp.y*9.0))))*(1.0-smoothstep(8.0,28.0,d)); ROUGHNESS=mix(ROUGHNESS,0.15,g);
	vec3 n0=bump(VERTEX,NORMAL,n,0.12*near); NORMAL=tilt(VERTEX,n0,u,(q.rg*1.5+q2.rg*0.5-1.0),0.8*near); }
