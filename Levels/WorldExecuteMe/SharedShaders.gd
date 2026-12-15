class_name WEMSharedShaders
extends RefCounted

# Shared lit vertex-color shader modes (render_mode cull_disabled; opaque, no discard, no vertex displacement)
const LIT_DYNAMIC_RAIL: int = 0
const LIT_CHIME_BAR: int = 1
const LIT_ARC_WALLS: int = 2
const LIT_DB_BASE: int = 3
const LIT_DB_PLATTER: int = 4
const LIT_POINT_ANCHOR: int = 5
const LIT_POINT_CRYSTAL: int = 6
const LIT_SECONDARY_BEAD: int = 7
const LIT_DIM_STRUT: int = 8
const LIT_ERASE_TILES: int = 9
const LIT_ERASE_BLOCKS: int = 10
const LIT_M60_VOXELS: int = 11
const LIT_BAKED_BARRIER: int = 12

# Shared unshaded blend_mix shader modes (render_mode cull_disabled, unshaded, blend_mix, depth_draw_never;)
const MIX_DROP_FORWARD_GUIDES: int = 0
const MIX_CLOUD_CRUISE_RINGS: int = 1
const MIX_CLOUD_CRUISE_RAFTS: int = 2
const MIX_POINT_RETICLE: int = 3
const MIX_POINT_TRAIL: int = 4
const MIX_ROUTE_TURN_ANCHORS: int = 5

# Shared unshaded blend_add shader modes (render_mode cull_disabled, unshaded, blend_add, depth_draw_never, fog_disabled;)
const ADD_DB_GLOW: int = 0
const ADD_ERASE_WAVE: int = 1
const ADD_IMPACT_RIPPLE: int = 2

# Shared lit discard shader modes (render_mode cull_disabled; lit with discard)
const DISCARD_M60_CUT: int = 0
const DISCARD_ERASE_DEBRIS: int = 1
const DISCARD_EXEC3_SHARDS: int = 2

# Shared lit cull_back shader modes (render_mode cull_back; opaque, no discard)
const CULLBACK_FADED_PILLAR: int = 0
const CULLBACK_PYRAMID_OBSIDIAN: int = 1
const CULLBACK_DROP_CHUTE_RAILS: int = 2

static var _sharedLitVColShader: Shader = null
static var _sharedUnshadedMixShader: Shader = null
static var _sharedUnshadedAddShader: Shader = null
static var _sharedLitDiscardShader: Shader = null
static var _sharedLitCullBackShader: Shader = null
static var _dimensionPlaneShader: Shader = null
static var _protectionGuardRailShader: Shader = null
static var _dropChuteFlowShader: Shader = null

