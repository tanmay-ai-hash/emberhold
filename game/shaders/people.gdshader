shader_type spatial;
render_mode cull_disabled;
// A jointed walk, shovel, warm-up and haul cycle, posed on the graphics card so a crowd stays cheap.
// UV2.x = body part, COLOR.rgb = cloth colour, COLOR.a = how much personal tint applies.
// INSTANCE_CUSTOM = phase, action (0 walk 1 shovel 2 warm hands 3 haul), effort, seed
#include "noise.gdshaderinc"
global uniform float storm;
varying float glow; varying vec3 tone;
vec3 rx(vec3 v,vec3 p,float a){ float c=cos(a),s=sin(a); v-=p; return p+vec3(v.x,c*v.y+s*v.z,-s*v.y+c*v.z); } // + swings a hanging limb forward
vec3 ry(vec3 v,float a){ float c=cos(a),s=sin(a); return vec3(c*v.x+s*v.z,v.y,-s*v.x+c*v.z); }
vec3 rz(vec3 v,vec3 p,float a){ float c=cos(a),s=sin(a); v-=p; return p+vec3(c*v.x-s*v.y,s*v.x+c*v.y,v.z); }
void vertex(){
	int part=int(UV2.x+0.5); float ph=INSTANCE_CUSTOM.x, seed=INSTANCE_CUSTOM.w; int act=int(INSTANCE_CUSTOM.y+0.5);
	vec3 v=VERTEX, n=NORMAL, O=vec3(0.0); float t=TIME*(0.9+seed*0.3)+seed*40.0; glow=part==11?1.0:0.0; bool lamp=part==11||part==17; float hat=fract(seed*7.31);
	vec3 hipL=vec3(-0.1,0.9,0.0), hipR=vec3(0.1,0.9,0.0), kneeL=vec3(-0.1,0.48,0.0), kneeR=vec3(0.1,0.48,0.0);
	vec3 shL=vec3(-0.205,1.4,0.0), shR=vec3(0.205,1.4,0.0), elL=vec3(-0.23,1.11,0.0), elR=vec3(0.23,1.11,0.0), waist=vec3(0.0,0.92,0.0);
	bool walk=act==0||act==3; float s=sin(ph), c=cos(ph);
	float thL=0.0,thR=0.0,kL=0.0,kR=0.0,aL=0.0,aR=0.0,eL=0.25,eR=0.25,lean=0.05,twist=0.0,bob=0.0,nod=0.0,outA=0.06;
	if(walk){ float str=act==3?0.42:0.5; thL=str*s; thR=-str*s; kL=0.12+0.95*max(0.0,c); kR=0.12+0.95*max(0.0,-c);
		aL=-0.42*s; aR=0.42*s; eL=0.35+0.2*max(0.0,-s); eR=0.35+0.2*max(0.0,s); lean=0.09+storm*0.26; twist=0.09*s; bob=0.03*cos(2.0*ph)-0.025; nod=storm*0.25;
		if(act==3){ lean=0.42+0.05*abs(c); aL=-0.75; aR=-0.75; eL=0.15; eR=0.15; twist=0.05*s; nod=-0.25; }
		else if(storm>0.45&&seed>0.4){ aR=1.75+0.08*sin(t*3.0); eR=1.5; } // shield the face
		else if(seed<0.3){ aL=0.3+0.06*s; eL=0.75; } // carries a lantern steadily
	} else if(act==1){ float dig=0.5+0.5*sin(ph), thr=smoothstep(0.2,0.95,sin(ph-1.9));
		lean=0.24+0.5*dig; twist=-0.25+1.05*thr; aL=0.95-0.25*dig+0.35*thr; aR=0.6-0.3*dig+0.3*thr; eL=0.35; eR=0.75; thL=0.3+0.12*dig; thR=-0.22; kL=0.3+0.28*dig; kR=0.12+0.2*dig; bob=-0.05-0.07*dig; nod=0.12; }
	else { float sh=0.018*sin(t*31.0)*smoothstep(0.1,0.8,sin(t*0.9)); lean=0.1+0.05*sin(t*0.6); aL=0.95+0.12*sin(t*2.3)+sh*3.0; aR=0.95+0.12*sin(t*2.3+1.3)-sh*3.0; eL=0.75; eR=0.75; outA=-0.1;
		float st=smoothstep(0.75,1.0,sin(t*1.4)); thL=0.35*st; kL=0.6*st; twist=sh+0.1*sin(t*0.45); nod=0.1+0.15*sin(t*0.5); }
	// elbows, knees and ankles bend across a soft band instead of hinging like a doll
	if(part==2||lamp){ float w=lamp?1.0:smoothstep(1.19,1.03,v.y); v=rx(v,elL,eL*w); n=rx(n,O,eL*w); if(lamp){ vec3 hang=rx(vec3(-0.236,0.74,0.01),elL,eL); v=hang+rx(v-hang,O,-(eL+aL-lean)); } v=rx(v,shL,aL); n=rx(n,O,aL); v=rz(v,shL,-outA); n=rz(n,O,-outA); }
	if(part==4){ float w=smoothstep(1.19,1.03,v.y); v=rx(v,elR,eR*w); n=rx(n,O,eR*w); v=rx(v,shR,aR); n=rx(n,O,aR); v=rz(v,shR,outA); n=rz(n,O,outA); }
	if(part==1||(part>=14&&part<=16)){ float w=smoothstep(1.42,1.54,v.y); v=rx(v,vec3(0.0,1.46,0.0),-nod*w); n=rx(n,O,-nod*w); }
	if(part!=6&&part!=8&&part!=12){ float w=smoothstep(0.92,1.2,v.y); if(part==2||part==4||part==10||lamp) w=1.0; v=ry(v,twist*w); n=ry(n,twist*w); v=rx(v,waist,-lean); n=rx(n,O,-lean); }
	if(part==12){ float k=clamp((0.97-v.y)/0.38,0.0,1.0); float side=smoothstep(-0.14,0.14,v.x); float a=mix(thL,thR,side)*0.8*k-lean*(1.0-k); v=rx(v,waist,a); n=rx(n,O,a); v.z-=0.055*k*(0.5+storm*1.4)*(walk?1.0:0.0)*(0.6+0.4*sin(t*5.0+v.x*9.0)); v.x+=storm*0.05*k*sin(t*7.0+v.z*12.0); }
	if(part==6||part==8){ bool L=part==6; float th=L?thL:thR, kn=L?kL:kR; vec3 hip=L?hipL:hipR, kp=L?kneeL:kneeR; kp.y=0.5;
		float f=smoothstep(0.16,0.07,v.y)*clamp((kn-th)*0.62,-0.35,0.8); vec3 ank=vec3(kp.x,0.1,0.0); v=rx(v,ank,f); n=rx(n,O,f);
		float w=smoothstep(0.59,0.41,v.y); v=rx(v,kp,-kn*w); n=rx(n,O,-kn*w); float u=smoothstep(1.0,0.86,v.y); v=rx(v,hip,th*u); n=rx(n,O,th*u); }
	if((part==10&&act!=1)||(lamp&&(act!=0||seed>=0.3))||(part==13&&(seed<0.45||act==1))||(part==14&&hat>0.45)||(part==15&&(hat<0.45||hat>0.72))||(part==16&&hat<0.72)) v=vec3(0.0,-3.0,0.0);
	v.y+=bob; VERTEX=v; NORMAL=normalize(n);
	vec3 a=mix(vec3(0.75,0.82,0.98),vec3(1.25,0.95,0.7),seed); if(h21(vec2(seed,3.0))>0.8) a=vec3(1.35,0.66,0.5); tone=mix(vec3(1.0),a*(0.65+0.8*h21(vec2(seed,9.0))),COLOR.a);
}
void fragment(){ float d=length(VERTEX), near=1.0-smoothstep(7.0,26.0,d); float fold=fbm(vec2(UV.x*5.0,UV.y*13.0)), wv=0.5+0.5*sin(UV.x*520.0)*sin(UV.y*520.0); float cloth=step(0.05,COLOR.a);
	vec3 c=COLOR.rgb*tone*(0.55+0.75*fold); c*=1.0-0.18*wv*cloth*(1.0-smoothstep(3.0,9.0,d)); c=mix(c,c*vec3(0.55,0.5,0.46),smoothstep(0.62,0.36,UV.y)*cloth*0.7); // hems are wet and grubby
	ALBEDO=c; ROUGHNESS=mix(0.6,0.95,cloth); SPECULAR=0.25; vec3 nn=FRONT_FACING?NORMAL:-NORMAL; NORMAL=bump(VERTEX,nn,fold,0.02*near*cloth+0.004*near); RIM=0.35*cloth; RIM_TINT=0.6;
	vec3 wn=normalize((INV_VIEW_MATRIX*vec4(NORMAL,0.0)).xyz); ALBEDO=mix(ALBEDO,vec3(0.7,0.75,0.82),smoothstep(0.6,0.95,wn.y+(fold-0.5)*0.7)*(0.25+0.65*storm)*(1.0-glow));
	EMISSION=glow*vec3(1.0,0.36,0.07)*3.2; }
