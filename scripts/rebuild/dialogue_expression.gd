extends RefCounted
## Coordinates in the unscaled dialogue portrait, relative to the face guide.
## Two eye centres, mouth centre, half lip width, brow travel. No atlas edits.
const LANDMARKS := {
	"zhou_portrait":[142,117,195,118,168,160,10,1.0],
	"community_portrait":[143,151,207,151,174,194,12,.48],
	"resident_portrait":[109,153,158,154,131,212,11,1.2],
	"lookout_portrait":[137,93,181,104,148,136,14,.82],
	"chess_raccoon":[166,114,211,93,218,120,13,0.0],
	"mossner_portrait":[174,92,211,95,191,130,10,.38],
	"record_clerk_portrait":[155,110,190,103,175,140,10,.72],
	"beetman_portrait":[147,101,197,114,159,147,13,.8],
	"chef_portrait":[139,178,183,178,163,217,13,.7],
	"guitarist_portrait":[137,92,179,104,149,134,16,.8],
	"xia_portrait":[123,159,171,153,155,195,11,.7],
	"chenyuan_portrait":[145,153,193,157,171,196,14,.65],
	"bookseller_portrait":[143,94,186,94,164,140,12,.45],
	"yu_portrait":[178,129,219,138,187,170,10,.75],
	"grocer_portrait":[152,133,211,133,183,185,6,.7],
	"courier_source":[188,120,232,118,215,159,11,.6],
}
# Independent of pagination, translated wording and the one-shot audio cues.
const ACTING := {
	"grandmother:0/0":"reserved","music_found:2/0":"warm","music_found:2/2":"thoughtful",
	"last_letter:0/0":"thoughtful","last_letter:0/1":"hesitant","last_letter:0/2":"warm",
	"offer:1/6":"thoughtful","offer:1/8":"relieved","offer:1/10":"wry",
	"c09_0393":"question","c09_0394":"wry","c09_0395":"reserved","c09_0397":"playful",
	"food_application:2/17":"warm","rae:2/5":"hesitant","rae:2/7":"warm","rae:2/9":"thoughtful",
	"c24_0077":"question","anonymous:1/5":"surprised","performance:0/2":"warm",
	"xanni:0/1":"question","xanni:0/2":"warm","xanni:0/15":"thoughtful",
	"xanni:0/9":"question","xanni:0/10":"wry","xanni:0/4":"warm",
	"mayor:1/0":"reserved","mayor:1/4":"playful","mayor:1/8":"wry",
	"returned_mayor:1/0":"thoughtful","food_application:3/0":"warm",
	"theo:0/0":"wry","theo:3/0":"reserved","c10_0153":"warm","theo:3/6":"playful",
	"recipe:0/0":"hopeful","recipe:3/0":"relieved","tarot_damage:2/0":"reserved",
	"tarot_damage:2/3":"playful","blank:2/1":"thoughtful","c17_0522":"warm",
	"maya_fracture:1/0":"question","maya_fracture:1/1":"reserved","maya_fracture:1/4":"warm",
	"maya_truth:0/0":"thoughtful","maya_private:0/0":"hesitant","c16_0456":"playful",
	"anonymous:2/0":"question","anonymous:3/0":"reserved","anonymous:3/2":"surprised",
	"cici_forward:2/0":"surprised","cici_forward:2/2":"warm","old_quarrel:7/0":"warm",
	"solmere:1/0":"question","c23_0818":"thoughtful","solmere:1/4":"warm",
	"solmere:2/0":"warm","solmere:3/0":"question","solmere:4/0":"warm",
	"dog_gift:0/0":"hopeful","dog_gift:4/0":"warm","music_home:0/0":"question",
	"music_home:0/2":"playful","c13_0196":"question","c13_0201":"thoughtful",
	"c24_0048":"question","rae:2/6":"warm","rae:2/8":"surprised","c24_0080":"warm"
}
# Eye aperture, brow lift, smile curvature, asymmetry.
const POSE := {
	"hopeful":Vector4(.31,.82,.95,0),"disappointed":Vector4(-.24,-.46,-.45,0),
	"wry":Vector4(-.16,.12,.56,.88),"question":Vector4(.19,.68,-.12,.6),
	"surprised":Vector4(.35,.84,-.32,0),"playful":Vector4(-.26,.48,.9,.68),
	"thoughtful":Vector4(-.22,-.48,-.22,.13),"reserved":Vector4(-.31,-.87,-.59,0),
	"warm":Vector4(-.19,.31,.89,0),"hesitant":Vector4(.08,.5,-.56,.3),
	"relieved":Vector4(-.35,.43,.75,.12)
}
static var ink:Shader
const CODE := """
shader_type canvas_item;
uniform vec2 origin;
uniform vec4 eyes;
uniform vec4 lips;
uniform vec4 pose;
varying vec2 p;
varying vec4 tint;
void vertex(){p=VERTEX+origin;tint=COLOR;}
float eye(vec2 d,float side){
	float aperture=pose.x-side*pose.w*.135;
	float inner=clamp(-side*d.x*.07,-1.,1.);
	float lift=pose.y+side*pose.w*.55+inner*max(-pose.z,0.);
	float lid=1.-smoothstep(4.,16.,abs(d.y));
	float brow=1.-smoothstep(3.,14.,abs(d.y+18.));
	return (d.y*aperture*lid - lift*brow*5.*lips.w - pose.y*lid*1.6)*(1.-smoothstep(8.,21.,abs(d.x)));
}
void fragment(){
	vec2 step_uv=vec2(dFdx(UV.x)/dFdx(p.x),dFdy(UV.y)/dFdy(p.y));
	vec2 delta=vec2(0.);
	delta.y=eye(p-eyes.xy,-1.)+eye(p-eyes.zw,1.);
	vec2 d=p-lips.xy;
	float x=clamp(d.x/lips.z,-1.,1.);
	float weight=(1.-smoothstep(.8,1.85,abs(d.x)/lips.z))*(1.-smoothstep(3.,11.,abs(d.y)));
	delta.y+=weight*(pose.z*(1.65-5.6*x*x)-pose.w*3.4*x+d.y*max(pose.x,0.)*.44);
	delta.x+=weight*d.x*(pose.z*.12+pose.w*.055);
	COLOR=texture(TEXTURE,UV-delta*step_uv)*tint;
}
"""