static func getSharedLitVColShader() -> Shader:
	if _sharedLitVColShader != null:
		return _sharedLitVColShader
	var sh: Shader = Shader.new()
	sh.code = """shader_type spatial;
render_mode cull_disabled;
uniform int uMode=0;
uniform highp float uSongTime=0.0;
uniform float uBeat=0.0;
uniform float uPower=1.0;
varying vec4 vC;
varying vec4 vX;
varying vec4 vU;
varying vec3 vP;
vec3 srgbToLin(vec3 c){return mix(pow((c+vec3(0.055))*(1.0/1.055),vec3(2.4)),c*(1.0/12.92),lessThan(c,vec3(0.04045)));}
float hash21(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
float gridLine(vec2 p,float pt,float th,float aa){vec2 d=abs(fract(p/pt+0.5)-0.5)*pt;return (1.0-smoothstep(th,th+aa,min(d.x,d.y)))*(1.0-smoothstep(0.14,0.45,aa/pt));}
void vertex(){
vX=INSTANCE_CUSTOM;
vU=vec4(UV.x,UV.y,UV2.y,NORMAL.y);
if(uMode==12){
vC=vec4(srgbToLin(clamp(COLOR.rgb,vec3(0.0),vec3(1.0))),COLOR.a);
vP=vec3(UV2.x,UV2.y,0.0);
}else{
vC=COLOR;
if(uMode==9){
float tw=max(COLOR.r*2.0,0.05),tl=max(COLOR.g*2.0,0.05);
vP=vec3(INSTANCE_CUSTOM.x+VERTEX.x*tw,INSTANCE_CUSTOM.y-VERTEX.z*tl,119.0+COLOR.b*8.0);
}else{vP=VERTEX;}
}
}
void fragment(){
float topL=smoothstep(0.45,0.95,NORMAL.y);
if(uMode==0){
float crest=smoothstep(0.74,0.80,vP.y),innerW=(1.0-smoothstep(0.04,0.14,vP.x))*0.58;
vec3 bC=vC.rgb*0.14+vec3(0.015,0.025,0.042);
ALBEDO=mix(bC,vC.rgb,max(crest,innerW));
EMISSION=bC*0.08+vC.rgb*(crest*0.85+innerW*0.28);
METALLIC=0.22;ROUGHNESS=mix(0.45,0.20,crest);
}else if(uMode==1){
float tip=1.0-smoothstep(0.145,0.175,vP.x);
ALBEDO=vC.rgb*(0.92+0.14*topL);ROUGHNESS=mix(0.32,0.14,tip);METALLIC=mix(0.16,0.05,tip);
EMISSION=vC.rgb*(0.24+tip*0.52+topL*0.08);
}else if(uMode==2){
float r=step(0.75,vU.w);vec3 obs=vC.rgb*mix(0.18,0.55,uPower),rc=vec3(0.16,0.80,0.92);
ALBEDO=mix(obs,rc*(0.55*uPower),r);ROUGHNESS=mix(0.68,0.28,r);METALLIC=mix(0.20,0.45,r);
EMISSION=rc*(r*0.46*uPower);
}else if(uMode==3){
float g=smoothstep(0.42,0.58,vU.y)*(1.0-smoothstep(0.70,0.80,vU.y)),gl=smoothstep(0.82,0.92,vU.y);
ALBEDO=vC.rgb*(0.90+0.16*topL);METALLIC=mix(0.28,0.72,g);ROUGHNESS=mix(0.40,0.22,max(g,gl));
EMISSION=vC.rgb*(0.06+g*0.14+gl*1.15);
}else if(uMode==4){
float g=smoothstep(0.44,0.58,vU.y)*(1.0-smoothstep(0.72,0.82,vU.y)),b=smoothstep(0.84,0.92,vU.y);
float sl=smoothstep(0.82,0.96,abs(sin(vU.x*3.14159265*24.0)));
vec3 bc=mix(mix(vec3(0.21,0.78,0.95),vec3(0.95,0.42,0.34),fract(vX.x*2.0)),vec3(0.96,0.84,0.52),vX.y*0.65);
vec3 c=mix(vC.rgb*(0.92+0.12*sl),bc,b);
ALBEDO=c*(0.90+0.16*topL);METALLIC=mix(0.32,0.74,g)*(1.0-b);ROUGHNESS=mix(0.38,0.18,max(g,b));
EMISSION=c*(0.05+g*0.14+b*(0.85+vX.y*1.15+vX.w*0.25));
}else if(uMode==5){
float g=smoothstep(0.44,0.58,vU.y)*(1.0-smoothstep(0.72,0.82,vU.y)),a=smoothstep(0.84,0.92,vU.y);
vec3 sc=mix(vec3(0.95,0.41,0.34),vec3(0.21,0.78,0.95),vX.x);
vec3 c=mix(vC.rgb,mix(sc,vec3(0.98,0.94,0.78),vX.y*0.72),a);
ALBEDO=c*(0.90+0.16*topL);METALLIC=mix(0.28,0.74,g)*(1.0-a);ROUGHNESS=mix(0.38,0.18,max(g,a));
EMISSION=c*(0.06+g*0.12+a*(0.78+vX.y*1.10+vX.z*0.55));
}else if(uMode==6){
float b=smoothstep(0.45,0.62,vU.y)*(1.0-smoothstep(0.75,0.85,vU.y));
vec3 dS=mix(vec3(0.68,0.14,0.14),vec3(0.03,0.34,0.58),vX.x),bS=mix(vec3(0.92,0.27,0.23),vec3(0.06,0.60,0.86),vX.x);
float fL=clamp(dot(normalize(NORMAL),normalize(vec3(0.35,0.85,0.40)))*0.5+0.5,0.0,1.0);
float fr=pow(1.0-abs(dot(normalize(NORMAL),normalize(VIEW))),2.4);
vec3 cc=mix(mix(dS,bS,fL),vec3(0.98,0.88,0.64),clamp(fr*0.28+vX.z*0.45+vX.y*0.18,0.0,0.65));
vec3 fc=mix(cc,vec3(0.80,0.58,0.20),b);
ALBEDO=fc;METALLIC=mix(0.24,0.78,b);ROUGHNESS=mix(0.20,0.26,b);
EMISSION=fc*mix(0.22+fr*0.24+vX.y*0.28+vX.z*0.55+vX.w*0.30,0.10,b);
}else if(uMode==7){
float g=smoothstep(0.44,0.58,vU.y)*(1.0-smoothstep(0.72,0.82,vU.y)),gm=smoothstep(0.84,0.92,vU.y);
vec3 dS=mix(vec3(0.68,0.15,0.15),vec3(0.03,0.35,0.58),vX.x),bS=mix(vec3(0.90,0.27,0.23),vec3(0.06,0.58,0.85),vX.x);
float fL=clamp(dot(normalize(NORMAL),normalize(vec3(0.35,0.85,0.40)))*0.5+0.5,0.0,1.0);
vec3 gc=mix(mix(dS,bS,fL),vec3(0.98,0.90,0.66),clamp(vX.y*0.45,0.0,0.55));
vec3 fc=mix(vC.rgb,gc,gm);
ALBEDO=fc*(0.90+0.14*topL);METALLIC=mix(0.28,0.74,g)*(1.0-gm);ROUGHNESS=mix(0.40,0.22,max(g,gm));
EMISSION=fc*(0.05+g*0.10+gm*(0.20+vX.y*0.45+vX.z*0.24));
}else if(uMode==8){
vec3 c=mix(vC.rgb,vec3(0.95,0.82,0.52),clamp(vX.z*0.22,0.0,0.30));
ALBEDO=c*(0.86+0.16*topL);METALLIC=mix(0.28,0.68,smoothstep(0.35,0.65,vX.y)*(1.0-smoothstep(0.75,0.95,vX.y)));
ROUGHNESS=mix(0.42,0.24,clamp(vX.y,0.0,1.0));EMISSION=c*(vX.x+vX.z*0.26);
}else if(uMode==9){
vec2 cp=vP.xy;float aa=clamp(length(fwidth(cp))*0.55,0.008,0.35),dm=smoothstep(122.05,122.65,vP.z);
vec3 bs=mix(vec3(0.052,0.115,0.147),vec3(0.088,0.068,0.112),dm),pn=mix(vec3(0.38,0.82,0.88),vec3(0.76,0.42,0.54),dm),lc=mix(vec3(0.31,0.68,0.74),vec3(0.86,0.34,0.48),dm);
float arr=smoothstep(117.61,118.32,uSongTime);
float aS=smoothstep(111.88,112.00,uSongTime)+smoothstep(112.83,112.95,uSongTime)+smoothstep(113.78,113.90,uSongTime)+smoothstep(114.69,114.81,uSongTime)+smoothstep(115.64,115.76,uSongTime)+smoothstep(116.62,116.74,uSongTime);
float aD=clamp(aS/6.0,0.0,1.0);
vec3 aT=aD<0.5?mix(vec3(0.71,0.75,0.80),vec3(0.41,0.46,0.54),aD*2.0):mix(vec3(0.41,0.46,0.54),vec3(0.17,0.22,0.31),(aD-0.5)*2.0);
bs*=mix(1.0,0.85+0.30*hash21(floor(cp/1.35)),0.48);
float mG=gridLine(cp,1.35,0.024,aa),sG=gridLine(cp,0.675,0.011,aa)*0.22;
vec2 sO=fract(cp/0.675)-0.5;
float cB=step(0.64,hash21(floor(cp/0.675)+vec2(3.7,9.1)))*(1.0-smoothstep(0.09,0.15,max(abs(sO.x),abs(sO.y))));
float ink=clamp(mG*0.34+sG+cB*0.14,0.0,1.0)*arr;bs=mix(aT*aT,bs,arr);lc*=arr;
vec3 c=mix(bs,pn,ink),em=c*0.055;
if(vU.z<0.5&&vC.a>0.5){float oR=1.0-smoothstep(0.05,0.17,vC.a>0.75?(1.0-vU.x):vU.x);c=mix(c,lc,oR*0.55);em+=lc*oR*0.20;}
if(vU.z>0.5){c=bs*0.34;em=bs*0.04;}
float sB=smoothstep(0.36,0.46,max(abs(vU.x-0.5),abs(vU.y-0.5))),sA=clamp(vX.z,0.0,1.0),fA=clamp(vX.w,0.0,1.0);
vec3 dT=mix(vec3(1.00,0.22,0.40),vec3(1.00,0.52,0.42),fA*0.65);
ALBEDO=mix(c,dT,clamp(sA*(0.28+0.68*sB)+fA*0.58,0.0,1.0));
EMISSION=em+dT*(sA*(0.35+1.15*sB)+fA*(0.65+0.45*sB))+lc*(0.04*uBeat*arr);
METALLIC=0.025;ROUGHNESS=mix(0.765,0.30,max(sA,fA));
}else if(uMode==10){
float arr=smoothstep(117.61,118.32,uSongTime);vec3 bC=mix(vC.rgb*0.45,vC.rgb,arr),c=bC*(vU.z<0.5?1.14:0.74);
float bB=smoothstep(0.34,0.46,max(abs(vU.x-0.5),abs(vU.y-0.5))),hi=clamp(vX.z*0.85+vX.w*0.65,0.0,1.0);
vec3 dG=mix(vec3(1.00,0.24,0.44),vec3(1.00,0.72,0.44),vX.w*0.6);
ALBEDO=mix(c,dG,hi*(0.38+0.52*bB));EMISSION=bC*(0.14*arr)+dG*(vX.z*(0.55+0.95*bB)+vX.w*0.78);
METALLIC=0.14;ROUGHNESS=mix(0.46,0.20,hi);
}else if(uMode==11){
vec3 lB=pow(max(vC.rgb,vec3(0.0)),vec3(2.2)),c=lB*(vU.z<0.5?1.02:0.60);
float bB=smoothstep(0.39,0.47,max(abs(vU.x-0.5),abs(vU.y-0.5)));
vec3 rC=mix(mix(vec3(0.95,0.26,0.48),vec3(1.00,0.62,0.74),clamp(vX.x*0.65,0.0,1.0)),mix(vec3(1.00,0.24,0.36),vec3(1.00,0.54,0.60),clamp(vX.x*0.55,0.0,1.0)),vC.a);
float rB=clamp(bB*(0.64+0.22*vX.x)+vX.x*0.16,0.0,1.0);
ALBEDO=mix(c,rC,rB);EMISSION=mix(lB*0.04,vec3(0.82,0.05,0.13)*0.36,vC.a)+rC*(bB*(0.28+0.24*(1.0-vX.y*0.45))+vX.x*(0.24+0.34*bB));
METALLIC=mix(vX.z,0.10,rB);ROUGHNESS=mix(vX.w,0.30,clamp(vX.x*0.6+bB*0.4,0.0,1.0));
}else{
if(vP.y<0.0){ALBEDO=vec3(0.0);SPECULAR=0.0;METALLIC=0.0;ROUGHNESS=1.0;EMISSION=vC.rgb;}
else{ALBEDO=vC.rgb;EMISSION=vec3(vU.x,vU.y,vP.x);ROUGHNESS=vP.y;METALLIC=vC.a;}
}
}
"""
	_sharedLitVColShader = sh
	return _sharedLitVColShader

