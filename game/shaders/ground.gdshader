shader_type spatial;
#include "noise.gdshaderinc"
#include "scan.gdshaderinc"
uniform sampler2D drift_c : source_color, filter_linear_mipmap_anisotropic, repeat_enable; uniform sampler2D drift_d : filter_linear_mipmap_anisotropic, repeat_enable; uniform sampler2D crust_c : source_color, filter_linear_mipmap_anisotropic, repeat_enable; uniform sampler2D crust_d : filter_linear_mipmap_anisotropic, repeat_enable; uniform sampler2D setts_c : source_color, filter_linear_mipmap_anisotropic, repeat_enable; uniform sampler2D setts_d : filter_linear_mipmap_anisotropic, repeat_enable;
float tv(vec2 p){ return textureLod(noise_tex,p/64.0,0.0).r; }
uniform sampler2D trails : filter_linear, repeat_disable, hint_default_black;
uniform float extent = 120.0; uniform sampler2D planks : filter_linear, repeat_disable, hint_default_black; // walkways, softened: wind ridges stay off them
global uniform float storm;
varying vec3 wp; varying float melt_v;
uniform vec2 coal_at = vec2(0.0);
float melt_at(vec2 p){ float d=length(p*vec2(0.8,1.0)); float a=atan(p.y,p.x);
	return 1.0-smoothstep(12.5,21.0,d+4.0*(tv(p*0.22)-0.5)+1.0*sin(a*5.0)); }
float depth_at(vec2 p){ // snow depth in metres
	float drift=0.12+0.36*tv(p*0.11)+0.08*tv(p*0.7);
	vec2 wq=mat2(vec2(0.94,0.34),vec2(-0.34,0.94))*p; float sast=tv(wq*vec2(0.16,0.85)); drift+=(0.2*sast*sast+0.05*tv(wq*vec2(0.5,2.6)))*(1.0-smoothstep(0.0,0.22,texture(planks,(p+vec2(64.0,80.0))/vec2(128.0,160.0)).r));
	drift*=1.0-0.72*smoothstep(0.0,0.10,texture(planks,(p+vec2(64.0,80.0))/vec2(128.0,160.0)).r); // swept clear of the walkways
	float t=texture(trails,p/extent+0.5).r;
	float ridge=smoothstep(0.02,0.16,t)*(1.0-smoothstep(0.16,0.42,t))*0.06; // pushed-up edges
	return max(drift*(1.0-0.86*smoothstep(0.1,0.85,t))+ridge,0.0)*(1.0-melt_at(p)); }
