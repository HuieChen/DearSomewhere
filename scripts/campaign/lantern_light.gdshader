shader_type canvas_item;
render_mode unshaded;
#include "res://scripts/rebuild/character_palette.gdshaderinc"

// Anne, the dog and the packet use one point in the moving street.
// Canvas position follows the camera, flip, paper swing and animation.
uniform vec2 wick;
uniform float strength : hint_range(0.0,1.0) = 1.0;
uniform bool features = false;
uniform bool cotton = false;
uniform vec4 night = vec4(1.0);
varying vec4 street;
varying vec2 world_at;
void vertex() {
    street = COLOR;
    world_at = (MODEL_MATRIX * vec4(VERTEX,0.0,1.0)).xy;
}
void fragment() {
    vec4 paint = texture(TEXTURE,UV);
    // The real ears, eye patches and muzzle show through the cotton hood.
    if (features) paint.a *= 1.-smoothstep(.43,.52,paint.g);
    vec3 rgb = cotton ? street.rgb : paint.rgb;
    vec3 pigment = character_pigment(rgb,cotton ? night.rgb : street.rgb);
    vec2 ray = world_at - wick;
    float reach = 1.0 - smoothstep(12.0, 297.0, length(ray*vec2(1.0,1.4)));
    float spill = strength * reach * reach * (1.0-smoothstep(52.0,162.0,-ray.y)*.80);
    vec3 ambient = pigment*(cotton ? night.rgb : street.rgb);
    vec3 bounce = (vec3(.103,.064,.181) + pigment*vec3(.25,.139,.301)) * spill;
    COLOR = vec4(ambient + bounce,paint.a*street.a);
}