static func getSharedUnshadedMixShader() -> Shader:
	if _sharedUnshadedMixShader != null:
		return _sharedUnshadedMixShader
	var sh: Shader = Shader.new()
	sh.code = """shader_type spatial;
render_mode cull_disabled, unshaded, blend_mix, depth_draw_never;
uniform int uMode=0;
uniform highp float uSongTime=0.0;
uniform float uBeatPulse=0.0;
uniform float uDropOffset=0.0;
varying vec4 vCol;
varying vec4 vCustom;
varying vec4 vUvPack;
float sdRoundedSquare(vec2 q,float hs,float cr){vec2 d=abs(q)-vec2(hs);return length(max(d,vec2(0.0)))+min(max(d.x,d.y),0.0)-cr;}
void vertex(){
if(uMode==0&&INSTANCE_CUSTOM.a>0.5&&abs(uDropOffset)>0.0001){vec3 wp=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;wp.y+=uDropOffset;VERTEX=(inverse(MODEL_MATRIX)*vec4(wp,1.0)).xyz;}
vCol=(uMode==5)?vec4(pow(max(COLOR.rgb,vec3(0.0)),vec3(2.2)),COLOR.a):COLOR;
vCustom=INSTANCE_CUSTOM;vUvPack=vec4(UV.x,UV.y,UV2.x,UV2.y);
}
void fragment(){
if(uMode==0){
vec2 p=vUvPack.xy*2.0-vec2(1.0);float dt=vCustom.r-uSongTime;
float visE=smoothstep(3.1,1.6,dt)*(1.0-smoothstep(0.08,0.55,-dt));if(visE<0.01){discard;}
float ax=abs(p.x);
float mB=(1.0-smoothstep(0.085,0.165,abs(p.y-(0.70-ax*1.52))))*(1.0-smoothstep(0.68,0.82,ax))*smoothstep(-0.75,-0.58,p.y);
float sB=(1.0-smoothstep(0.068,0.140,abs(p.y-(0.14-ax*1.52))))*(1.0-smoothstep(0.52,0.66,ax))*smoothstep(-0.92,-0.75,p.y)*0.68;
float st=(1.0-smoothstep(0.055,0.110,ax))*smoothstep(-0.72,-0.52,p.y)*(1.0-smoothstep(0.45,0.66,p.y))*0.45;
float shp=max(mB,max(sB,st));if(shp<0.02){discard;}
float wv=0.5+0.5*sin(vCustom.g*4.2-uSongTime*9.5),urg=smoothstep(1.35,0.10,dt);
vec3 dC=mix(vCol.rgb,vec3(0.95,0.98,1.0),wv*0.25)*(1.04+urg*0.28+uBeatPulse*0.10);
ALBEDO=mix(dC,mix(vCol.rgb*0.68,vCol.rgb*0.96,wv*0.55+urg*0.35),vCustom.b);
ALPHA=clamp(shp*mix(0.48,0.82,urg*0.65+wv*0.35)*visE,0.0,0.86);
}else if(uMode==1){
float fres=pow(1.0-abs(dot(normalize(NORMAL),normalize(VIEW))),1.5);
ALBEDO=vCol.rgb*(0.84+0.28*fres+0.12*uBeatPulse);ALPHA=vCol.a;
}else if(uMode==2){
vec2 q=vUvPack.xy*2.0-1.0;float r2=dot(q,q);
ALBEDO=vCol.rgb;ALPHA=vCol.a*exp(-r2*3.6)*smoothstep(1.0,0.20,sqrt(r2));
}else if(uMode==3){
float fU=vCustom.x,lA=vCustom.y,pG=vCustom.z;if(fU<=0.001){discard;}
vec2 p=(vUvPack.xy-0.5)*2.0;float r=length(p);
vec3 inkC=vec3(0.08,0.15,0.26),sideC=mix(vec3(0.82,0.22,0.20),vec3(0.04,0.48,0.74),vCustom.w);
float flyM=smoothstep(0.0,0.10,fU)*(1.0-smoothstep(0.97,1.0,fU));
float cR=exp(-pow((r-mix(0.92,0.44,fU))/0.058,2.0))*flyM,oG=exp(-pow((r-0.88)/0.028,2.0))*flyM*0.42;
float xA=(exp(-pow(p.x/0.032,2.0))+exp(-pow(p.y/0.032,2.0)))*smoothstep(0.16,0.28,r)*(1.0-smoothstep(0.76,0.90,r))*flyM*0.85;
float sE=smoothstep(0.0,0.02,lA)*(1.0-smoothstep(0.08,0.45,lA));
float sR=exp(-pow((r-mix(0.46,0.98,clamp(lA/0.42,0.0,1.0)))/0.062,2.0))*sE*1.15;
float lk=smoothstep(0.98,1.0,fU),pR=exp(-pow((r-0.68)/0.038,2.0))*lk*(0.58+pG*0.42);
float pT=(exp(-pow(p.x/0.028,2.0))+exp(-pow(p.y/0.028,2.0)))*smoothstep(0.62,0.70,r)*(1.0-smoothstep(0.84,0.90,r))*lk*0.62;
float mk=clamp(cR+oG+xA+sR+pR+pT,0.0,1.0);if(mk<0.02){discard;}
ALBEDO=mix(sideC,inkC,clamp(oG*0.7+pT*0.55,0.0,0.65));ALPHA=clamp(mk*0.88,0.0,0.92);
}else if(uMode==4){
float uN=(uSongTime-vUvPack.z)/max(0.01,vUvPack.w-vUvPack.z);if(uN<=0.0||uN>=1.55){discard;}
float tF=1.0-smoothstep(1.0,1.52,uN),tL=mix(0.54,0.20,smoothstep(1.0,1.52,uN)),bH=clamp(uN,0.0,1.0)-vUvPack.x;
if(bH<-0.02||bH>tL){discard;}
float aV=(1.0-smoothstep(0.0,tL,max(0.0,bH)))*smoothstep(-0.02,0.03,bH)*pow(sin(clamp(vUvPack.y,0.0,1.0)*3.14159265),0.75)*tF;
if(aV<0.02){discard;}
ALBEDO=mix(mix(vCol.rgb*0.72,vec3(0.08,0.16,0.30),0.22),vCol.rgb*1.15,(1.0-clamp(bH/max(0.06,tL),0.0,1.0))*0.85);
ALPHA=clamp(aV*0.88,0.0,0.90);
}else{
vec2 p=vUvPack.xy*2.0-vec2(1.0);if(abs(p.x)>0.99||abs(p.y)>0.99){discard;}
float dtA=vCustom.r-uSongTime;bool isP3=abs(vCustom.g-1.0)<0.25,isP5=abs(vCustom.g-3.0)<0.25,isVB=abs(vCustom.g-4.0)<0.25,isFl=isP3||isP5||abs(vCustom.g-5.0)<0.25;
float visE=(isVB?smoothstep(1.60,1.00,dtA):smoothstep(7.20,4.80,dtA))*(1.0-smoothstep(1.65,2.85,-dtA));if(visE<0.01){discard;}
float postS=mix(1.0,0.26,smoothstep(0.02,0.48,-dtA)),appU=smoothstep(0.95,0.02,dtA)*(1.0-smoothstep(-0.02,0.14,-dtA));
float hF=exp(-pow(dtA/0.12,2.0)),hA=clamp(-dtA/0.38,0.0,1.0),hE=step(0.0,-dtA)*(1.0-hA)*(1.0-hA),fA=0.0;vec3 oC=vCol.rgb;
if(isFl){
float sdT=sdRoundedSquare(vec2(p.x+p.y,p.y-p.x)*0.70710678,0.44,0.11),tF=1.0-smoothstep(-0.025,0.020,sdT);
float oF=1.0-smoothstep(0.016,0.042,abs(sdT)),iF=1.0-smoothstep(0.014,0.036,abs(sdT+0.12)),cL=1.0-smoothstep(0.075,0.125,abs(p.x)+abs(p.y));
float eR=(1.0-smoothstep(0.016,0.042,abs(sdT-mix(0.0,0.16,hA))))*hE;
if(isP5){
vec3 fC=mix(vCol.rgb,vec3(0.56,0.11,0.16),smoothstep(112.4,114.2,uSongTime)*0.72);float lM=max(oF*0.72,max(iF*0.45,cL*0.55));
fA=clamp((lM*postS+eR*0.45)*mix(0.30,0.54,appU*0.75+hF*0.55)+tF*0.05*postS,0.0,0.62)*visE;oC=mix(vec3(0.76,0.80,0.85),fC,clamp(lM+eR,0.0,1.0));
}else if(isP3){
float lM=max(oF*0.84,max(iF*0.52,cL*0.62));fA=clamp(max(tF*(0.20+0.14*appU+0.14*hF)*postS,lM*(0.50+0.24*appU+0.22*hF)*postS)+eR*0.45,0.0,0.82)*visE;
oC=mix(mix(vec3(0.92,0.88,0.80),vCol.rgb,clamp(lM*0.92+eR*0.85,0.0,1.0)),vec3(0.98,0.94,0.88),hF*0.25);
}else{
float n4=smoothstep(173.2,173.9,vCustom.r),lM=max(oF*0.86,max(iF*0.62,cL*0.64));
fA=clamp(max(tF*(0.22+0.14*appU+0.14*hF)*postS,lM*(0.52+0.24*appU+0.22*hF)*postS)+eR*0.48,0.0,0.84)*visE;
vec3 tC=mix(mix(vCol.rgb,vec3(0.68,0.10,0.16),n4*0.55),mix(vec3(0.16,0.30,0.54),vec3(0.68,0.10,0.16),n4),clamp(iF*0.85+cL*0.90,0.0,1.0));
oC=mix(vec3(0.92,0.95,0.98),tC,clamp(lM*0.94+eR*0.85,0.0,1.0));
}
}else{
vec2 lp=vec2(p.x*(-vCustom.b),p.y);float dD=abs(p.x)+abs(p.y),tD=1.0-smoothstep(0.20,0.27,dD);
float lV=(1.0-smoothstep(0.024,0.058,abs(lp.x-0.56)))*smoothstep(-0.60,-0.57,lp.y)*(1.0-smoothstep(0.20,0.28,lp.y));
float lH=(1.0-smoothstep(0.024,0.058,abs(lp.y+0.56)))*smoothstep(-0.28,-0.20,lp.x)*(1.0-smoothstep(0.57,0.60,lp.x));
float bE=(1.0-smoothstep(0.024,0.060,abs(dD-mix(0.28,0.72,hA))))*hE;
fA=clamp(max(tD,max(lV,lH)*0.86)*clamp(((vCustom.a>0.5)?0.38:0.36)+appU*0.34+hF*0.32,0.0,0.82)*postS+bE*0.42,0.0,0.82)*visE;
if(isVB){oC=mix(vCol.rgb,vec3(0.76,0.08,0.14),appU*0.55+hF*0.78);}
else if(vCustom.a>0.5){oC=mix(vCol.rgb,vec3(0.78,0.58,0.26),appU*0.28+hF*0.45);}
else{oC=mix(vCol.rgb,vec3(0.95,0.92,0.88),hF*0.28)*(0.92+appU*0.36+hF*0.52+uBeatPulse*0.10);}
}
if(fA<0.015){discard;}
ALBEDO=oC;ALPHA=fA;
}
}
"""
	_sharedUnshadedMixShader = sh
	return _sharedUnshadedMixShader

