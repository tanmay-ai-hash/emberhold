shader_type canvas_item;
#include "noise.gdshaderinc"
uniform float amount = 0.0;
uniform sampler2D scr : hint_screen_texture, filter_linear;
float ridge(vec2 p){ float s=0.0,a=0.55; for(int i=0;i<5;i++){ float n=1.0-abs(vn(p)*2.0-1.0); s+=a*n*n; p=mat2(vec2(1.6,1.2),vec2(-1.2,1.6))*p+s*0.35; a*=0.5; } return s; }
void fragment(){ vec2 p=UV*2.0-1.0; float e=length(max(abs(p)-vec2(0.35),vec2(0.0)))/0.92; vec2 q=UV*vec2(16.0,9.0);
	float film=fbm(q*0.8), fine=ridge(q*5.5+film*2.0); float reach=clamp(amount,0.0,1.0);
	float m=smoothstep(1.02-0.3*reach,1.75-0.35*reach,e+film*0.5)*smoothstep(0.05,0.5,reach); // a soft rime in the corners
	vec2 off=(vec2(vn(q*5.0),vn(q*5.0+9.0))-0.5)*0.008*m; vec3 c=texture(scr,SCREEN_UV+off).rgb;
	c*=1.0-(0.2+0.18*amount)*smoothstep(0.45,1.4,length(p));
	c=mix(c,vec3(0.5,0.56,0.64)*(0.7+0.35*fine),m*(0.45+0.3*fine)); COLOR=vec4(c+(h21(UV*917.0+fract(TIME))-0.5)*0.012,1.0); }
