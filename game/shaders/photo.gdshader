shader_type spatial;
render_mode cull_disabled;
// A whole picture on a surface (tent faces, crate sides, dials), given real weave, grime and settled snow from the scans. Warm bright parts glow at night when "lamp" is set.
#include "noise.gdshaderinc"
#include "scan.gdshaderinc"
uniform sampler2D pic : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D linen_c : source_color, filter_linear_mipmap_anisotropic, repeat_enable; uniform sampler2D linen_d : filter_linear_mipmap_anisotropic, repeat_enable; uniform sampler2D drift_c : source_color, filter_linear_mipmap, repeat_enable; uniform sampler2D drift_d : filter_linear_mipmap, repeat_enable;
uniform float lamp = 0.0; uniform float relief = 0.02; uniform float weave = 0.0; uniform float gain = 1.1;
global uniform float storm;
varying vec3 wp;
void vertex(){ wp=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; }
void fragment(){ vec3 c=texture(pic,UV).rgb; float l=dot(c,vec3(0.3,0.59,0.11)); vec3 n0=FRONT_FACING?NORMAL:-NORMAL; vec3 wn=normalize((INV_VIEW_MATRIX*vec4(n0,0.0)).xyz); float d=length(VERTEX), near=1.0-smoothstep(14.0,45.0,d); vec3 n=bump(VERTEX,n0,l,relief*near); float r=0.9; c*=gain;
	if(weave>0.0){ vec2 u=UV*vec2(9.0,6.0); vec4 q=texture(linen_d,u); float w=dot(texture(linen_c,u).rgb,vec3(0.33)); c=mix(c,vec3(dot(c,vec3(0.33)))*vec3(0.95,0.97,1.0),0.3)*mix(1.0,w*2.6,0.55*near); c*=0.45+0.95*smoothstep(0.25,0.68,tn(UV*vec2(5.0,3.4)+wp.xz*0.2)); n=tilt(VERTEX,n,u,q.rg*2.0-1.0,1.1*near); r=mix(0.95,q.b,0.4); }
	float g=tn(wp.xz*1.7+wp.y*0.8), g2=tn(wp.xz*6.0+wp.y*5.0); float s=smoothstep(0.46,0.72,wn.y*0.70+(g-0.5)*1.0+(tn(wp.xz*0.5+3.0)-0.5)*0.6+(g2-0.5)*0.12); s=max(s,storm*0.5*smoothstep(0.45,0.7,g)); if(weave<=0.0) s*=0.75;
	vec3 sn=texture(drift_c,wp.xz*0.4).rgb*vec3(1.08,1.14,1.22); vec4 sq=texture(drift_d,wp.xz*0.4); ALBEDO=mix(c,sn,s); NORMAL=normalize(mix(n,tilt(VERTEX,n0,wp.xz*0.4,sq.rg*2.0-1.0,0.9*near),s)); ROUGHNESS=mix(r,0.74,s); SPECULAR=0.2;
	EMISSION=lamp*texture(pic,UV).rgb*vec3(1.3,0.8,0.45)*smoothstep(0.1,0.34,c.r-c.b)*smoothstep(0.28,0.6,l)*2.4; BACKLIGHT=vec3(0.03,0.025,0.02)*lamp; }
