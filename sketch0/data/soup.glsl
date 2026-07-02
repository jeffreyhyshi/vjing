#ifdef GL_ES
precision mediump float;
precision mediump int;
#endif

#define PI 3.14159265359

uniform vec2 u_resolution;
uniform vec2 u_mouse;
uniform float u_time;
uniform float u_audio;
uniform float u_audio_raw;
uniform vec2 u_dvd_box;
uniform vec2 u_dvd_pos;

uniform sampler2D texture;
uniform vec2 texOffset;

varying vec4 vertColor;
varying vec4 vertTexCoord;

float elasticstep(float edge, float x) {
    float c5 = 2. * PI / (u_audio * 20.);
    float s = u_audio * 20. + sin(u_time) * 2.;
    float inflec = edge - 0.5;
    return x == 0. ? 0. :
        x == 1. ? 1. :
        x < edge ? -s *(pow(2.,20. * (x - inflec) - 10.) * sin((20. * (x - inflec) - 11.125) * c5) / 2.) :
        s*(pow(2., -20. * (x - inflec) + 10.) * sin((20. * (x - inflec) - 11.125) * c5) / 2. + 1.);
}

vec2 elasticstep(vec2 edge, vec2 x) {
    return vec2(elasticstep(edge.x, x.x), elasticstep(edge.y, x.y));
}

vec3 wobblyrect(vec2 st, vec2 pos, vec2 dim, vec3 color) {
    vec2 bl = elasticstep(pos, st);
    vec2 tr = elasticstep(vec2(1.) - (pos + dim), 1.-st);
    
    float mask = 0.2 * bl.x * bl.y * tr.x * tr.y;
    return mask * color;
}

vec3 waveyrectoutline(vec2 st, vec2 pos, vec2 dim, float thick, vec3 color) {
    
    // mask out rect
    vec2 bl = step(pos, st);
    vec2 tr = step(vec2(1.) - (pos + dim), 1.-st);            
    float rectmask = bl.x * bl.y * tr.x * tr.y;

    
    // figure out how to make the corners circular
    float tl_circ = 1. - distance(st, vec2(pos.x, pos.y + dim.y));
    float tr_circ = 1. - distance(st, vec2(pos.x + dim.x, pos.y + dim.y));
    float bl_circ = 1. - distance(st, vec2(pos.x, pos.y));
    float br_circ = 1. - distance(st, vec2(pos.x + dim.x, pos.y));
    
    // dist from rect edges
    float lr = 1. - max(max(pos.x - st.x, 0.), max(st.x - (pos.x + dim.x), 0.));
    float tb = 1. - max(max(pos.y - st.y, 0.), max(st.y - (pos.y + dim.y), 0.));
    
    // calculate shape
    float field = mod(u_time, 10.) + 5. * pow(max(lr * tb, max(max(tl_circ, tr_circ), max(bl_circ, br_circ))), 5.);
    
    return color * fract(field) - rectmask;
}

float ring(float pct, float radius, float thick) {
    return smoothstep(radius, radius + 0.01, pct) * (1. -smoothstep(radius + thick, radius + thick + 0.01, pct));
}

float ring(vec2 center, float radius, float thick, vec2 st) {
    float pct = distance(st,center);

    return ring(pct, radius, thick);
}

float sinc( float x, float k ) {
    float a = PI*(k*x-1.0);
    return sin(a)/a;
}

float cubicPulse( float c, float w, float x ) {
    x = abs(x - c);
    if( x>w ) return 0.0;
    x /= w;
    return 1.0 - x*x*(3.0-2.0*x);
}

void main(void) {
    vec2 st = gl_FragCoord.xy / min(u_resolution.x, u_resolution.y);

 	// ** RECTANGLES **
    vec4 orig_color = texture2D(texture, vertTexCoord.st);
    vec3 comp_color = vec3(
    	0.5 * orig_color.r + 0.5 * u_audio,
    	0.9 * orig_color.g + 0.1 * ((1.0 - u_audio) + sin(u_time+1.)),
    	0.5 * orig_color.b + 0.3 * u_audio + 0.2 * (0.5 + 0.5 * sin(u_time+1.))
    );

    // Processing uses top left origin, GLSL uses bottom left origin
    vec2 scaled_dvd_box = u_dvd_box / min(u_resolution.x, u_resolution.y);

    vec2 scaled_dvd_pos = u_dvd_pos / min(u_resolution.x, u_resolution.y);
    vec2 dvd_pos = vec2(scaled_dvd_pos.x, 1. - scaled_dvd_pos.y - scaled_dvd_box.y);

    vec3 color = wobblyrect(
    	st, 
    	dvd_pos,
    	scaled_dvd_box,
    	comp_color
    ) + wobblyrect(st, vec2(0.2, 0.2), vec2(1.38, 0.6),
          vec3(0.01*sin(u_time*3.),0.01*2.*sin(u_time),0.01*sin(u_time+PI/2.)));

    vec3 color2 = color / waveyrectoutline(st, dvd_pos, scaled_dvd_box, 0.05, vec3(0.612,0.8,0.610));
    
    // ** CIRCLES ** 
    float pct = pow(
    	distance(st, vec2(0.3 * sin(u_time), 0.3 * cos(u_time))),
    	distance(st, vec2(1.5, 1.2 + 0.1 * sin(u_time)))
    );

    float time = u_time + u_audio_raw * 1.5;

    vec3 colorC = vec3( ring(pct, mod(.003 + time / 5., 1.8), 0.1),
    	ring(pct, mod(-0.002 + (u_audio - 0.1) + time / 5., 1.8), 0.1),
    	ring(pct, mod(time / 5., 1.8) - 0.02, 0.1) );
 

    gl_FragColor = vec4(colorC + color + color2 * 0.1 + orig_color.rgb, orig_color.z);
}