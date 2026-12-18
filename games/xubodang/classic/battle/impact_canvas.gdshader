shader_type canvas_item;
#include "impact_shape.gdshaderinc"
uniform float span=100.;
varying vec2 coords;
void vertex(){ coords=VERTEX/span+vec2(.5); }
void fragment(){ COLOR=mark(coords); }