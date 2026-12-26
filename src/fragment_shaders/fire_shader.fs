#version 460 core
in vec4 gl_FragCoord;
out vec4 final_color;

uniform vec2 iResolution;
uniform float iTime;
uniform vec4 iMouse; // mouse pixel coords. xy: current (if MLB down), zw: click




int hashlist[256] = {
     208,34,231,213,32,248,233,56,161,78,24,140,71,48,140,254,245,255,247,247,40,
     185,248,251,245,28,124,204,204,76,36,1,107,28,234,163,202,224,245,128,167,204,
     9,92,217,54,239,174,173,102,193,189,190,121,100,108,167,44,43,77,180,204,8,81,
     70,223,11,38,24,254,210,210,177,32,81,195,243,125,8,169,112,32,97,53,195,13,
     203,9,47,104,125,117,114,124,165,203,181,235,193,206,70,180,174,0,167,181,41,
     164,30,116,127,198,245,146,87,224,149,206,57,4,192,210,65,210,129,240,178,105,
     228,108,245,148,140,40,35,195,38,58,65,207,215,253,65,85,208,76,62,3,237,55,89,
     232,50,217,64,244,157,199,121,252,90,17,212,203,149,152,140,187,234,177,73,174,
     193,100,192,143,97,53,145,135,19,103,13,90,135,151,199,91,239,247,33,39,145,
     101,120,99,3,186,86,99,41,237,203,111,79,220,135,158,42,30,154,120,67,87,167,
     135,176,183,191,253,115,184,21,233,58,129,233,142,39,128,211,118,137,139,255,
     114,20,218,113,154,27,127,246,250,1,8,198,250,209,92,222,173,21,88,102,219
};

const int SEED = 0;

int noise2(vec2 p){
    int tmp = hashlist[int(p.y+SEED)%256];
    int ret = hashlist[int(tmp+p.x)%256];
    return ret;
}
float line_inter(vec2 p,float s){
    return p.x+s*(p.y-p.x);
}

float smoth_inter(vec2 p,float s){
    return line_inter(p,s*s*(3.0-2.0*s));
}


float noise2d(vec2 p){
    vec2 p_int = vec2(int(p.x),int(p.y));
    vec2 p_frac = fract(p);
    vec2 s = vec2(
            noise2(p_int),
            noise2(p_int+vec2(1,0))
    );
    vec2 t = vec2(
            noise2(p_int+vec2(0,1)), 
            noise2(p_int+vec2(1,1))
    );
    float low = smoth_inter(s,p_frac.x);
    float high = smoth_inter(t,p_frac.x);   	
    return smoth_inter(vec2(low,high),p_frac.y);
}


float octaves2d(vec2 p,int times){
    float ret = 0.0;
    float brightness_value = 0;
    float div = 0;
    for(int i=0;i<times;i++){
        ret += noise2d(p/i);
        div += 256;
    }
    return ret/div;
}


void main(){
    vec3 yellow = vec3(1,1,0);
    vec3 orange = vec3(1,0.5,0);
    vec3 red = vec3(1,0,0);

    vec2 uv = (gl_FragCoord.xy * 2. - iResolution.xy)/ iResolution.y;
    float gradiant = 1.-(gl_FragCoord.y/iResolution.y);
    float noise_var = octaves2d(-gl_FragCoord.xy/30+vec2(0.0,iTime*10.),4); 

    float f1 = int(noise_var*gradiant > 0.2);

    float f2 = int(noise_var*gradiant > 0.3);
    float f3 = int(noise_var*gradiant > 0.45);
    
    float f12 = f1-f2;
    float f23 = f2-f3;

    vec3 f_c = yellow*(1-f12) +red*(f12);//lerp between orange and yellow
    f_c = f_c*(1-f23)+orange*f23;//add orange
    f_c *= f1;
  
    final_color = vec4(f_c,1.0);
}


