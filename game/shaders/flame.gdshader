shader_type spatial;
render_mode blend_add, unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
#include "noise.gdshaderinc"
void vertex(){ mat4 m=MODEL_MATRIX; vec3 f=normalize(vec3(INV_VIEW_MATRIX[2].x,0.0,INV_VIEW_MATRIX[2].z)); m[0].xyz=normalize(cross(vec3(0.0,1.0,0.0),f)); m[1].xyz=vec3(0.0,1.0,0.0); m[2].xyz=f; MODELVIEW_MATRIX=VIEW_MATRIX*m; }
void fragment(){ vec2 p=vec2(UV.x*2.0-1.0,1.0-UV.y); float s=NODE_POSITION_WORLD.x*3.1; float n=fbm(vec2(p.x*2.2+s,p.y*2.0-TIME*2.4)), k=fbm(vec2(p.x*5.0-s,p.y*3.5-TIME*4.1));
	float x=p.x+(n-0.47)*1.3*p.y; float w=0.62*pow(max(1.0-p.y,0.0),0.75)*smoothstep(-0.05,0.18,p.y); float a=smoothstep(0.0,0.4,w-abs(x)-(k-0.4)*0.55*p.y); 
	vec3 c=mix(vec3(1.0,0.14,0.01),vec3(1.0,0.55,0.13),clamp(a*1.3-p.y*0.5,0.0,1.0)); ALBEDO=c*a*1.55; }