static func getSharedUnshadedAddShader() -> Shader:
	if _sharedUnshadedAddShader != null:
		return _sharedUnshadedAddShader
	var sh: Shader = Shader.new()
	sh.code = """shader_type spatial;
render_mode cull_disabled, unshaded, blend_add, depth_draw_never, fog_disabled;
uniform int uMode = 0;
uniform highp float uSongTime = 0.0;
uniform float uParamA = 0.0;
uniform float uParamB = 0.0;
varying vec4 vCol;
varying vec4 vUvPack;
varying vec2 vAux;
void vertex() {
	vUvPack = vec4(UV.x, UV.y, UV2.x, UV2.y);
	vAux = vec2(INSTANCE_CUSTOM.a, INSTANCE_CUSTOM.b);
	if (uMode == 2) {
		float dt = uSongTime - INSTANCE_CUSTOM.r;
		float age = 1.0;
		if (dt < 0.0 || dt > 1.15) {
			VERTEX = vec3(0.0);
		} else {
			age = clamp(dt / 1.15, 0.0, 1.0);
		}
		vCol = vec4(COLOR.rgb, age);
	} else {
		vCol = COLOR;
	}
}
void fragment() {
	if (uMode == 0) {
		float vSoft = sin(clamp(vUvPack.y, 0.0, 1.0) * 3.14159265);
		float tierIdx = vUvPack.z;
		float dirSign = mod(tierIdx, 2.0) < 0.5 ? 1.0 : -1.0;
		float phase = fract(vUvPack.x + dirSign * uSongTime * (0.34 + 0.05 * tierIdx) + tierIdx * 0.23);
		float head = smoothstep(0.62, 0.98, phase) * (1.0 - smoothstep(0.98, 1.0, phase));
		float ticks = 0.35 + 0.65 * smoothstep(0.75, 0.95, abs(sin(vUvPack.x * 3.14159265 * 16.0)));
		float activeEnv = smoothstep(27.5, 29.0, uSongTime) * (1.0 - smoothstep(37.5, 40.5, uSongTime));
		float fogAtten = 1.0 - smoothstep(46.0, 86.0, length(VERTEX));
		float lum = (0.28 * ticks + 0.95 * head + uParamB * 0.72 + uParamA * 0.24) * vSoft * activeEnv * fogAtten;
		ALBEDO = mix(vCol.rgb, vec3(0.98, 0.92, 0.72), head * 0.45 + uParamB * 0.35) * lum;
		ALPHA = clamp(lum * 0.85, 0.0, 0.92);
	} else if (uMode == 1) {
		float endFade = 1.0 - smoothstep(0.40, 0.50, abs(vUvPack.x - 0.5));
		float scanFlick = 0.86 + 0.14 * sin(vUvPack.x * 68.0 + uSongTime * 24.0);
		float fogAtten = 1.0 - smoothstep(46.0, 82.0, length(VERTEX));
		vec3 trailCol = mix(vec3(0.24, 0.94, 0.98), vec3(0.96, 0.36, 0.56), uParamB);
		vec3 frontCol = mix(vec3(1.00, 0.22, 0.44), vec3(1.00, 0.32, 0.34), uParamB);
		vec3 bladeTip = mix(vec3(0.45, 0.98, 1.00), vec3(1.00, 0.74, 0.52), uParamB);
		if (vUvPack.w < 0.5) {
			float frontLine = exp(-pow((vUvPack.y - 0.18) / 0.09, 2.0));
			float trail = smoothstep(0.05, 0.22, vUvPack.y) * (1.0 - smoothstep(0.22, 0.98, vUvPack.y));
			vec3 col = mix(trailCol, frontCol, smoothstep(0.48, 0.16, vUvPack.y));
			ALBEDO = col * (1.35 + frontLine * 0.85) * fogAtten;
			ALPHA = clamp((frontLine * 1.15 + trail * 0.48) * endFade * scanFlick * uParamA * fogAtten, 0.0, 0.95);
		} else {
			float hFade = pow(1.0 - clamp(vUvPack.y, 0.0, 1.0), 1.6);
			vec3 col = mix(frontCol, bladeTip, clamp(vUvPack.y * 1.15, 0.0, 1.0));
			ALBEDO = col * 1.55 * fogAtten;
			ALPHA = clamp(hFade * endFade * scanFlick * uParamA * 0.88 * fogAtten, 0.0, 0.92);
		}
	} else {
		float age = vCol.a;
		vec2 p = vUvPack.xy * 2.0 - vec2(1.0);
		float r = length(p);
		if (r > 1.0 || age >= 0.995) { discard; }
		float waveR = mix(0.14, 0.96, 1.0 - pow(1.0 - age, 3.0));
		float ringW = mix(0.11, 0.032, age);
		float mRing = smoothstep(ringW, 0.0, abs(r - waveR));
		float iRing = smoothstep(ringW * 0.7, 0.0, abs(r - waveR * 0.64)) * 0.55;
		float xTicks = (smoothstep(0.032, 0.0, abs(p.x)) + smoothstep(0.032, 0.0, abs(p.y))) * step(waveR * 0.45, r) * step(r, waveR) * 0.35;
		float iFlash = exp(-r * 4.5) * exp(-age * 7.2) * 0.95;
		float fogAtten = 1.0 - smoothstep(48.0, 86.0, length(VERTEX));
		float inten = (mRing + iRing + xTicks + iFlash) * (1.0 - age) * (1.0 - age) * fogAtten;
		if (inten < 0.015) { discard; }
		ALBEDO = mix(vec3(0.96, 0.80, 0.42), vec3(0.24, 0.90, 0.96), clamp(age * 1.45 + vAux.x * 0.35, 0.0, 1.0)) * inten * 1.35;
		ALPHA = clamp(inten, 0.0, 1.0);
	}
}
"""
	_sharedUnshadedAddShader = sh
	return _sharedUnshadedAddShader

