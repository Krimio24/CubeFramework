package cube;

/**
 * Fragment shader GLSL ES 3.00. Available inputs:
 * in vec2 vUv; uniform sampler2D uTex; uniform float uAlpha; uniform float uTime;
 * Output: out vec4 color;
 */
class Shader {
    public var fragment(default, null):String;
    /** Extra float uniforms, by name. */
    public var values:Map<String, Float> = new Map();

    public function new(fragment:String) {
        this.fragment = fragment;
    }
}
