shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
// Marks on the ground: free plots, the chosen building, warmth. INSTANCE_CUSTOM = colour and strength
varying flat vec4 c;
void vertex(){ c=INSTANCE_CUSTOM; if(c.a<0.01) VERTEX=vec3(0.0,-5.0,0.0); }
void fragment(){ vec2 p=UV*2.0-1.0; float r=length(p); float ring=smoothstep(0.98,0.93,r)*smoothstep(0.82,0.89,r); float a=atan(p.y,p.x)*6.0/3.14159; ring*=smoothstep(0.08,0.14,abs(fract(a)-0.5)); ALBEDO=c.rgb*1.4; ALPHA=clamp(ring*0.95+smoothstep(0.95,0.0,r)*0.20+smoothstep(0.93,0.90,r)*0.05,0.0,1.0)*c.a*(0.85+0.15*sin(TIME*2.0)); }
