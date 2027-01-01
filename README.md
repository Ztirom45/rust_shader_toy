# rust_shader_toy
a tool to execute glsl localy fragment shader like shader toy

## intention
- this tool was written to run this [raymarching shader](https://www.shadertoy.com/view/W32XRD) localy

## stack
- this tool is based on berrylium (sdl bindings for rust) and ogl33
- make sure to install sdl2 and ogl on your system
- slider gui is written using efraim

## shader inputs
```glsl.fs
in fragCoord //pixel position

uniform vec2 iResolution; // resolution of the viewport
uniform float iTime; //time since the program has started
uniform vec4 iMouse; //[0:2] mouse pixel coords, TODO: [2:4] left & right click 

out vec4 final_color; //pixel output color
```

## sliders
- Every uniform float except of the shader input uniforms specified above will added in the slider ui
- every slider can be set to a float between -1.0 and 1.0
- **make sure to not use the word uniform in your code except as the keyword uniform** 
```
uniform float slider_name;
```

## run
- `cargo run` -> runs with fragment_shader `src/shader.fs.gls`
- `cargo run <shader>` -> runs with fragment_shader `<shader>`

