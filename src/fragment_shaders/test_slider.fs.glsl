#version 460 core
in vec4 gl_FragCoord;
out vec4 final_color;

uniform vec2 iResolution;
uniform float iTime;
uniform vec4 iMouse; // mouse pixel coords. xy: current (if MLB down), zw: click
uniform float test;


void main(){
    final_color = vec4(test,0.,0.,0.);
    /*
    test 123

    asd 
    {
    //
    }

    }**
    */
}

