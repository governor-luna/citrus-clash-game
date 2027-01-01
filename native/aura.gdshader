shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled;
uniform float opacity=1.0;
uniform vec4 gold:source_color=vec4(1.0,0.52,0.06,1.0);
float hash(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
float noise(vec2 p){
 vec2 i=floor(p), f=fract(p);f=f*f*(3.0-2.0*f);
 return mix(mix(hash(i),hash(i+vec2(1.,0.)),f.x),mix(hash(i+vec2(0.,1.)),hash(i+vec2(1.,1.)),f.x),f.y);
}
void vertex(){
 float waves=sin(UV.x*37.0+TIME*7.0)*sin(UV.y*15.0-TIME*10.0);
 VERTEX+=NORMAL*waves*0.055;
}
void fragment(){
 float n=noise(vec2(UV.x*16.0,UV.y*6.0+TIME*3.0));
 n=0.65*n+0.35*noise(vec2(UV.x*33.0,UV.y*13.0+TIME*5.0));
 float rim=pow(1.0-abs(dot(normalize(NORMAL),normalize(VIEW))),2.8);
 float bands=smoothstep(0.37,0.78,n);
 float fade=smoothstep(0.0,0.18,UV.y)*smoothstep(1.0,0.7,UV.y);
 ALBEDO=mix(gold.rgb,vec3(1.0,0.97,0.9),n*0.22);
 ALPHA=opacity*clamp(rim*(0.1+bands*0.65)*fade,0.,0.65);
}
