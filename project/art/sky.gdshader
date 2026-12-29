shader_type sky;
uniform vec3 zen:source_color=vec3(.30,.48,.68);
uniform vec3 hor:source_color=vec3(.81,.83,.77);
uniform vec3 suncol:source_color=vec3(1.,.85,.61);
uniform vec3 south=vec3(-.6,.38,-.55);
uniform float clock=0.0;
float hash(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
float nn(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);return mix(mix(hash(i),hash(i+vec2(1.,0.)),f.x),mix(hash(i+vec2(0.,1.)),hash(i+vec2(1.,1.)),f.x),f.y);}
float fb(vec2 p){float a=0.;float w=.53;for(int i=0;i<5;i++){a+=nn(p)*w;p=mat2(vec2(1.61,1.32),vec2(-1.32,1.61))*p+vec2(3.12,5.17);w*=.51;}return a;}
void sky(){
 vec3 rd=EYEDIR;float up=max(0.,rd.y);
 vec3 c=mix(hor,zen,smoothstep(0.,.78,pow(up,.54)));
 vec2 cloud=rd.xz/max(.13,up+.10)*1.75+vec2(clock*.013,clock*.004);
 float broad=fb(cloud+vec2(.36*fb(cloud*.89),.31*fb(cloud*.76)));
 float clouds=smoothstep(.50,.73,broad)*smoothstep(.017,.20,up);
 float edge=clamp(broad-fb(cloud+normalize(south.xz)*.11),-.20,.20);
 vec3 cl=mix(hor*.88,vec3(.96,.95,.89),clamp(.36+edge*2.+up*.25,0.,1.));c=mix(c,cl,clouds*.94);
 float sd=max(0.,dot(rd,normalize(south)));c+=suncol*(.14*pow(sd,7.)+.22*pow(sd,55.)+.60*pow(sd,300.)+1.85*smoothstep(.99982,.99992,sd));
 float ang=atan(rd.z,rd.x);float ridge=.020+.014*sin(ang*7.)+.008*cos(ang*18.)+.012*sin(ang*11.);float back=.046+.020*sin(ang*4.)+.009*cos(ang*17.);
 c=mix(c,mix(hor,zen,.57)*.86,1.-smoothstep(back-.002,back+.002,rd.y));
 c=mix(c,mix(hor,vec3(.18,.27,.25),.67),1.-smoothstep(ridge-.002,ridge+.002,rd.y));COLOR=c;
}

