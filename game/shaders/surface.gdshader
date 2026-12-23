shader_type spatial;
// Every hard surface: a scanned material laid out in metres, then rust, soot, hoarfrost and settled snow on top.
#include "noise.gdshaderinc"
#include "scan.gdshaderinc"
uniform sampler2D scan_c : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D scan_d : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D drift_c : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D drift_d : filter_linear_mipmap, repeat_enable;
uniform vec2 scan_scale = vec2(0.5); uniform float gain = 1.0; uniform float relief = 1.0; uniform bool turn = false;
uniform vec3 tint : source_color = vec3(0.4); uniform float keep = 0.0; uniform float mean = 0.12; // keep: how far the paint colour replaces the scan's own; mean: the scan's average brightness
uniform float metal = 0.0; uniform float polish = 0.0; uniform float snow = 1.0; uniform float rusty = 0.3; uniform float dull = 0.0; uniform float still = 1.0;
global uniform float storm;
varying vec3 wp; varying vec3 wn;
void vertex(){ wp=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; wn=normalize((MODEL_MATRIX*vec4(NORMAL,0.0)).xyz); }
void fragment(){
	float d=length(VERTEX), near=1.0-smoothstep(45.0,110.0,d); vec2 u=(turn?UV.yx:UV)*scan_scale; vec2 sp=UV+wp.xz*0.31*still;
	vec3 c=texture(scan_c,u).rgb*gain; vec4 q=texture(scan_d,u); float l=dot(c,vec3(0.3,0.59,0.11)); vec3 col=mix(c,tint*l/(mean*gain),keep)*COLOR.rgb;
	float big=tn(sp*0.23+wp.y*0.17*still), fine=tn(sp*3.1+wp.y*1.3*still); float r=q.b, m=metal, ao=q.a;
	if(metal>0.0){ // bare metal keeps its shine where rust and flaking paint have not reached
		float rust=smoothstep(0.62-0.3*rusty,0.86-0.3*rusty,big*0.62+fine*0.5); rust=max(rust,smoothstep(0.25,0.7,(c.r-c.b)/(c.r+0.02))*(1.0-keep)*0.9);
		col=mix(col,vec3(0.085,0.036,0.018)*(0.5+1.1*fine),rust*0.75); m*=1.0-0.85*rust; r=mix(mix(r,0.3,polish)+dull,0.86,rust); }
	col*=0.6+0.75*big; // weather
	float soot=smoothstep(0.52,0.8,tn(vec2(sp.x*0.9+wp.z*0.4*still,wp.y*0.12*still+UV.y*0.05))); col*=1.0-0.42*soot;
	vec3 n=tilt(VERTEX,NORMAL,u,(q.rg*2.0-1.0),relief*near);
	// hoarfrost creeps over everything cold
	float hoar=smoothstep(0.5,0.78,fine*0.55+big*0.45)*(0.16+0.4*storm)*min(1.0,snow*1.4)*mix(1.0,0.45,metal); col=mix(col,vec3(0.52,0.59,0.68),hoar*0.55); r=mix(r,0.7,hoar); m*=1.0-hoar*0.7;
	// settled snow, thinner where the surface is steep or the grain stands proud
	float sn=tn(wp.xz*1.3+wp.y*0.7); float up=smoothstep(0.44,0.74,wn.y+(sn-0.5)*0.62+(0.6-ao)*0.25);
	float blown=smoothstep(0.62,0.95,wn.x*-0.55+wn.z*0.25+sn*0.75)*(0.22+storm*0.6); up*=mix(1.0,smoothstep(0.43,0.55,sn*0.7+tn(wp.xz*5.0)*0.35),1.0-smoothstep(0.6,1.0,snow));
	float s=clamp(max(up,blown)*min(1.0,snow*1.35),0.0,1.0)*smoothstep(13.0,17.5,length(wp.xz)+wp.y*0.05);
	vec2 su=wp.xz*0.4, sx=dFdx(su), sy=dFdy(su); vec3 sc=vec3(0.6); vec4 sd=vec4(0.5); if(s>0.01){ sc=textureGrad(drift_c,su,sx,sy).rgb; sd=textureGrad(drift_d,su,sx,sy); } col=mix(col,vec3(0.98,1.03,1.1)*sc*1.15,s); r=mix(r,0.72,s); m*=1.0-s; ao=mix(ao,1.0,s);
	ALBEDO=col; ROUGHNESS=clamp(r,0.12,1.0); METALLIC=m; AO=mix(1.0,ao,near); AO_LIGHT_AFFECT=0.35; SPECULAR=0.4;
	NORMAL=normalize(mix(n,tilt(VERTEX,NORMAL,wp.xz*0.4,sd.rg*2.0-1.0,0.8*near),s));
}
