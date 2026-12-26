#version 460 core
in vec4 gl_FragCoord;
out vec4 final_color;

uniform vec2 iResolution;
uniform float iTime;
uniform vec4 iMouse; // mouse pixel coords. xy: current (if MLB down), zw: click

const uint CHAR_WIDTH = 3;
const uint CHAR_HEIGHT = 5;
const uint font_len = 44;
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

void main()
{ 
    
    vec2 uv = vec2(0.);
    if(string_char_size(ZTIROM_STRING,vec2(0.1,0.3),vec2(0.03,0.05))){
        uv = (gl_FragCoord.xy)/ iResolution.y;
    }


    final_color = vec4(uv,0.0,1.0);
}