static func getSharedLitDiscardShader() -> Shader:
	if _sharedLitDiscardShader != null:
		return _sharedLitDiscardShader
	var sh: Shader = Shader.new()
	sh.code = """shader_type spatial;
render_mode cull_disabled;
uniform int uMode = 0;
uniform highp float uSongTime = 0.0;
uniform float uBeatPulse = 0.0;
uniform float uHalfBarPulse = 0.0;
uniform vec3 uOriginRef = vec3(2.0, 0.0, 0.0);
uniform float uRoadSpeed = 9.899495;
uniform float uBaseDeckY = -0.5;
uniform float uWaveT = 118.0;
uniform float uVoxelPitch = 0.42;
uniform vec3 uBaseAlbedo : source_color = vec3(0.79, 0.83, 0.87);
uniform vec3 uBaseEmission : source_color = vec3(0.0, 0.0, 0.0);
uniform float uBaseEmissionEnergy = 0.0;
uniform float uBaseMetallic = 0.32;
uniform float uBaseRoughness = 0.36;
uniform float uIsCrimson = 0.0;
varying vec3 vData;
float hash31(vec3 p) { return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453123); }
void vertex() {
	if (uMode == 0) {
		vData = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	} else if (uMode == 1) {
		float dt = uSongTime - INSTANCE_CUSTOM.r;
		float vx = INSTANCE_CUSTOM.g;
		float vz = INSTANCE_CUSTOM.b;
		vData = vec3(dt, COLOR.a, 0.0);
		if (dt <= 0.0 || dt > 1.50) {
			VERTEX = vec3(0.0);
		} else {
			vec3 p = VERTEX * (COLOR.rgb * smoothstep(0.0, 0.05, dt) * (1.0 - smoothstep(0.92, 1.50, dt)));
			vec3 axis = normalize(vec3(vx + 0.31, 0.74, vz - 0.27));
			float ang = dt * INSTANCE_CUSTOM.a;
			float ca = cos(ang);
			float sa = sin(ang);
			vec3 rotP = p * ca + cross(axis, p) * sa + axis * dot(axis, p) * (1.0 - ca);
			vec3 rotN = NORMAL * ca + cross(axis, NORMAL) * sa + axis * dot(axis, NORMAL) * (1.0 - ca);
			VERTEX = rotP + vec3(vx * dt, 1.45 * dt - 7.2 * dt * dt, vz * dt);
			NORMAL = normalize(rotN);
		}
	} else {
		float appear = smoothstep(153.85, 155.10, uSongTime) * (1.0 - smoothstep(158.88, 159.14, uSongTime));
		vData = vec3(COLOR.a, appear, exp(-abs(INSTANCE_CUSTOM.r - uSongTime) * 0.48));
		if (appear <= 0.002) {
			VERTEX = vec3(0.0);
		} else {
			float bLift = uBeatPulse * 0.18 + uHalfBarPulse * 0.12;
			vec3 p = VERTEX * (COLOR.rgb * appear * (0.94 + uBeatPulse * 0.14));
			float ang = uSongTime * INSTANCE_CUSTOM.b + INSTANCE_CUSTOM.g;
			float ca = cos(ang);
			float sa = sin(ang);
			VERTEX = vec3(p.x * ca - p.z * sa, p.y + sin(uSongTime * 2.55 + INSTANCE_CUSTOM.g) * 0.22 + bLift, p.x * sa + p.z * ca);
			NORMAL = normalize(vec3(NORMAL.x * ca - NORMAL.z * sa, NORMAL.y, NORMAL.x * sa + NORMAL.z * ca));
		}
	}
}
void fragment() {
	if (uMode == 0) {
		vec3 rel = vData - uOriginRef;
		vec3 rCoord = vec3(dot(rel, vec3(-0.7071067812, 0.0, 0.7071067812)), vData.y - uBaseDeckY, dot(rel, vec3(0.7071067812, 0.0, 0.7071067812)));
		vec3 cellIdx = floor(rCoord / uVoxelPitch);
		float h = hash31(cellIdx);
		float cutT = (cellIdx.z + 0.5) * uVoxelPitch / uRoadSpeed + (h - 0.5) * 0.044;
		float remainT = cutT - uWaveT;
		if (remainT <= 0.0) { discard; }
		vec3 col = uBaseAlbedo;
		vec3 emit = uBaseEmission * uBaseEmissionEnergy;
		float rough = uBaseRoughness;
		float metal = uBaseMetallic;
		float pre = 1.0 - smoothstep(0.0, 0.072, remainT);
		float hotE = 1.0 - smoothstep(0.0, 0.022, remainT);
		float scanL = exp(-pow((rCoord.z / uRoadSpeed - uWaveT) / 0.0072, 2.0)) * smoothstep(122.70, 122.86, uWaveT);
		vec3 cFrac = abs(fract(rCoord / uVoxelPitch) - 0.5);
		float gEdge = smoothstep(0.35, 0.47, max(max(cFrac.x, cFrac.y), cFrac.z));
		vec3 roseE = mix(vec3(0.96, 0.22, 0.46), vec3(1.00, 0.24, 0.36), uIsCrimson);
		vec3 laserC = mix(roseE, vec3(1.00, 0.78, 0.86), clamp(hotE * 0.55 + scanL * 0.58, 0.0, 1.0));
		if (!FRONT_FACING) {
			col = mix(col * 0.30, roseE * 0.55, clamp(0.18 + pre * 0.45, 0.0, 1.0));
			emit += roseE * (0.14 + pre * 0.38);
		} else if (pre > 0.001 || scanL > 0.005) {
			col = mix(col, laserC, clamp(pre * (0.16 + 0.56 * gEdge) + hotE * 0.48 + scanL * 0.45, 0.0, 1.0));
			emit += laserC * (pre * (0.18 + 0.58 * gEdge) + hotE * 0.72 + scanL * 0.88);
			rough = mix(rough, 0.26, clamp(pre + scanL, 0.0, 1.0));
			metal = mix(metal, 0.12, clamp(pre + scanL, 0.0, 1.0));
		}
		ALBEDO = col;
		EMISSION = emit;
		METALLIC = metal;
		ROUGHNESS = rough;
	} else if (uMode == 1) {
		if (vData.x <= 0.0 || vData.x > 1.50) { discard; }
		float glow = exp(-vData.x * 2.5);
		vec3 sCol = mix(vec3(0.14, 0.18, 0.24), vec3(0.24, 0.29, 0.36), vData.y);
		vec3 crim = vec3(0.94, 0.16, 0.25);
		ALBEDO = mix(sCol, crim, glow * 0.45);
		ROUGHNESS = 0.46;
		METALLIC = 0.25;
		EMISSION = crim * (glow * 1.45 + 0.22);
	} else {
		if (vData.y <= 0.002) { discard; }
		vec3 obs = vec3(0.032, 0.036, 0.058);
		vec3 crim = vec3(0.98, 0.10, 0.24);
		vec3 eCyan = vec3(0.10, 0.90, 1.00);
		float pulse = 0.72 + 0.58 * uBeatPulse + 0.35 * uHalfBarPulse;
		float eFres = pow(1.0 - abs(dot(normalize(NORMAL), normalize(VIEW))), 2.2);
		if (vData.x < 0.46) {
			ALBEDO = obs; ROUGHNESS = 0.22; METALLIC = 0.65;
			EMISSION = mix(crim, eCyan, 0.32) * (0.14 + eFres * 1.10) * pulse * vData.y;
		} else if (vData.x < 0.84) {
			ALBEDO = mix(obs, crim, 0.72); ROUGHNESS = 0.18; METALLIC = 0.45;
			EMISSION = crim * (0.85 + eFres * 0.95 + vData.z * 0.55) * pulse * vData.y;
		} else {
			ALBEDO = mix(obs, eCyan, 0.65); ROUGHNESS = 0.16; METALLIC = 0.50;
			EMISSION = eCyan * (0.78 + eFres * 0.85 + vData.z * 0.45) * pulse * vData.y;
		}
	}
}
"""
	_sharedLitDiscardShader = sh
	return _sharedLitDiscardShader

