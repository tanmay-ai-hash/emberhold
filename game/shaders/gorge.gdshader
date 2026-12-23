shader_type spatial;
render_mode cull_disabled;
// Broken rock with snow on every ledge, and blue frozen falls. COLOR.r = ice, COLOR.g = 1 on the rock face.
#include "noise.gdshaderinc"
#include "scan.gdshaderinc"
uniform sampler2D strata_c : source_color, filter_linear_mipmap_anisotropic, repeat_enable; uniform sampler2D strata_d : filter_linear_mipmap_anisotropic, repeat_enable; uniform sampler2D strata2_c : source_color, filter_linear_mipmap_anisotropic, repeat_enable; uniform sampler2D strata2_d : filter_linear_mipmap_anisotropic, repeat_enable; uniform sampler2D drift_c : source_color, filter_linear_mipmap_anisotropic, repeat_enable; uniform sampler2D drift_d : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D cliff_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rock_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D ice_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D snow_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float icy = 0.0; uniform float loose = 0.0; // 1 for fallen boulders
global uniform float storm;
varying vec3 wp;
void vertex(){ wp=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; }
uniform float lift = 2.1; // how far the near-black strata scan is brightened
vec3 side(sampler2D cx, vec2 a, vec2 b, vec2 w){ return texture(cx,a).rgb*w.x+texture(cx,b).rgb*w.y; }
void fragment(){
	float d=length(VERTEX), near=1.0-smoothstep(90.0,230.0,d); vec3 fn=normalize(cross(dFdx(VERTEX),dFdy(VERTEX))); if(dot(fn,VERTEX)>0.0) fn=-fn; vec3 sn0=FRONT_FACING?NORMAL:-NORMAL; if(dot(sn0,fn)<0.0) sn0=-sn0;
	float ice=max(COLOR.r*(1.0-loose),icy); float face=max(COLOR.g,loose); vec3 N0=normalize(mix(sn0,fn,mix(0.0,mix(0.3,0.12,ice),face*(1.0-loose)))); vec3 W=normalize((INV_VIEW_MATRIX*vec4(N0,0.0)).xyz);
	vec2 uv=loose>0.5?wp.xz*0.35+wp.y*0.2:vec2(UV.x,-wp.y); vec2 tw=pow(abs(W.xz),vec2(3.0)); tw/=tw.x+tw.y+0.0001; vec2 ux=vec2(wp.z,-wp.y), uz=vec2(wp.x,-wp.y);
	// rock: three scales of the strata scans, seen square-on from the two walls
	vec2 S1=vec2(0.115,0.13)*(1.0+loose*1.6), S2=vec2(0.31,0.34)*(1.0+loose*0.6); float big=tn(vec2(uv.x*0.09,wp.y*0.11)), pick=smoothstep(0.42,0.56,tn(vec2(uv.x*0.21+5.0,wp.y*0.3)));
	bool rocky=ice<0.98&&face>0.02; bool close=d<85.0; vec3 r1=vec3(0.05), r2=vec3(0.03); vec4 d1x=vec4(0.5,0.5,0.8,0.9), d1z=d1x, d2x=d1x, d2z=d1x; vec2 gx=dFdx(ux), gy=dFdy(ux), hx=dFdx(uz), hy=dFdy(uz);
	if(rocky){ r1=textureGrad(strata2_c,ux*S1,gx*S1,gy*S1).rgb*tw.x+textureGrad(strata2_c,uz*S1+0.3,hx*S1,hy*S1).rgb*tw.y; d1x=textureGrad(strata2_d,ux*S1,gx*S1,gy*S1); d1z=textureGrad(strata2_d,uz*S1+0.3,hx*S1,hy*S1); r2=r1*0.55; }
	if(rocky&&close){ r2=textureGrad(strata_c,ux*S2+0.4,gx*S2,gy*S2).rgb*tw.x+textureGrad(strata_c,uz*S2,hx*S2,hy*S2).rgb*tw.y; d2x=textureGrad(strata_d,ux*S2+0.4,gx*S2,gy*S2); d2z=textureGrad(strata_d,uz*S2,hx*S2,hy*S2); }
	vec3 rock=mix(r1*1.0,r2*1.9,0.3+0.4*pick)*lift*mix(0.6,1.25,big); float rl=dot(rock,vec3(0.3,0.59,0.11)); rock=mix(vec3(rl)*vec3(0.9,0.98,1.1),rock,0.22); float ao=mix(dot(vec2(d1x.a,d1z.a),tw),dot(vec2(d2x.a,d2z.a),tw),0.5);
	float streak=tn(vec2(uv.x*1.1,wp.y*0.07)); rock*=mix(1.0,0.55,smoothstep(0.5,0.7,streak)*(1.0-loose)); rock=mix(rock,vec3(0.5,0.58,0.67),smoothstep(0.55,0.75,tn(uv*vec2(0.8,0.5)+9.0))*0.22); // damp runs, rime
	vec2 nx=(d1x.rg*2.0-1.0)*1.2+(d2x.rg*2.0-1.0)*0.9, nz=(d1z.rg*2.0-1.0)*1.2+(d2z.rg*2.0-1.0)*0.9;
	vec3 dN=vec3(0.0,nx.y,nx.x)*tw.x+vec3(nz.x,nz.y,0.0)*tw.y;
	// frozen falls
	vec3 ic=mix(side(ice_tex,ux/vec2(5.5,17.0),uz/vec2(5.5,17.0),tw),side(ice_tex,ux/vec2(2.3,8.0)+0.2,uz/vec2(2.3,8.0)+0.2,tw),0.45); if(icy>0.5) ic=texture(ice_tex,wp.xz*0.4+wp.y*0.3).rgb; float deep=tn(vec2(uv.x*0.7,wp.y*0.16)); float il=dot(ic,vec3(0.33)); ic=mix(vec3(il),ic,0.62); ic=mix(ic*vec3(0.42,0.6,0.72),ic*vec3(0.95,1.03,1.08)+0.03,deep);
	float edge=smoothstep(0.3,0.7,ice+(tn(vec2(uv.x*0.9,wp.y*0.5))-0.5)*0.7+(0.5-ao)*0.3); vec3 c=mix(rock,ic,edge);
	// snow holds on every ledge the scan can show
	vec3 Wd=normalize(W+dN*0.75*near*(1.0-edge)); float grit=tn(wp.xz*0.9+wp.y*0.6), grit2=tn(wp.xz*4.0+wp.y*3.1); float s=smoothstep(0.46,0.62,mix(W.y,Wd.y,0.45)+(grit-0.5)*0.45+(grit2-0.5)*0.3); s=max(s,(1.0-face)*smoothstep(0.2,0.45,W.y+(grit-0.5)*0.3)); s=max(s,storm*0.55*smoothstep(0.45,0.7,grit)); s*=mix(1.0,0.85,loose);
	vec2 su=wp.xz*0.3, sv=wp.zx*0.09; vec3 snow=mix(texture(drift_c,su).rgb,texture(drift_c,sv).rgb,0.5)*mix(vec3(0.94,1.01,1.11),vec3(1.1,1.13,1.18),tn(wp.xz*0.13)); vec4 sq=texture(drift_d,su), sq2=texture(drift_d,sv);
	ALBEDO=mix(c,snow,s); ROUGHNESS=mix(mix(0.8,0.16,edge),0.78,s); SPECULAR=mix(0.35,0.55,edge*(1.0-s)); EMISSION=ic*vec3(0.008,0.028,0.042)*edge*(1.0-s); BACKLIGHT=vec3(0.04,0.06,0.09)*s; AO=mix(1.0,mix(ao,1.0,max(s,edge)),near); AO_LIGHT_AFFECT=0.5;
	vec3 nr=normalize(W+dN*near*(1.0-edge)); vec3 ns=normalize(W+vec3(sq.r+sq2.r-1.0,0.0,1.0-sq.g-sq2.g)*0.9*near); vec3 nv=normalize((VIEW_MATRIX*vec4(normalize(mix(nr,ns,s)),0.0)).xyz);
	NORMAL=bump(VERTEX,nv,il*1.4+tn(vec2(uv.x*2.6,wp.y*0.22))*0.8,0.32*edge*(1.0-s)*(1.0-smoothstep(70.0,190.0,d)));
}
