package cube;

/**
 * Fragment shader GLSL ES 3.00. Entradas disponibles:
 * in vec2 vUv; uniform sampler2D uTex; uniform float uAlpha; uniform float uTime;
 * Salida: out vec4 color;
 */
class Shader {
    public var fragment(default, null):String;
    /** Uniforms float extra, por nombre. */
    public var values:Map<String, Float> = new Map();

    public function new(fragment:String) {
        this.fragment = fragment;
    }
}