static func play(pic:TextureRect,key:String,mood:String)->void:
	if not is_instance_valid(pic) or not pic.visible:return
	var id:=key.get_file().get_basename()
	if not LANDMARKS.has(id):return
	var target:Vector4=POSE.get(mood,Vector4.ZERO)
	if not pic.has_meta("acting"):
		if target==Vector4.ZERO or pic.material!=null:return
		if ink==null:
			ink=Shader.new()
			ink.code=CODE
		var mat:=ShaderMaterial.new()
		mat.shader=ink
		var a:Array=LANDMARKS[id]
		var base:=Vector2(40,260) if id=="courier_source" else Vector2(1120,260)
		mat.set_shader_parameter("origin",pic.position-base)
		mat.set_shader_parameter("eyes",Vector4(a[0],a[1],a[2],a[3]))
		mat.set_shader_parameter("lips",Vector4(a[4],a[5],a[6],a[7]))
		mat.set_shader_parameter("pose",Vector4.ZERO)
		pic.material=mat
		pic.set_meta("acting",true)
	var mat:=pic.material as ShaderMaterial
	if mat==null:return
	if pic.get_meta("pose_target",Vector4.ZERO)==target:return
	pic.set_meta("pose_target",target)
	if pic.has_meta("expression_motion"):
		var old:Tween=pic.get_meta("expression_motion")
		if old.is_valid():old.kill()
	var motion:=pic.create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	pic.set_meta("expression_motion",motion)
	var duration:=.21 if mood in ["surprised","question"] else .32
	var start:Vector4=mat.get_shader_parameter("pose")
	var lead:=start.lerp(target,.5)
	lead.z=lerpf(start.z,target.z,.23)
	motion.tween_method(func(v:Vector4):mat.set_shader_parameter("pose",v),start,lead,duration*.42).set_ease(Tween.EASE_IN)
	motion.tween_method(func(v:Vector4):mat.set_shader_parameter("pose",v),lead,target,duration*.58).set_ease(Tween.EASE_OUT)
