package cube._backend.window;

#if cpp
@:include("cube_webview.h")
@:buildXml("
<files id='haxe'>
    <compilerflag value='-I${haxelib:cube}/native' />
</files>
<files id='cube-native'>
    <compilerflag value='-I${haxelib:cube}/native' />
    <compilerflag value='-I${haxelib:cube}/deps/webview/core/include' />
    <compilerflag value='-I${haxelib:cube}/deps/webview2/build/native/include' />
    <compilerflag value='-std:c++17' />
    <compilerflag value='-EHsc' />
    <file name='${haxelib:cube}/native/cube_webview.cpp' />
</files>
<target id='haxe'>
    <files id='cube-native' />
    <lib name='advapi32.lib' />
    <lib name='ole32.lib' />
    <lib name='shell32.lib' />
    <lib name='shlwapi.lib' />
    <lib name='user32.lib' />
    <lib name='uuid.lib' />
    <lib name='version.lib' />
</target>
")
extern class WindowsWindowBackend {
    @:native("cube_webview_open")
    static function open(title:cpp.ConstCharStar, width:Int, height:Int, baseDir:cpp.ConstCharStar, debug:Bool):Int;

    @:native("cube_show_error")
    static function showError(text:cpp.ConstCharStar):Void;
}
#end
