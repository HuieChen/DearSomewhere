shader_type canvas_item;
render_mode unshaded;
uniform sampler2D fibre : repeat_enable, filter_linear;
uniform float salt;
uniform float leaf;
uniform float age;
uniform int stock;
uniform vec2 sheet;
uniform float curl;
uniform float pitch;
uniform bool flat_sheet;
uniform float strength;

float rand2(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * vec3(.1031,.11369,.13787));
	q += dot(q, q.yzx + 19.19);
	return fract((q.x + q.y) * q.z);
}
float relief(vec2 p){
	return clamp(texture(fibre,p).a*7.1,0.,1.);
}
float rib(float p,float d) {
	return smoothstep(.19,.48,abs(fract(p/d)-.5));
}
void fragment(){
	vec2 p=UV*sheet;
	float x=flat_sheet ? p.x : abs(p.x-sheet.x*.5);
	float w=flat_sheet ? sheet.x : sheet.x*.5;
	float t=x/w;
	float bow=flat_sheet ? 0. : curl*(1.-sin(t*2.4))*(1.-t);
	float y=p.y-bow;
	float paper_h=sheet.y-(flat_sheet ? 0. : curl);
	float rim=flat_sheet ? min(x,w-x) : w-x;
	float edge=min(rim,min(y,paper_h-y));
	float key=salt+leaf*.113+(UV.x>.5 && !flat_sheet ? .27 : .0);
	vec2 offset=vec2(fract(key*9.8),fract(key*15.7));
	// Change the direction and size of the grain with the mill.
	vec2 uv=p*vec2(.00143,.00168)*pitch+offset;
	if(stock==0)uv=vec2(uv.x*.6,uv.y*1.5);
	if(stock==1)uv=vec2(uv.y,uv.x)*1.43;
	if(stock==2)uv=vec2(uv.x*1.35,uv.y*.86);
	if(stock==3)uv=vec2(uv.y,uv.x)*1.19;
	if(stock==4)uv*=.86;
	float a=relief(uv);
	float pulp=relief(uv*.46+offset.yx);
	float micro=relief(uv*2.45+offset);
	float grain=(a-.27)*.26+(pulp-.31)*.18+(micro-.25)*.095;
	float high=0.;
	float low=0.;
	float line=p.y+.49*pulp+.48*sin(uv.x*13.);
	if(stock==0){
		// Laid rag. Wires run across the sheet, chains down the mould.
		grain*=.52;
		low=.071*rib(line,7.6*pitch)+.068*rib(p.x+.4*a,47.*pitch);
		high=.08*rib(line+2.3,7.6*pitch);
		low+=relief(uv*vec2(.28,2.7))*.059;
	}else if(stock==1){
		// Crossed warp and weft of a linen finish.
		grain*=.33;
		low=.062*(rib(p.x,6.2*pitch)+rib(p.y+.4*a,6.4*pitch));
		high=.12*rib(p.x+1.7,6.2*pitch)*rib(p.y+1.8,6.4*pitch);
	}else if(stock==2){
		// Long irregular bast fibres in two directions.
		grain*=.64;
		low=.133*relief(vec2(uv.x*.38,uv.y*2.8+uv.x*.08));
		high=.13*relief(vec2(uv.x*.34,uv.y*2.3-uv.x*.12)+.11);
	}else if(stock==3){
		// Recycled stock with embedded flecks.
		grain*=.61;
		vec2 cell=p/vec2(6.,5.);
		float r=rand2(floor(cell)+offset);
		vec2 local=fract(cell)-.5;
		low+=step(.925,r)*.24*(1.-smoothstep(.07,.21,length(vec2(local.x,local.y*2.+local.x*r))));
	}else{
		// Fine wove, with a much softer cloud in the pulp.
		grain=grain*.48+.087*(relief(uv*.21)-.34);
	}
	float worn=1.-smoothstep(0.,18.+age*48.,edge);
	float cut=1.-smoothstep(.0,3.+age*12.+pulp*6.,edge);
	float tint=age*(.095*worn+.21*cut)*(.93+.33*a);
	float scuff=age*max(0.,a-.48)*worn*.20;
	// Only at the open edges. Keep the text area free of foxing.
	float spots=smoothstep(.64,.91,relief(uv*1.6))*smoothstep(.4,.84,age)*worn*.17;
	float relief_ink=(grain+low-high)*strength*(.84+.38*worn);
	float density=relief_ink+tint+scuff+spots;
	vec3 color=mix(vec3(.46,.31,.17),vec3(.62,.32,.105),worn*age);
	if(density<0.)color=vec3(1.,.997,.96);
	float alpha=max(density,-density*1.65);
	if(!flat_sheet){
		// A turned corner is part of the leaf. It never enters the type area.
		float fold=step(.5,fract(key*17.));
		float dy=mix(y,paper_h-y,fold);
		float width=(17.+26.*age)*(.7+.3*fract(salt*22.));
		float crease=rim+dy-width;
		float use=smoothstep(.35,.70,age)*step(.47,fract(key*7.6));
		float shadow=(1.-smoothstep(0.,8.,abs(crease)))*use;
		float point=1.-smoothstep(-1.,1.,crease);
		color=mix(color,vec3(.38,.21,.09),shadow);
		alpha+=.30*shadow;
		color=mix(color,mix(vec3(.78,.58,.34),vec3(1.,.94,.8),smoothstep(-width,0.,crease)),point*use);
		alpha=mix(alpha,.86,point*use);
	}
	COLOR=vec4(color,clamp(alpha,.0,.94)*smoothstep(-.5,1.,edge));
}
