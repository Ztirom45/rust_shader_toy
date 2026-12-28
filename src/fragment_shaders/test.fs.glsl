#version 460 core

out vec4 final_color;

uniform vec2 iResolution;
uniform float iTime;
uniform vec4 iMouse; // mouse pixel coords. xy: current (if MLB down), zw: click

const uint MARCH_STEPS = 80;

const float sea_level = 0.48;
const vec3 sun = vec3(0.6,0.3,0.55);
const float MAX_RAY_DIST = 10.;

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

//& only use the last 7 bits for a number between 0 and 255 and not the sign
int noise3(vec3 p){
    int tmp = hashlist[int(p.z+SEED)&255];
    tmp = hashlist[int(tmp+p.y)&255];
    tmp = hashlist[int(tmp+p.x)&255];
    return tmp;
}
float line_inter(vec2 p,float s){
    return p.x+s*(p.y-p.x);
}

float smooth_inter(vec2 p,float s){
    return line_inter(p,s*s*(3.0-2.0*s));
}


float noise3d(vec3 p){
    vec3 p_int = floor(p);
    vec3 p_frac = fract(p);

    //x Axis lerp y+0 z+0
    float x_y0_z0 = smooth_inter(
            vec2(noise3(p_int),noise3(p_int+vec3(1,0,0))),
            p_frac.x
    );

    //x Axis y+1 z +0
    float x_y1_z0 = smooth_inter(
            vec2(noise3(p_int+vec3(0,1,0)),noise3(p_int+vec3(1,1,0))),
            p_frac.x
    );

    //x Axis y+0 z +1
    float x_y0_z1 = smooth_inter(
            vec2(noise3(p_int+vec3(0,0,1)),noise3(p_int+vec3(1,0,1))),
            p_frac.x
    );
    //x Axis y+1 z +1
    float x_y1_z1 = smooth_inter(
            vec2(noise3(p_int+vec3(0,1,1)),noise3(p_int+vec3(1,1,1))),
            p_frac.x
    );
    // y Axis z = 0
    float y_z0 = smooth_inter(
            vec2(x_y0_z0,x_y1_z0),
            p_frac.y
    );
    // y Axis z = 1
    float y_z1 = smooth_inter(
            vec2(x_y0_z1,x_y1_z1),
            p_frac.y
    );
    // z Axis
    float z = smooth_inter(
            vec2(y_z0,y_z1),
            p_frac.z
    );
    return z/255.; //float between 0 and 1

}

float octaves3d(vec3 p, int octaves){
    float ret = 0.0;
    float a = 0.5;
    for(int i=0;i<octaves;i++){
        ret += a*noise3d(p);
        p = p * 2.03 + vec3(11.3,6.5,2.3);
        a *= 0.5;
    }
    return ret/(1.-a);
}


mat2 rot2d(float angle){
    float s = sin(angle);
    float c = cos(angle);
    return mat2(c, -s, s, c);
}

float sdSphere(vec3 p, float s){
    return length(p) - s;
}


float sdBumpySphere(vec3 p,float s,float noise_amp){//sphere with octave noise applied
    float distance = sdSphere(p,s);

    // LOD guard (same trick the planet already used): if we are farther from
    // the sphere than the noise can ever move the surface, the octaves cannot
    // change the result, so skip them entirely. Before, this noise ran on
    // EVERY step of EVERY ray, even far out in empty space.
    if(distance > noise_amp/1.8){
        return distance;
    }

    //add terrain
    float terrain_height = octaves3d(normalize(p)*2,5);
    distance -= (terrain_height-0.5)*noise_amp;
    return distance;
}

vec3 planet_terrain_color(float h){
    vec3 col = vec3(0);
    if(h > sea_level){
        float sea_level_height = (h-sea_level)/(1.0 - sea_level)*1.2;

        vec3 sand  = vec3(0.76, 0.70, 0.50);
        vec3 grass = vec3(0.16, 0.42, 0.17);
        vec3 rock  = vec3(0.42, 0.37, 0.32);
        vec3 snow  = vec3(0.93, 0.94, 0.95);

        col = mix(sand,  grass, smoothstep(0.05, 0.25, sea_level_height));
        col = mix(col,   rock,  smoothstep(0.35, 0.60, sea_level_height));
        col = mix(col,   snow,  smoothstep(0.65, 0.85, sea_level_height));
    }else{//sea
        float depth = clamp((sea_level - h) * 8.0, 0.0, 1.0);
        col = mix(vec3(0.06, 0.27, 0.44), vec3(0.01, 0.07, 0.19), depth);
    }
    return col;
}

