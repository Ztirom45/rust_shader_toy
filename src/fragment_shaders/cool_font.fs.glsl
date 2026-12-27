#version 460 core
in vec4 gl_FragCoord;
out vec4 final_color;

uniform vec2 iResolution;
uniform float iTime;
uniform vec4 iMouse; // mouse pixel coords. xy: current (if MLB down), zw: click

const uint CHAR_WIDTH = 3;
const uint CHAR_HEIGHT = 5;
const uint font_len = 44;
//font letter images 3x5 binary image 16bit packet (TODO uint is 32bit => not optimal packing)
const uint font[font_len] = {
  0x5BEF, 0x3AEB, 0x724F, 0x3B6B, 0x73CF, 0x13CF, 0x7B4F, 0x5BED, // A-H
  0x7497, 0x7B24, 0x5AED, 0x7249, 0x5BFD, 0x5B6B, 0x7B6F, 0x13EF, // I-P
  0x4F6F, 0x57EF, 0x79CF, 0x2497, 0x7B6D, 0x2B6D, 0x5FED, 0x5AAD, // Q-X
  0x24AD, 0x72A7,                                                 // Y Z
  0x7B6F, 0x749A, 0x73E7, 0x79E7, 0x49ED, 0x79CF, 0x7BCF, 0x4927, // 0-7
  0x7BEF, 0x79EF,                                                 // 8 9
  0x2000, 0x1400, 0x0410, 0x2092, 0x20A7, 0x01C0, 0x05D0, 0x12A4  // . , : ! ? - + /};
};



const uint STRING_SIZE = 6;//earlier end of string = 44
const uint ZTIROM_STRING[STRING_SIZE] = {25,19,8,17,14,12};

bool parse_char(uint index,vec2 pos){
    if(uint(pos.x) >= CHAR_WIDTH || uint(pos.y) >= CHAR_HEIGHT || pos.x < 0 || pos.y < 0){
        return false;
    }
    //return true;
    //return (0x1 & uint(pos.x)+uint(pos.y)*3) != 0;
    return uint(
            font[index] &
            int(
                1<<uint(
                    uint(pos.y)*3+uint(pos.x)
                    )
                )
            ) != 0;
}


bool char_pos(uint type,vec2 pos, vec2 size){
    return parse_char(
            type,
            vec2((gl_FragCoord.x/iResolution.x -pos.x)/size.x*CHAR_WIDTH,
                (1-gl_FragCoord.y/iResolution.y-pos.y)/size.y*CHAR_HEIGHT
            )
    );
}

bool string_char_size(uint string[STRING_SIZE],vec2 pos, vec2 size){
    for(uint i=0;i<STRING_SIZE;i++){
        if(char_pos(
                string[i],
                pos+vec2(i*size.x*1.1,0),
                size
        )){
            return true;
        }
    }
    return false;
}

//fire stuff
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




void main()
{ 
    vec3 yellow = vec3(1,1,0);
    vec3 orange = vec3(1,0.5,0);
    vec3 red = vec3(1,0,0);

    vec2 uv = (gl_FragCoord.xy * 2. - iResolution.xy)/ iResolution.y;
    
    float TIME_LEFT_TO_RIGHT = 5.;
    // a gradiant that moves its peak from left to right
    float gradiant = 1.-(gl_FragCoord.y/iResolution.y);
    gradiant *= mix(1.,0., abs(gl_FragCoord.x/iResolution.x-(iTime-2.)/TIME_LEFT_TO_RIGHT));
    
    if(string_char_size(ZTIROM_STRING,vec2(0.2,0.7),vec2(0.1,0.1/3*5))){
        gradiant = max(0.,gradiant-0.4);
    }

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
