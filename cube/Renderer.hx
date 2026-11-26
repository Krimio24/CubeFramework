package cube;

import js.html.CanvasElement;
import js.html.webgl.Program;
import js.html.webgl.RenderingContext as GL;
import js.html.webgl.Texture;
import js.lib.Float32Array;

/** Dibuja sprites como rectángulos con WebGL2. */
class Renderer {
    static inline var VERTEX = "#version 300 es
in vec2 aPos;
uniform vec2 uScreen;
uniform vec2 uCenter;
uniform vec2 uSize;
uniform float uAngle;
uniform vec4 uFrame;
out vec2 vUv;
void main() {
    vec2 p = (aPos - 0.5) * uSize;
    float c = cos(uAngle), s = sin(uAngle);
    p = vec2(p.x * c - p.y * s, p.x * s + p.y * c) + uCenter;
    vec2 clip = p / uScreen * 2.0 - 1.0;
    gl_Position = vec4(clip.x, -clip.y, 0.0, 1.0);
    vUv = uFrame.xy + aPos * uFrame.zw;
}";

    static inline var FRAGMENT = "#version 300 es
precision mediump float;
in vec2 vUv;
uniform sampler2D uTex;
uniform float uAlpha;
out vec4 color;
void main() {
    vec4 c = texture(uTex, vUv);
    color = vec4(c.rgb, c.a * uAlpha);
}";

    var gl:GL;
    var width:Int;
    var height:Int;
    var base:Program;
    var programs:Map<String, Program> = new Map();

    public function new(canvas:CanvasElement, width:Int, height:Int) {
        this.width = width;
        this.height = height;
        gl = cast canvas.getContext("webgl2");
        if (gl == null) throw "Este WebView no soporta WebGL2";

        base = compile(FRAGMENT);
        var buffer = gl.createBuffer();
        gl.bindBuffer(GL.ARRAY_BUFFER, buffer);
        var quad = new Float32Array(cast [0, 0, 1, 0, 0, 1, 0, 1, 1, 0, 1, 1]);
        gl.bufferData(GL.ARRAY_BUFFER, quad, GL.STATIC_DRAW);
        gl.enableVertexAttribArray(0);
        gl.vertexAttribPointer(0, 2, GL.FLOAT, false, 0, 0);
        gl.enable(GL.BLEND);
        gl.blendFunc(GL.SRC_ALPHA, GL.ONE_MINUS_SRC_ALPHA);
    }

    function stage(type:Int, source:String) {
        var shader = gl.createShader(type);
        gl.shaderSource(shader, source);
        gl.compileShader(shader);
        if (!gl.getShaderParameter(shader, GL.COMPILE_STATUS))
            js.Browser.console.error(gl.getShaderInfoLog(shader));
        return shader;
    }

    function compile(fragment:String):Program {
        var program = gl.createProgram();
        gl.attachShader(program, stage(GL.VERTEX_SHADER, VERTEX));
        gl.attachShader(program, stage(GL.FRAGMENT_SHADER, fragment));
        gl.bindAttribLocation(program, 0, "aPos");
        gl.linkProgram(program);
        if (!gl.getProgramParameter(program, GL.LINK_STATUS)) {
            js.Browser.console.error(gl.getProgramInfoLog(program));
            return null;
        }
        return program;
    }

    function bind(sprite:Sprite):Void {
        var source:Dynamic = sprite.source;
        var tex:Texture = source.__cubeTexture;
        var upload = tex == null || sprite.dirty && source.getContext != null;
        if (tex == null) {
            tex = gl.createTexture();
            source.__cubeTexture = tex;
        }
        gl.bindTexture(GL.TEXTURE_2D, tex);
        if (upload) {
            js.Syntax.code("{0}.texImage2D({0}.TEXTURE_2D, 0, {0}.RGBA, {0}.RGBA, {0}.UNSIGNED_BYTE, {1})", gl, source);
            gl.texParameteri(GL.TEXTURE_2D, GL.TEXTURE_MIN_FILTER, GL.LINEAR);
            gl.texParameteri(GL.TEXTURE_2D, GL.TEXTURE_WRAP_S, GL.CLAMP_TO_EDGE);
            gl.texParameteri(GL.TEXTURE_2D, GL.TEXTURE_WRAP_T, GL.CLAMP_TO_EDGE);
            sprite.dirty = false;
        }
    }

    public function draw(sprites:Array<Sprite>, camera:Camera, time:Float):Void {
        gl.viewport(0, 0, width, height);
        gl.clearColor(0.08, 0.08, 0.1, 1);
        gl.clear(GL.COLOR_BUFFER_BIT);

        for (s in sprites) {
            if (!s.visible || !s.ready()) continue;

            var program = base;
            if (s.shader != null) {
                var source = s.shader.fragment;
                if (!programs.exists(source)) programs.set(source, compile(source));
                var custom = programs.get(source);
                if (custom != null) program = custom;
            }
            gl.useProgram(program);

            var w = s.getWidth();
            var h = s.getHeight();
            var zoom = s.scrollFactor == 0 ? 1.0 : camera.zoom;
            var cx = s.x + w / 2 - (camera.x + camera.offsetX) * s.scrollFactor;
            var cy = s.y + h / 2 - (camera.y + camera.offsetY) * s.scrollFactor;
            cx = (cx - width / 2) * zoom + width / 2;
            cy = (cy - height / 2) * zoom + height / 2;
            var region = s.region();

            gl.uniform2f(gl.getUniformLocation(program, "uScreen"), width, height);
            gl.uniform2f(gl.getUniformLocation(program, "uCenter"), cx, cy);
            gl.uniform2f(gl.getUniformLocation(program, "uSize"), w * zoom, h * zoom);
            gl.uniform4f(gl.getUniformLocation(program, "uFrame"), region[0], region[1], region[2], region[3]);
            gl.uniform1f(gl.getUniformLocation(program, "uAngle"), s.angle);
            gl.uniform1f(gl.getUniformLocation(program, "uAlpha"), s.alpha);
            gl.uniform1f(gl.getUniformLocation(program, "uTime"), time);
            if (s.shader != null)
                for (name in s.shader.values.keys())
                    gl.uniform1f(gl.getUniformLocation(program, name), s.shader.values.get(name));

            bind(s);
            gl.drawArrays(GL.TRIANGLES, 0, 6);
        }
    }
}