// octaves are now passed in, so callers can trade detail for speed (LOD)
float planet_terrain(vec3 n, int cont_octaves, int det_octaves){
    float continents = octaves3d(n*1.4+11.3, cont_octaves);
    float details = octaves3d(n*0.7, det_octaves);

    return continents*0.75+details*0.25;
}

vec4 sdPlanet(vec3 p,float s,float noise_amp,float t){//sphere with octave noise applied

    float distance = sdSphere(p,s);
    //low lod version if ray is far away

    if(distance > noise_amp/1.8){
        return vec4(vec3(0.,0.,1.),distance);
    }

    // LOD: far away the small octaves are sub-pixel anyway, so drop them.
    // This is invisible on screen but cuts the noise cost roughly in half
    // for most terrain hits.
    int cont_oct = t > 1.5 ? 3 : 5;
    int det_oct  = t > 1.5 ? 2 : 4;

    //add terrain
    float terrain_height = planet_terrain(normalize(p), cont_oct, det_oct);
    distance -= (max(terrain_height,sea_level)-0.5)*noise_amp;
    return vec4(
            planet_terrain_color(terrain_height),
            distance
    );
}

vec4 union_objects(vec4 o1, vec4 o2){
       if(o1.w > o2.w){
           return o2;
       }
       return o1;
}

vec4 map(vec3 p, float t){// vec4(col.r,col.g,col.b,distance);
    //basic sphere as form
    return union_objects(
        sdPlanet(p,1.,0.2,t),
        vec4(vec3(0.5,0.5,0.5), sdBumpySphere(p-vec3(-2.0,0,0.),0.5,0.2))
    );
}

// astemate normals for lighting
vec3 calcNormal(vec3 p, float t){
    const vec3 p1 = vec3(1,-1,-1);
    const vec3 p2 = vec3(-1,-1,1);
    const vec3 p3 = vec3(-1,1,-1);
    const vec3 p4 = vec3(1,1,1);

    // Normals get max(t, 2.0): reduced octaves are enough for normals (they
    // only feed lighting, not the shape), and this cuts the 4 map() calls
    // per pixel roughly in half. It also tends to look cleaner/less noisy.
    float lod_t = max(t, 2.0);

    return normalize(
        p1 * map(p + p1*0.002, lod_t).w +
        p2 * map(p + p2*0.002, lod_t).w +
        p3 * map(p + p3*0.002, lod_t).w +
        p4 * map(p + p4*0.002, lod_t).w
    );
}

vec3 march(vec3 rd,vec3 ro,out vec3 p, out bool hit, out float t_hit){//-> color
    // out p: stores the point, where the surface was hited, so it can be used for lighting calculations
    // out hit: true if we actually hit a surface (false = sky/background)
    // out t_hit: distance to the hit point (used for the normal LOD)
    float t = 0.; // total distance travled
    vec3 col = vec3(0.);
    hit = false;
    //Raymarching
    for(int i=0;i<MARCH_STEPS;i++){
         p = ro + rd * t; //position along the ray

         vec4 d = map(p,t);//current distance to sceene
         col = d.xyz/t*3.;
         t+=d.w; //march the ray

         // hit epsilon grows with distance: far surfaces converge in fewer
         // steps and the difference is invisible
         if(d.w < 0.001*max(t,1.)){ hit = true; t_hit = t; break; }
         if(t > MAX_RAY_DIST) break;

    }
    if(hit){
        return col;
    }else{
        return vec3(0.);
    }
}

void main(){
    vec2 uv = (gl_FragCoord.xy * 2. - iResolution.xy)/ iResolution.y;
    vec2 m = (iMouse.xy * 2. - iResolution.xy)/ iResolution.y;
    //init
    vec3 ro = vec3(0,0,-3-iTime/10.);//ray origin point distance from screen
    vec3 rd = normalize(vec3(uv,1)); //pixel ray
    vec3 col = vec3(0);

    //Horizontal camera rotation
    ro.xz *= rot2d(-m.x*2.-iTime);//comment for rotation from the camera
    rd.xz *= rot2d(-m.x*2.-iTime);



    vec3 p_hit;
    bool hit;
    float t_hit;
    col = march(rd,ro,p_hit,hit,t_hit);


    if(hit){
        // basic lighting (direct lighting using dotproduct(normals,sun))
        // "how mudch points the surface that includes the current point to the sun?"
        // Only computed for pixels that actually hit something. Before, the
        // sky paid for 4 full-detail map() evaluations per pixel for nothing.
        vec3 n = calcNormal(p_hit, t_hit);

        float dif = clamp(dot(n, sun), 0.0, 1.0);
        col = col * (1.4 * dif + 0.03);
    }

    //gama correction
    col = pow(max(col, 0.0), vec3(0.4545));

    final_color = vec4(col,1.0);

}