static func getSharedLitCullBackShader() -> Shader:
	if _sharedLitCullBackShader != null:
		return _sharedLitCullBackShader
	var sh: Shader = Shader.new()
	sh.code = """shader_type spatial;
render_mode cull_back;
uniform int uMode = 0;
uniform highp float uSongTime = 0.0;
uniform float uBeatPulse = 0.0;
uniform vec2 uHalfExtents = vec2(3.0, 1.3);
uniform vec4 uDiagClip = vec4(0.0, 0.0, 0.0, 0.0);
uniform float uLockFlash = 0.0;
uniform float uPassGlow = 0.0;
uniform float uExecSurge = 0.0;
uniform float uRiseProg = 1.0;
uniform float uChasmOpen = 0.0;
uniform float uCharge = 1.0;
uniform float uIsViewerRight = 0.0;
uniform float uDropOffset = 0.0;
varying vec3 vVecA;
varying vec3 vVecB;
varying vec4 vUvPack;
varying vec4 vColPack;
float sdSegment(vec2 p, vec2 a, vec2 b) {
	vec2 pa = p - a;
	vec2 ba = b - a;
	return length(pa - ba * clamp(dot(pa, ba) / max(dot(ba, ba), 0.0001), 0.0, 1.0));
}
void vertex() {
	if (uMode == 0) {
		vUvPack = vec4(UV, UV2);
		vColPack = vec4(COLOR.rgb, 0.0);
		vVecA = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
		vVecB = vec3(0.0);
	} else if (uMode == 1) {
		vVecA = VERTEX;
		vVecB = normalize(NORMAL);
		vUvPack = vec4(0.0);
		vColPack = vec4(0.0);
	} else {
		if (INSTANCE_CUSTOM.a > 0.5 && abs(uDropOffset) > 0.0001) {
			vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
			wp.y += uDropOffset;
			VERTEX = (inverse(MODEL_MATRIX) * vec4(wp, 1.0)).xyz;
		}
		vColPack = vec4(COLOR.rgb, INSTANCE_CUSTOM.b);
		vUvPack = vec4(0.0);
		vVecA = vec3(0.0);
		vVecB = vec3(0.0);
	}
}
void fragment() {
	if (uMode == 0) {
		float kind = vUvPack.w;
		vec3 rimBase = mix(vec3(0.30, 0.90, 1.00), vec3(1.00, 0.28, 0.48), uExecSurge * 0.78);
		vec3 rimBright = mix(vec3(0.86, 0.98, 1.00), vec3(1.00, 0.86, 0.92), uExecSurge * 0.65);
		if (kind < 0.5) {
			float dRect = min(uHalfExtents.x - abs(vUvPack.x), uHalfExtents.y - abs(vUvPack.y));
			float dEdge = uDiagClip.w > 0.5 ? min(dRect, max(dot(vUvPack.xy, uDiagClip.xy) - uDiagClip.z, 0.0)) : dRect;
			float oRim = 1.0 - smoothstep(0.048, 0.088, dEdge);
			float iGlow = 1.0 - smoothstep(0.082, 0.26, dEdge);
			float gx = 1.0 - smoothstep(0.0, 0.026, abs(fract(vUvPack.x * 0.85 + 0.5) - 0.5));
			float gz = 1.0 - smoothstep(0.0, 0.026, abs(fract(vUvPack.y * 0.85 + 0.5) - 0.5));
			vec3 slate = mix(vec3(0.042, 0.062, 0.124) + vec3(0.012, 0.024, 0.042) * max(gx, gz) * (1.0 - oRim), vec3(0.095, 0.044, 0.102), uExecSurge * 0.45);
			ALBEDO = mix(mix(slate, rimBase * 0.48, iGlow * 0.42), rimBright, oRim);
			ROUGHNESS = mix(0.40, 0.14, oRim);
			METALLIC = mix(0.26, 0.06, oRim);
			EMISSION = slate * (0.10 + uPassGlow * 0.08) + rimBase * iGlow * (0.22 + uLockFlash * 0.36 + uPassGlow * 0.16) + rimBright * oRim * (0.72 + uLockFlash * 0.85 + uPassGlow * 0.36 + uBeatPulse * 0.14);
		} else if (kind < 1.5) {
			float depth = max(0.0, vUvPack.y);
			float dCorner = min(vUvPack.x, max(0.0, vUvPack.z - vUvPack.x));
			float faceLit = 0.62 + clamp(-vVecA.z, 0.0, 1.0) * 0.38 - clamp(-vVecA.x, 0.0, 1.0) * 0.34;
			float dFade = exp(-depth * 0.118);
			float flute = smoothstep(0.86, 0.97, abs(sin(depth * 1.75))) * 0.050 * dFade;
			vec3 sTop = mix(mix(vec3(0.024, 0.040, 0.092), vec3(0.092, 0.142, 0.252), clamp(faceLit, 0.0, 1.0)), vec3(0.128, 0.052, 0.118), uExecSurge * 0.38);
			vec3 wallC = mix(vec3(0.006, 0.010, 0.026), sTop, dFade) + rimBase * flute * 0.42;
			float tLip = 1.0 - smoothstep(0.042, 0.080, depth);
			float collar = (1.0 - smoothstep(0.22, 0.31, depth)) * (0.72 + 0.28 * clamp(faceLit, 0.0, 1.0));
			float cStep = exp(-pow((depth - 0.28) / 0.026, 2.0)) * 0.44;
			float cLine = (1.0 - smoothstep(0.024, 0.056, dCorner)) * (1.0 - smoothstep(1.5, 16.0, depth));
			ALBEDO = mix(mix(wallC, rimBase, max(collar, cLine * 0.85) * 0.72), rimBright, tLip);
			ROUGHNESS = mix(0.48, 0.16, max(tLip, collar * 0.7));
			METALLIC = mix(0.22, 0.06, tLip);
			float amp = (0.72 + 0.28 * uRiseProg) * (1.0 + uLockFlash * 0.82 + uPassGlow * 0.32 + uBeatPulse * 0.12);
			EMISSION = wallC * 0.08 * dFade + rimBase * (collar * 0.62 + cStep * 0.48 + cLine * 0.74) * amp + rimBright * tLip * (0.82 + uLockFlash * 0.78 + uPassGlow * 0.30);
		} else if (kind < 2.5) {
			vec3 kB = mix(vec3(0.030, 0.038, 0.066), vec3(0.056, 0.028, 0.054), uExecSurge * 0.55);
			ALBEDO = kB; ROUGHNESS = 0.34; METALLIC = 0.18; EMISSION = kB * (0.12 + uExecSurge * 0.18);
		} else if (kind < 3.5) {
			ALBEDO = vColPack.rgb; ROUGHNESS = 0.22; METALLIC = 0.12;
			EMISSION = vColPack.rgb * (0.68 + uExecSurge * 0.88 + uPassGlow * 0.35 + uBeatPulse * 0.16);
		} else {
			vec3 glyph = mix(vec3(0.95, 0.98, 1.00), vec3(1.00, 0.88, 0.91), uExecSurge * 0.22);
			ALBEDO = glyph; ROUGHNESS = 0.14; METALLIC = 0.04;
			EMISSION = glyph * (1.18 + uExecSurge * 0.55 + uPassGlow * 0.38 + uBeatPulse * 0.14);
		}
	} else if (uMode == 1) {
		vec3 lp = vVecA;
		vec3 ln = normalize(vVecB);
		float aa = max(length(fwidth(lp)), 0.015);
		vec3 obsB = vec3(0.022, 0.020, 0.044);
		vec3 cWire = vec3(0.14, 0.84, 0.94);
		float isCut = step(0.85, abs(ln.x));
		float dOut = min(abs(lp.y), min(abs(lp.x), abs(lp.z)));
		float dIn = min(abs(lp.y), abs(lp.y + abs(lp.z) - 9.6046) * 0.7071);
		float wire = 1.0 - smoothstep(0.052, 0.125 + aa, mix(dOut, dIn, isCut));
		float iRule = (1.0 - smoothstep(0.02, 0.070 + aa, abs(dOut - 0.34))) * (1.0 - isCut);
		float scan = (1.0 - smoothstep(0.015, 0.055 + aa, abs(fract(lp.y * 0.65) - 0.5))) * (1.0 - isCut * 0.75);
		vec3 col = mix(obsB, obsB * 0.62, isCut) + vec3(0.008, 0.012, 0.024) * scan;
		vec3 em = cWire * (wire * mix(1.08, 0.42, isCut) * (0.78 + 0.22 * sin(uSongTime * 3.4)) + iRule * 0.16);
		if (uIsViewerRight > 0.5 && isCut < 0.5 && ln.z < -0.45 && lp.y > 0.8 && lp.y < 6.4 && lp.x < -0.4) {
			vec2 gp = vec2((-lp.x - 2.65) / 1.38, (lp.y - 2.95) / 1.38);
			float dGt = min(sdSegment(gp, vec2(-0.82, 0.40), vec2(-0.14, 0.0)), sdSegment(gp, vec2(-0.82, -0.40), vec2(-0.14, 0.0)));
			float dUs = sdSegment(gp, vec2(0.08, -0.40), vec2(0.86, -0.40));
			float gtM = 1.0 - smoothstep(0.055, 0.115 + aa * 0.35, dGt);
			float blink = 0.35 + 0.65 * smoothstep(-0.15, 0.15, sin(uSongTime * 4.8));
			float usM = (1.0 - smoothstep(0.055, 0.115 + aa * 0.35, dUs)) * mix(blink, 1.0, smoothstep(0.15, 0.65, uChasmOpen));
			em += mix(cWire, vec3(0.78, 0.98, 1.0), 0.35) * (max(gtM, usM) * 1.40 + exp(-min(dGt, dUs) * 3.8) * 0.24) * (1.0 - uChasmOpen * 0.18);
		}
		ALBEDO = col;
		EMISSION = em * clamp(uCharge, 0.0, 1.0);
		ROUGHNESS = mix(mix(0.46, 0.66, isCut), 0.26, wire);
		METALLIC = mix(mix(0.28, 0.12, isCut), 0.46, wire);
	} else {
		float topS = smoothstep(0.45, 0.95, NORMAL.y);
		ALBEDO = vColPack.rgb * (0.94 + 0.14 * topS);
		ROUGHNESS = mix(0.42, 0.56, vColPack.a);
		METALLIC = mix(0.20, 0.06, vColPack.a);
		EMISSION = vColPack.rgb * mix(0.18, 0.04, vColPack.a);
	}
}
"""
	_sharedLitCullBackShader = sh
	return _sharedLitCullBackShader

