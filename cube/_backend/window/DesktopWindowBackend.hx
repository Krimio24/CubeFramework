package cube._backend.window;

#if cpp
@:include("cube_webview.h")
@:buildXml("
<files id='haxe'>
    <compilerflag value='-I${haxelib:cube}/native' />
</files>
<files id='cube-native'>
    <compilerflag value='-I${haxelib:cube}/native' if='windows' />
    <compilerflag value='-I${haxelib:cube}/deps/webview/core/include' if='windows' />
    <compilerflag value='-I${haxelib:cube}/deps/webview2/build/native/include' if='windows' />
    <compilerflag value='-std:c++17' if='windows' />
    <compilerflag value='-EHsc' if='windows' />
    <file name='${haxelib:cube}/native/cube_webview.cpp' if='windows' />

    <compilerflag value='-I${haxelib:cube}/native' if='macos' />
    <compilerflag value='-std=c++17' if='macos' />
    <compilerflag value='-fobjc-arc' if='macos' />
    <file name='${haxelib:cube}/native/cube_webview_mac.mm' if='macos' />
</files>
<target id='haxe'>
    <files id='cube-native' />

    <lib name='advapi32.lib' if='windows' />
    <lib name='ole32.lib' if='windows' />
    <lib name='shell32.lib' if='windows' />
    <lib name='shlwapi.lib' if='windows' />
    <lib name='user32.lib' if='windows' />
    <lib name='uuid.lib' if='windows' />
    <lib name='version.lib' if='windows' />

    <lib name='${CUBE_NATIVE_OBJ}' if='linux CUBE_NATIVE_OBJ' />
    <lib name='-lwebkit2gtk-4.1' if='linux' unless='CUBE_WEBKIT_40' />
    <lib name='-lwebkit2gtk-4.0' if='linux CUBE_WEBKIT_40' />
    <lib name='-lgtk-3' if='linux' />
    <lib name='-lgdk-3' if='linux' />
    <lib name='-lgio-2.0' if='linux' />
    <lib name='-lgobject-2.0' if='linux' />
    <lib name='-lglib-2.0' if='linux' />

    <vflag name='-framework' value='Cocoa' if='macos' />
    <vflag name='-framework' value='WebKit' if='macos' />
    <vflag name='-framework' value='UserNotifications' if='macos' />
</target>
")
extern class DesktopWindowBackend {
    @:native("cube_webview_open")
    static function open(title:cpp.ConstCharStar, width:Int, height:Int, baseDir:cpp.ConstCharStar, debug:Bool):Int;

    @:native("cube_show_error")
    static function showError(text:cpp.ConstCharStar):Void;
}
#end
