shader_type spatial;
render_mode unshaded,cull_disabled,depth_draw_opaque,fog_disabled;
uniform sampler3D grain : filter_linear,repeat_enable;
uniform vec3 pigment;
uniform sampler2D survey : source_color,filter_linear_mipmap,repeat_disable;
uniform float extent;
uniform float gain = 0.0;
varying vec3 cloud_point;
varying float edge_light;
void vertex(){
 cloud_point=VERTEX;
 edge_light=.5+.5*dot(normalize(NORMAL),normalize(vec3(-.40,.70,-.52)));
}
void fragment(){
 vec3 p=cloud_point*.062;
 float bank=texture(grain,p).r;
 float thread=texture(grain,p*3.4+vec3(.31,.51,.17)).r;
 float glow=pow(1.0-abs(dot(normalize(NORMAL),normalize(VIEW))),2.0);
 float lit=.24+.76*smoothstep(.1,.85,edge_light);
 vec2 photo_uv=.5+vec2(cloud_point.x,-cloud_point.y)/extent;
 vec3 color=textureLod(survey,photo_uv,4.0).rgb;
 vec3 dye=mix(pigment,max(color,pigment*.37),.37);
 vec3 core=dye*lit*(.53+.61*bank+.42*thread);
 vec3 rim=pigment*(.22+.54*lit)+vec3(.18,.23,.31);
 float show_surface=gain*smoothstep(1.1,5.0,length(VERTEX));
 // Fade into the survey and through the close clipping zone without
 // sorting hundreds of overlapping translucent triangles.
 float threshold=fract(52.9829189*fract(dot(FRAGCOORD.xy,vec2(.06711056,.00583715))));
 if (show_surface<threshold)discard;
 ALBEDO=mix(core,rim,glow*.80);
}