static func getDimensionPlaneShader() -> Shader:
	if _dimensionPlaneShader != null:
		return _dimensionPlaneShader
	var sh: Shader = Shader.new()
	sh.code = """shader_type spatial;
render_mode cull_disabled, depth_draw_never;
varying vec3 vCol;
varying vec2 vUv;
varying vec4 vCustom;
float gridLine(float coord, float stepSize, float halfW) {
	float m = abs(mod(coord + stepSize * 0.5, stepSize) - stepSize * 0.5);
	return 1.0 - smoothstep(halfW, halfW * 2.2, m);
}
void vertex() {
	vCol = COLOR.rgb;
	vUv = UV;
	vCustom = INSTANCE_CUSTOM;
}
void fragment() {
	float unfoldU = vCustom.x;
	float widthM = max(0.2, vCustom.y);
	float heightM = max(0.2, vCustom.z);
	float beatVal = vCustom.w;
	if (unfoldU <= 0.01) { discard; }
	vec2 posM = vUv * vec2(widthM, heightM);
	float majorG = max(gridLine(posM.x, 1.0, 0.024), gridLine(posM.y, 1.0, 0.024));
	float minorG = max(gridLine(posM.x, 0.5, 0.011), gridLine(posM.y, 0.5, 0.011)) * 0.42;
	float edgeDist = min(min(vUv.x, 1.0 - vUv.x) * widthM, min(vUv.y, 1.0 - vUv.y) * heightM);
	float border = 1.0 - smoothstep(0.032, 0.075, edgeDist);
	float diag = 1.0 - smoothstep(0.016, 0.044, abs(vUv.x - vUv.y));
	float pattern = clamp(border * 0.98 + majorG * 0.78 + minorG + diag * 0.30, 0.0, 1.0);
	vec3 fillTint = mix(vec3(0.08, 0.20, 0.36), vCol * 0.75, 0.38);
	vec3 lineCol = mix(vCol * 0.88, vec3(0.09, 0.18, 0.32), border * 0.35);
	ALBEDO = mix(fillTint, lineCol, pattern);
	ROUGHNESS = 0.34;
	METALLIC = 0.14;
	EMISSION = lineCol * (pattern * (0.14 + beatVal * 0.08));
	ALPHA = clamp((0.18 + pattern * 0.56) * unfoldU, 0.0, 0.74);
}
"""
	_dimensionPlaneShader = sh
	return _dimensionPlaneShader