void vertex(){
	vec2 p=(MODEL_MATRIX*vec4(VERTEX,1.0)).xz; float e=0.4;
	float h=ground_base(p)+depth_at(p);
	float hx=ground_base(p+vec2(e,0))+depth_at(p+vec2(e,0)), hz=ground_base(p+vec2(0,e))+depth_at(p+vec2(0,e));
	VERTEX.y=h; NORMAL=normalize(vec3(h-hx,e,h-hz)); wp=vec3(p.x,h,p.y); melt_v=melt_at(p);
}
void fragment(){
	vec2 p=wp.xz; float d=length(VERTEX), near=1.0-smoothstep(18.0,70.0,d), mid=1.0-smoothstep(60.0,150.0,d);
	float t=texture(trails,p/extent+0.5).r; float melt=clamp(melt_v+(tn(p*1.7)-0.5)*0.55*step(0.02,melt_v),0.0,1.0);
	float bare=smoothstep(0.35,0.62,melt); float way=smoothstep(0.0,0.3,texture(planks,(p+vec2(64.0,80.0))/vec2(128.0,160.0)).r); float bt=smoothstep(14.0,30.0,abs(p.x)+abs(p.y)*0.4);
	// fresh drift, two scans turned against each other so the tiling never shows
	mat2 R=mat2(vec2(0.82,0.57),vec2(-0.57,0.82)); vec2 a=p*0.38, b=R*p*0.13; float k=smoothstep(0.38,0.58,tn(p*0.21+7.0));
	vec3 c=mix(texture(drift_c,a).rgb,texture(drift_c,b).rgb,0.35+0.4*k); c=mix(vec3(0.62,0.63,0.66),texture(drift_c,a).rgb,0.22); vec4 qa=texture(drift_d,a), qb=texture(drift_d,b); vec2 nx=(qa.rg*2.0-1.0)*0.75+(qb.rg*2.0-1.0)*0.35;
	float ripple=tn(vec2(p.x*0.9+p.y*0.4,p.y*3.0-p.x*1.1)); vec3 snow=c*mix(vec3(0.96,1.02,1.11),vec3(1.12,1.15,1.19),ripple); float rough=0.78;
	// trampled: boot prints and packed crust beside the walkways and where people work
	float trod=smoothstep(0.2,0.8,t); float tramp=clamp(max(trod,way*0.85)+(tn(p*0.7)-0.5)*0.7*max(trod,way),0.0,1.0); vec2 e=R*p*0.47; vec3 cr=texture(crust_c,e).rgb; vec4 qc=texture(crust_d,e);
	snow=mix(snow,cr*mix(vec3(0.94,0.96,1.0),vec3(0.55,0.53,0.52),smoothstep(0.35,1.0,trod)*0.8),tramp); nx=mix(nx,(qc.rg*2.0-1.0)*2.0,tramp); rough=mix(rough,qc.b,tramp*0.5);
	snow=mix(snow,snow*vec3(0.42,0.41,0.42),smoothstep(0.05,0.4,melt)*0.8); // slush
	vec2 cq=(p-coal_at-vec2(0.0,-1.0))*vec2(0.86,1.0); float cd=length(cq); if(cd<16.0){ cd+=3.2*(tn(p*0.5)-0.5)+1.1*(tn(p*2.3)-0.5); float dust=1.0-smoothstep(6.5,11.5,cd); dust*=smoothstep(0.7-dust*0.55,1.0-dust*0.45,tn(p*2.2)*0.65+tn(p*9.0)*0.5); snow=mix(snow,vec3(0.03,0.031,0.034)*(0.6+cr.r),clamp(dust,0.0,0.95)); }
	vec3 col=snow; vec3 n=tilt(VERTEX,NORMAL,a,nx*0.5,mid*0.95); n=bump(VERTEX,n,ripple*0.5-t*0.7,0.085*near); float ao=1.0;
	if(bare>0.001){ // thawed setts, wet and catching the fire
		vec2 g=p*0.42; vec4 q=texture(setts_d,g); vec3 st=texture(setts_c,g).rgb; st=mix(vec3(dot(st,vec3(0.3,0.59,0.11))),st,0.35)*vec3(0.2,0.215,0.24)*(0.65+0.8*tn(p*0.6)); float wet=smoothstep(0.4,0.6,tn(p*0.45+4.0)); float low=1.0-smoothstep(0.55,0.95,q.a);
		float pool=clamp(wet*(0.55+low),0.0,1.0); st*=1.0-0.5*pool; float rr=mix(q.b*0.85,0.07,pool); vec3 ns=tilt(VERTEX,NORMAL,g,(q.rg*2.0-1.0),1.25*(1.0-0.8*pool)*mid);
		float icy=smoothstep(0.55,0.72,tn(p*0.9+20.0))*(1.0-bare*0.6); st=mix(st,vec3(0.35,0.4,0.46),icy*0.35);
		col=mix(col,st,bare); rough=mix(rough,rr,bare); n=normalize(mix(n,ns,bare)); ao=mix(1.0,q.a,bare); }
	vec2 wd=vec2(0.94,0.34); float ad=dot(p,wd), cd2=dot(p,vec2(-wd.y,wd.x)); float blow=smoothstep(0.50,0.78,tn(vec2(ad*0.16-TIME*(0.9+3.4*storm),cd2*1.15+0.6*sin(ad*0.35)))*0.75+tn(vec2(ad*0.5-TIME*(2.0+5.0*storm),cd2*3.4))*0.3); col=mix(col,vec3(0.78,0.83,0.9),blow*mix(0.10,0.6,storm)*(1.0-0.75*bare*(1.0-storm))); // snow snaking over the ground
	ALBEDO=col; ROUGHNESS=rough; SPECULAR=mix(0.35,0.6,bare); NORMAL=n; AO=ao; AO_LIGHT_AFFECT=0.3;
	float gl=step(0.9975,ih(ivec2(floor(p*26.0))))*near*(1.0-bare)*(1.0-trod); ROUGHNESS=mix(ROUGHNESS,0.12,gl);
	BACKLIGHT=vec3(0.05,0.07,0.1)*(1.0-bare);
}
