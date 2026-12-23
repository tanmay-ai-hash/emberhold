shader_type spatial;
// People made in Blender (tools/blender): real garments over a real body, bent by a 22-bone skeleton whose motion is stored in a texture.
// INSTANCE_CUSTOM = phase, action (0 walk 1 shovel 2 warm hands 3 haul 4 stand), item shown, seed.  UV = material, optional-part number
#include "noise.gdshaderinc"
global uniform float storm;
uniform sampler2D moves : filter_nearest, repeat_disable;
uniform sampler2DArray cloth : filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 rp; varying vec3 rn; varying flat int mat_v; varying flat float seed_v; varying float ao_v; varying vec3 wpos; varying flat float skirt_v;
const vec2 CLIP[6]={vec2(0.0,32.0),vec2(32.0,48.0),vec2(80.0,128.0),vec2(208.0,32.0),vec2(240.0,160.0),vec2(400.0,32.0)};
mat4 bone(int b, int row){ vec4 a=texelFetch(moves,ivec2(b*3,row),0),c=texelFetch(moves,ivec2(b*3+1,row),0),d=texelFetch(moves,ivec2(b*3+2,row),0); return mat4(vec4(a.x,c.x,d.x,0.0),vec4(a.y,c.y,d.y,0.0),vec4(a.z,c.z,d.z,0.0),vec4(a.w,c.w,d.w,1.0)); }
mat4 pose(vec4 bi, vec4 w, int clip, float ph){ float f=fract(ph)*CLIP[clip].y; int n=int(CLIP[clip].y), a=int(f)%n, b=(a+1)%n, o=int(CLIP[clip].x); float k=fract(f); mat4 m=mat4(0.0); for(int i=0;i<4;i++){ if(w[i]<0.004) continue; int j=int(bi[i]*255.0+0.5); m+=(bone(j,o+a)*(1.0-k)+bone(j,o+b)*k)*w[i]; } return m; }
void vertex(){
	float seed=INSTANCE_CUSTOM.w; int act=int(INSTANCE_CUSTOM.y+0.5); int mt=int(UV.x+0.5), only=int(UV.y+0.5); seed_v=seed; mat_v=mt; rp=VERTEX; rn=NORMAL; ao_v=COLOR.a;
	bool gone=(only==1&&INSTANCE_CUSTOM.z<0.5)||(only==2&&act!=1)||(only==3&&seed<0.28)||(only==4&&fract(seed*3.7)<0.45)||(only==5&&(fract(seed*7.3)<0.35||act==3));
	vec3 v=VERTEX, n=NORMAL; if(mt<6&&only!=5) v+=n*(fract(seed*5.1)-0.45)*0.016; // some are wrapped up thicker than others
	float ph=INSTANCE_CUSTOM.x/6.2831853; if(act==2) ph=TIME/8.0+seed*7.0; if(act==4) ph=TIME/11.0+seed*7.0; vec4 w=CUSTOM1/max(0.001,dot(CUSTOM1,vec4(1.0)));
	mat4 m=pose(CUSTOM0,w,act,ph); if(act==0){ float s=smoothstep(0.3,0.75,storm)*step(0.2,fract(seed*2.3)); if(s>0.01) m=m*(1.0-s)+pose(CUSTOM0,w,5,ph)*s; }
	VERTEX=gone?vec3(0.0,-4.0,0.0):(m*vec4(v,1.0)).xyz; NORMAL=normalize(mat3(m)*n); wpos=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
}
void fragment(){
	vec3 c=COLOR.rgb*COLOR.rgb; float d=length(VERTEX), near=1.0-smoothstep(16.0,42.0,d); float r=0.85, m=0.0; vec3 n=NORMAL; vec3 e=vec3(0.0); float dirt=fbm(rp.xy*9.0+rp.z*7.0+seed_v*20.0);
	if(mat_v<7){ // cloth, hide, fur, knit, wood: woven detail from scans, mapped on the unposed body so it never swims
		float sc=mat_v==0?5.0:mat_v==1?6.0:mat_v==2?2.4:mat_v==3?5.5:mat_v==4?6.5:mat_v==5?7.0:2.0; float L=float(mat_v); vec3 w=pow(abs(rn),vec3(4.0)); w/=w.x+w.y+w.z+0.001;
		vec4 a=texture(cloth,vec3(rp.zy*sc,L)), b=texture(cloth,vec3(rp.xy*sc,L)), g=texture(cloth,vec3(rp.xz*sc,L)); vec4 q=a*w.x+b*w.z+g*w.y; float weave=q.r*2.0; c*=0.62*mix(1.0,weave*weave,0.9); r=mix(q.a,0.95,0.35);
		vec2 xy=(q.gb*2.0-1.0)*near*(mat_v==3?1.3:1.0); vec3 t=normalize(cross(vec3(0.0,1.0,0.001),NORMAL)); n=normalize(NORMAL+t*xy.x*1.1+cross(NORMAL,t)*xy.y*1.1); n=bump(VERTEX,n,fbm(vec2(rp.x*16.0+rp.z*9.0,rp.y*7.0)+seed_v*9.0)+0.5*fbm(vec2(rp.x*40.0-rp.z*26.0,rp.y*22.0)),0.034*near);
		if(mat_v==0||mat_v==1||mat_v==2){ float h=fract(seed_v*11.7); c*=(h<0.3?vec3(1.0):h<0.48?vec3(0.72,0.8,0.95):h<0.62?vec3(1.22,0.98,0.76):h<0.78?vec3(0.8,0.88,0.72):vec3(0.62,0.6,0.62))*(0.8+0.4*fract(seed_v*17.3)); }
		if(mat_v==4){ float h=fract(seed_v*29.3); c*=h<0.35?vec3(1.0):h<0.5?vec3(1.5,0.5,0.4):h<0.65?vec3(0.6,0.8,1.15):h<0.8?vec3(1.35,1.0,0.5):vec3(0.55); }
		c=mix(vec3(dot(c,vec3(0.33))),c,0.8)*mix(0.4,1.15,smoothstep(0.28,0.62,dirt)); r=mix(r,0.55,(mat_v==2?0.5:0.0)*(1.0-dirt)); }
	else if(mat_v==7){ r=0.58; c*=0.66*mix(vec3(0.78,0.78,0.78),vec3(1.1,1.0,0.94),fract(seed_v*13.1)); n=bump(VERTEX,n,vn(rp.xy*420.0+rp.z*300.0),0.0011*near); }
	else if(mat_v==8){ m=0.85; r=mix(0.32,0.6,dirt); c*=0.8+0.4*dirt; }
	else if(mat_v==9){ e=vec3(1.0,0.46,0.13)*(3.4+0.5*sin(TIME*9.0+seed_v*30.0)); }
	else if(mat_v==10){ float s=vn(vec2(rp.x*260.0+rp.z*180.0,rp.y*40.0)); c*=0.6+0.8*s; r=0.62; float grey=fract(seed_v*19.7); c=mix(c,vec3(dot(c,vec3(0.4)))*2.2,step(0.7,grey)*0.7); n=bump(VERTEX,n,s,0.004*near); }
	else { r=0.06; }
	// rime on shoulders and hats, packed snow round the boots
	vec3 wn=normalize((INV_VIEW_MATRIX*vec4(NORMAL,0.0)).xyz); float sn=vn(rp.xz*34.0+rp.y*21.0)*0.6+vn(rp.xy*90.0)*0.4; float s=smoothstep(0.55,0.95,wn.y+(sn-0.5)*0.9)*(0.24+0.6*storm); s=max(s,smoothstep(0.13,0.0,rp.y+(sn-0.5)*0.22)*(0.16+0.4*storm)); s=max(s,storm*0.55*smoothstep(0.5,0.75,sn+wn.x*-0.2)); if(mat_v==7||mat_v>8) s*=0.12; if(mat_v==9) s=0.0;
	c=mix(c,vec3(0.72,0.77,0.84),s); r=mix(r,0.8,s); m*=1.0-s;
	ALBEDO=c*1.12; ROUGHNESS=r; METALLIC=m; EMISSION=e; NORMAL=n; AO=ao_v*ao_v; AO_LIGHT_AFFECT=0.45; SPECULAR=mat_v==11?0.8:0.35; if(mat_v<6){ RIM=0.25; RIM_TINT=0.6; } if(mat_v==7) BACKLIGHT=vec3(0.07,0.02,0.014);
}