static func getProtectionGuardRailShader() -> Shader:
	if _protectionGuardRailShader != null:
		return _protectionGuardRailShader
	var sh: Shader = Shader.new()
	sh.code = """shader_type spatial;
render_mode unshaded, cull_disabled;
uniform float u_song_time = 0.0;
uniform float u_beat_pulse = 0.0;
varying float v_kind;
varying float v_lock_u;
varying float v_fade;
varying float v_surge;
void vertex() {
	float spawn_t = INSTANCE_CUSTOM.r;
	float lock_t = INSTANCE_CUSTOM.g;
	float kind = INSTANCE_CUSTOM.a;
	float fade = 1.0 - smoothstep(3.74, 3.89, u_song_time);
	float appear = 0.0;
	if (kind < 0.5) {
		appear = smoothstep(spawn_t, spawn_t + 0.34, u_song_time);
		float y01 = VERTEX.y + 0.5;
		VERTEX.y = y01 * appear;
	} else {
		appear = smoothstep(lock_t - 0.16, lock_t + 0.12, u_song_time);
		VERTEX.z *= appear;
		VERTEX.y -= (1.0 - appear) * 2.2;
	}
	if (appear <= 0.002 || fade <= 0.002) { VERTEX = vec3(0.0); }
	v_kind = kind;
	v_lock_u = smoothstep(3.15, 3.28, u_song_time);
	v_fade = fade;
	float dt_prot = u_song_time - 3.213;
	v_surge = exp(-(dt_prot * dt_prot) / 0.065);
}
void fragment() {
	vec3 base_col = mix(vec3(0.22, 0.88, 0.95), vec3(0.96, 0.82, 0.42), v_lock_u * (v_kind > 0.5 ? 0.55 : 0.25));
	ALBEDO = mix(base_col, vec3(0.92, 0.99, 1.0), v_surge * 0.55) * (1.15 + u_beat_pulse * 0.35 + v_surge * 1.10) * v_fade;
}
"""
	_protectionGuardRailShader = sh
	return _protectionGuardRailShader

static func getDropChuteFlowShader() -> Shader:
	if _dropChuteFlowShader != null:
		return _dropChuteFlowShader
	var sh: Shader = Shader.new()
	sh.code = """shader_type spatial;
render_mode unshaded, cull_back;
uniform highp float u_song_time = 0.0;
uniform float u_beat_pulse = 0.0;
uniform float u_e03_drop_offset = 0.0;
varying vec3 v_col;
varying float v_along;
varying float v_bright;
varying float v_ev_start;
void vertex() {
	v_along = (VERTEX.z + 0.5) * max(INSTANCE_CUSTOM.g, 0.5);
	if (INSTANCE_CUSTOM.a > 0.5 && abs(u_e03_drop_offset) > 0.0001) {
		vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
		wp.y += u_e03_drop_offset;
		VERTEX = (inverse(MODEL_MATRIX) * vec4(wp, 1.0)).xyz;
	}
	v_col = COLOR.rgb;
	v_ev_start = INSTANCE_CUSTOM.r;
	v_bright = INSTANCE_CUSTOM.b;
}
void fragment() {
	float dt = v_ev_start - u_song_time;
	float approach = smoothstep(2.6, 0.25, dt) * (1.0 - smoothstep(0.15, 0.95, -dt));
	float pulse_pos = fract(v_along * 0.65 - u_song_time * 2.85);
	float streak = smoothstep(0.45, 0.92, pulse_pos) * (1.0 - smoothstep(0.92, 1.0, pulse_pos));
	vec3 dark_col = mix(v_col, vec3(0.96, 0.99, 1.0), streak * 0.42) * (0.85 + 0.35 * approach + u_beat_pulse * 0.12);
	vec3 paper_col = mix(v_col * 0.82, mix(v_col, vec3(0.92, 0.98, 0.96), 0.35), streak * 0.55 + approach * 0.30);
	ALBEDO = mix(dark_col, paper_col, v_bright);
}
"""
	_dropChuteFlowShader = sh
	return _dropChuteFlowShader
