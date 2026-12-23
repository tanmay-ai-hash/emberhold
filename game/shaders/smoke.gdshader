shader_type spatial;
render_mode blend_mix, unshaded, cull_disabled, depth_draw_never, shadows_disabled;
#include "noise.gdshaderinc"
uniform vec3 warm : source_color = vec3(1.0,0.35,0.1);
uniform float warm_amount = 0.0;
uniform vec3 lit : source_color = vec3(0.3,0.33,0.4);
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;
uniform vec3 sun_dir = vec3(0.4,0.5,0.7); varying float life; varying float seed;
void vertex(){ life=INSTANCE_CUSTOM.y; seed=fract(float(INSTANCE_ID)*0.618);
	mat4 m=mat4(INV_VIEW_MATRIX[0],INV_VIEW_MATRIX[1],INV_VIEW_MATRIX[2],MODEL_MATRIX[3]); float a=INSTANCE_CUSTOM.x+seed*6.28; float sc=length(MODEL_MATRIX[0].xyz);
	m=m*mat4(vec4(cos(a)*sc,-sin(a)*sc,0,0),vec4(sin(a)*sc,cos(a)*sc,0,0),vec4(0,0,sc,0),vec4(0,0,0,1)); MODELVIEW_MATRIX=VIEW_MATRIX*m; }
void fragment(){ vec2 p=UV*2.0-1.0; float n=fbm(UV*3.0+seed*31.0+vec2(0.0,TIME*0.08)); float a=smoothstep(1.0,0.15,length(p)+(n-0.45)*1.15);
	float z=texture(depth_tex,SCREEN_UV).r; vec4 q=INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.0-1.0,z,1.0); float gap=clamp((-q.z/q.w+VERTEX.z)*0.5,0.0,1.0);
	vec3 sv=normalize((VIEW_MATRIX*vec4(sun_dir,0.0)).xyz); vec3 nn=normalize(vec3(p.x+(fbm(UV*5.0+seed*17.0)-0.45)*1.5,-p.y+(n-0.45)*1.5,0.55)); float sh=0.5+0.5*dot(nn,sv); ALBEDO=lit*(0.5+0.35*n)*(0.42+1.25*sh*sh)*COLOR.rgb+warm*warm_amount*pow(1.0-life,9.0)*n*n*2.4; ALPHA=a*COLOR.a*gap; }