/*
vec4 union_objects(vec4 o1, vec4 o2){
       if(o1.w > o2.w){
           return o2;
       }
       return o1;
}

//smouth, but hard colors
vec4 s_union_objects(vec4 o1, vec4 o2,float k){
       float h = max(k-abs(o1.w-o2.w), 0.0)/k;
       if(o1.w > o2.w){
           return vec4(o2.xyz,o2.w-h*h*h*k*(1.0/6.0));
       }
       return vec4(o1.xyz,o1.w-h*h*h*k*(1.0/6.0));
}

//smouth with soft colors
vec4 sc_union_objects(vec4 o1, vec4 o2,float k){
   float h = max(k-abs(o1.w-o2.w), 0.0)/k;
   //float h1 = clamp(h, 0., 1.);
   float h1 = clamp(0.5 - 0.5*(o1.w-o2.w)/k, 0., 1.);
   vec3 c = mix(o2.xyz,o1.xyz,h1);
   if(o1.w > o2.w){
       return vec4(c,o2.w-h*h*h*k*(1.0/6.0));
   }
   return vec4(c,o1.w-h*h*h*k*(1.0/6.0));

}

float smin(float a, float b, float k){
    float h = max(k-abs(a-b), 0.0)/k;
    return min(a,b)-h*h*h*k*(1.0/6.0);
}

vec3 rot3D(vec3 p, vec3 axis, float angle){
    return mix(dot(axis, p)* axis, p, cos(angle))
        + cross(axis, p) * sin(angle);
}

mat2 rot2d(float angle){
    float s = sin(angle);
    float c = cos(angle);
    return mat2(c, -s, s, c);
}

float sdSphere(vec3 p, float s){
    return length(p) - s;
}

float sdBox(vec3 p, vec3 b){
    vec3 q = abs(p) - b;
    return length(
        max(q,0.0)) + 
        min(
            max(
                q.x,
                max(q.y,q.z)
            )
            ,0.0
        );
}

vec4 map(vec3 p){
    vec3 spherePos = vec3(sin(iTime)*3.,0,0);
    float sphere = sdSphere(p-spherePos, 1.);
    float obj = max(sphere,sdBox(p-spherePos,vec3(0.7)));
    
    float boxScale = 0.2;
   
    vec3 q = p;
    q.y -= iTime;
    q = fract(q) - .5;
    q.xy*=rot2d(iTime);
    q.yz*=rot2d(iTime);
    
    
    float box = sdBox(q/boxScale, vec3(.75))*boxScale;
    box = max(-sdBox(p, vec3(3)),box);
    
    float ground = p.y + .75;
    
    float box2 = sdBox(p-vec3(0.,-0.5,-1.), vec3(.5))*boxScale;
    
    
    return union_objects(
        sc_union_objects(
            vec4(1.0,0.0,0.0,box),
            vec4(0.1,0.1,0.9,obj),
            1.
        ),
        union_objects(
            sc_union_objects(
                vec4(0.,1.,0.,ground),
                vec4(1.,1.,1.,box2),
                0.2
            ),
            vec4(0.,0.,0.,1000.) //vec4(0.1,1.,1.,box2)
     ));
        
    //return min(ground , smin(box,obj,1.)); //distance to sphere
}

void main()
{
    vec2 uv = (gl_FragCoord.xy * 2. - iResolution.xy)/ iResolution.y;
    vec2 m = (iMouse.xy * 2. - iResolution.xy)/ iResolution.y;
    //init
    vec3 ro = vec3(0,0,-3);//ray origin point distance from screen
    vec3 rd = normalize(vec3(uv,1)); //pixel ray
    vec3 col = vec3(0);
    
    float t = 0.; // total distance travled
    
    
    //Horizontal vamera rotation
    ro.xz *= rot2d(-m.x);//comment for rotation from the camera
    rd.xz *= rot2d(-m.x);
    
    //Vertical vamera rotation
    //ro.yz *= rot2d(-m.y);//comment for rotation from the camera
    //rd.yz *= rot2d(-m.y);
    
    //Raymarching
    for(int i=0;i<80;i++){
         vec3 p = ro + rd * t; //position onlong the ray
         
         vec4 d = map(p);//current distance to sceene
         col = d.xyz;
         t+=d.w; //march the ray
         if(d.w < .001 || d.w > 100.) break;
         
    }
    // Output to screen
    col = col/t*5.;
    final_color = vec4(col,1.0);
}*/
