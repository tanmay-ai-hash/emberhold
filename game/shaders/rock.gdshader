shader_type spatial;
#include "noise.gdshaderinc"
varying vec3 wp; varying vec3 wn;
uniform float carve = 0.0;
uniform sampler2D cliff_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable; uniform sampler2D ice_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
void vertex(){ vec3 q=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; vec3 o=normalize((MODEL_MATRIX*vec4(NORMAL,0.0)).xyz);
	if(carve>0.0){ vec2 a=q.xz; float b=fbm(vec2(a.x+a.y,q.y*0.45)*0.55), k=floor(fbm(vec2((a.x-a.y)*0.35,q.y*0.8))*7.0)/7.0; float amt=carve*(1.0-smoothstep(0.7,0.95,o.y)); vec3 push=vec3(b-0.5,(b-0.5)*0.25,k-0.5)*1.5; q-=vec3(o.x,0.0,o.z)*(b*0.35+k*0.55-0.15)*amt; q+=push*0.3*amt; VERTEX=(inverse(MODEL_MATRIX)*vec4(q,1.0)).xyz; }
	wp=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; wn=normalize((MODEL_MATRIX*vec4(NORMAL,0.0)).xyz); }
void fragment(){
	vec3 N0=NORMAL; if(carve>0.0){ N0=normalize(cross(dFdx(VERTEX),dFdy(VERTEX))); if(dot(N0,VERTEX)>0.0) N0=-N0; } vec3 W=normalize((INV_VIEW_MATRIX*vec4(N0,0.0)).xyz);
	float id=ih(ivec2(floor(wp.xz*0.17+0.5))); float a=abs(wn.x)>abs(wn.z)?wp.z:wp.x;
	float strata=fbm(vec2(a*0.16,wp.y*1.5+id*9.0)), crack=fbm(vec2(a*2.2,wp.y*0.22)), cut=abs(fract(wp.y*0.24+id)-0.5);
	float h=strata+0.7*crack-0.8*(1.0-smoothstep(0.0,0.03,cut));
	vec3 col=mix(vec3(0.07,0.08,0.1),vec3(0.24,0.255,0.28),strata)*(0.45+0.95*crack)*(0.75+0.5*id);
	vec2 cu=vec2((abs(W.x)>abs(W.z)?wp.z:wp.x)/9.0+id,-wp.y/7.5); vec3 ph=texture(cliff_tex,cu).rgb; float pl=dot(ph,vec3(0.3,0.59,0.11)); col=mix(col,ph*1.05*(0.7+0.6*fbm(cu*2.1)),0.85); h=mix(h,pl*2.2,0.7);
	// frozen falls pour over whole runs of columns
	float run=vn(vec2(atan(wp.x,wp.z)*5.5,1.0)); float fall=smoothstep(0.63,0.7,run+0.1*(fbm(vec2(a*0.5,wp.y*0.12))-0.5))*step(0.5,carve); vec3 ic=texture(ice_tex,vec2(cu.x*2.2,cu.y*0.8)).rgb; col=mix(col,ic*vec3(0.92,1.0,1.04),fall); h=mix(h,dot(ic,vec3(0.4))*1.6+0.5*fbm(vec2(a*1.6,wp.y*0.1)),fall);
	float sn=mix(fbm(vec2(a*0.7,wp.y*0.9)),fbm(wp.xz*0.8),step(0.5,wn.y)); float ledge=smoothstep(0.62,0.76,strata)*0.55*smoothstep(0.35,0.7,sn);
	float s=max(smoothstep(0.45,0.75,W.y+(sn-0.5)*0.4),ledge);
	ALBEDO=mix(col,vec3(0.7,0.77,0.86),s); ROUGHNESS=mix(mix(0.68,0.16,fall),0.8,s); EMISSION=ic*vec3(0.02,0.05,0.07)*fall*(1.0-s); SPECULAR=0.35;
	NORMAL=bump(VERTEX,N0,mix(h,sn*0.5,s),0.6*(1.0-smoothstep(60.0,160.0,length(VERTEX))));
}
