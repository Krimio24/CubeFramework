#ifdef __APPLE__

#import <Cocoa/Cocoa.h>
#import <UserNotifications/UserNotifications.h>
#import <WebKit/WebKit.h>
#include "cube_webview.h"

#include <cctype>
#include <cstdint>
#include <cstdio>
#include <map>
#include <string>
#include <vector>

namespace {

struct Pak {
    struct Entry { uint32_t offset; uint32_t size; };
    std::string path;
    std::map<std::string, Entry> entries;
    long long dataStart = 0;

    bool load(const std::string& file) {
        path = file;
        FILE* f = fopen(file.c_str(), "rb");
        if (!f) return false;
        char magic[5];
        uint32_t count = 0;
        bool ok = fread(magic, 1, 5, f) == 5 && std::string(magic, 4) == "CPAK" && magic[4] == 1
            && fread(&count, 4, 1, f) == 1;
        for (uint32_t i = 0; ok && i < count; i++) {
            uint16_t len = 0;
            Entry e;
            ok = fread(&len, 2, 1, f) == 1;
            std::string name(len, '\0');
            ok = ok && (len == 0 || fread(&name[0], 1, len, f) == len)
                && fread(&e.offset, 4, 1, f) == 1 && fread(&e.size, 4, 1, f) == 1;
            if (ok) entries[name] = e;
        }
        dataStart = ftello(f);
        fclose(f);
        return ok;
    }

    bool read(const Entry& e, uint32_t from, uint32_t length, std::vector<uint8_t>& out) const {
        FILE* f = fopen(path.c_str(), "rb");
        if (!f) return false;
        out.resize(length);
        bool ok = fseeko(f, dataStart + e.offset + from, SEEK_SET) == 0
            && (length == 0 || fread(out.data(), 1, length, f) == length);
        fclose(f);
        return ok;
    }
};

int hexValue(char c) {
    if (c >= '0' && c <= '9') return c - '0';
    if (c >= 'a' && c <= 'f') return c - 'a' + 10;
    if (c >= 'A' && c <= 'F') return c - 'A' + 10;
    return -1;
}

std::string urlDecode(const std::string& s) {
    std::string out;
    for (size_t i = 0; i < s.size(); i++) {
        if (s[i] == '%' && i + 2 < s.size() && hexValue(s[i + 1]) >= 0 && hexValue(s[i + 2]) >= 0) {
            out += (char)(hexValue(s[i + 1]) * 16 + hexValue(s[i + 2]));
            i += 2;
        } else {
            out += s[i];
        }
    }
    return out;
}

NSString* mimeType(const std::string& name) {
    size_t dot = name.find_last_of('.');
    std::string ext = dot == std::string::npos ? "" : name.substr(dot + 1);
    for (auto& c : ext) c = (char)tolower((unsigned char)c);
    if (ext == "html") return @"text/html; charset=utf-8";
    if (ext == "js") return @"text/javascript; charset=utf-8";
    if (ext == "css") return @"text/css; charset=utf-8";
    if (ext == "json") return @"application/json; charset=utf-8";
    if (ext == "txt" || ext == "frag" || ext == "vert" || ext == "xml") return @"text/plain; charset=utf-8";
    if (ext == "png") return @"image/png";
    if (ext == "jpg" || ext == "jpeg") return @"image/jpeg";
    if (ext == "gif") return @"image/gif";
    if (ext == "webp") return @"image/webp";
    if (ext == "svg") return @"image/svg+xml";
    if (ext == "ogg") return @"audio/ogg";
    if (ext == "mp3") return @"audio/mpeg";
    if (ext == "wav") return @"audio/wav";
    if (ext == "mp4") return @"video/mp4";
    if (ext == "webm") return @"video/webm";
    if (ext == "ttf") return @"font/ttf";
    if (ext == "woff2") return @"font/woff2";
    return @"application/octet-stream";
}

Pak appPak;
Pak assetsPak;

} // namespace

@interface CubeSchemeHandler : NSObject <WKURLSchemeHandler>
@end

@implementation CubeSchemeHandler

- (void)webView:(WKWebView*)webView startURLSchemeTask:(id<WKURLSchemeTask>)task {
    NSURL* url = task.request.URL;
    if (!url) return;

    NSString* path = url.path ?: @"";
    if ([path hasPrefix:@"/"]) path = [path substringFromIndex:1];
    std::string name = urlDecode(path.UTF8String);

    if (name == "index.html") {
        appPak.entries.clear();
        assetsPak.entries.clear();
        appPak.load(std::string(appPak.path));
        assetsPak.load(std::string(assetsPak.path));
    }

    const Pak* pak = &appPak;
    if (name.compare(0, 7, "assets/") == 0) {
        pak = &assetsPak;
        name = name.substr(7);
    }

    auto it = pak->entries.find(name);
    if (it == pak->entries.end()) {
        NSHTTPURLResponse* resp = [[NSHTTPURLResponse alloc] initWithURL:url
                                                              statusCode:404
                                                             HTTPVersion:@"HTTP/1.1"
                                                            headerFields:@{@"Content-Type": @"text/plain"}];
        [task didReceiveResponse:resp];
        [task didFinish];
        return;
    }

    uint32_t size = it->second.size;
    uint32_t from = 0;
    uint32_t to = size ? size - 1 : 0;
    bool partial = false;

    NSString* rangeHeader = [task.request valueForHTTPHeaderField:@"Range"];
    if (rangeHeader && [rangeHeader hasPrefix:@"bytes="]) {
        unsigned long long a = 0, b = 0;
        int found = sscanf(rangeHeader.UTF8String, "bytes=%llu-%llu", &a, &b);
        if (found >= 1 && a < size) {
            from = (uint32_t)a;
            if (found == 2 && b >= a && b < size) to = (uint32_t)b;
            partial = true;
        }
    }

    uint32_t length = size ? (to - from + 1) : 0;
    std::vector<uint8_t> body;
    if (!pak->read(it->second, from, length, body)) {
        NSHTTPURLResponse* resp = [[NSHTTPURLResponse alloc] initWithURL:url
                                                              statusCode:500
                                                             HTTPVersion:@"HTTP/1.1"
                                                            headerFields:@{@"Content-Type": @"text/plain"}];
        [task didReceiveResponse:resp];
        [task didFinish];
        return;
    }

    NSMutableDictionary* headers = [@{
        @"Content-Type": mimeType(name),
        @"Cache-Control": @"no-store",
        @"Accept-Ranges": @"bytes",
        @"Content-Length": [NSString stringWithFormat:@"%u", length]
    } mutableCopy];
    if (partial) {
        headers[@"Content-Range"] = [NSString stringWithFormat:@"bytes %u-%u/%u", from, to, size];
    }

    NSHTTPURLResponse* resp = [[NSHTTPURLResponse alloc] initWithURL:url
                                                          statusCode:(partial ? 206 : 200)
                                                         HTTPVersion:@"HTTP/1.1"
                                                        headerFields:headers];
    [task didReceiveResponse:resp];
    if (length > 0) {
        [task didReceiveData:[NSData dataWithBytes:body.data() length:length]];
    }
    [task didFinish];
}

- (void)webView:(WKWebView*)webView stopURLSchemeTask:(id<WKURLSchemeTask>)task {}

@end

@interface CubeMacController : NSObject <NSWindowDelegate, WKScriptMessageHandlerWithReply>
@property (nonatomic, strong) NSWindow* window;
@property (nonatomic, strong) WKWebView* webView;
@end

@implementation CubeMacController

- (void)windowWillClose:(NSNotification*)notification {
    [NSApp stop:nil];
}

- (void)reloadPage:(id)sender {
    [self.webView reload];
}

- (void)userContentController:(WKUserContentController*)controller
      didReceiveScriptMessage:(WKScriptMessage*)message
                 replyHandler:(void (^)(id _Nullable, NSString* _Nullable))replyHandler {
    if (![message.body isKindOfClass:[NSString class]]) {
        replyHandler(@NO, nil);
        return;
    }

    NSString* payload = (NSString*)message.body;
    NSArray<NSString*>* rawParts = [payload componentsSeparatedByString:@"|"];
    auto arg = [&](NSUInteger idx) -> NSString* {
        if (idx >= rawParts.count) return @"";
        return [rawParts[idx] stringByRemovingPercentEncoding] ?: rawParts[idx];
    };

    NSString* cmd = arg(0);
    if ([cmd isEqualToString:@"message"]) {
        NSAlert* alert = [[NSAlert alloc] init];
        alert.messageText = arg(1);
        alert.informativeText = arg(2);
        NSString* type = arg(3);
        if ([type isEqualToString:@"warning"]) alert.alertStyle = NSAlertStyleWarning;
        else if ([type isEqualToString:@"error"]) alert.alertStyle = NSAlertStyleCritical;
        else alert.alertStyle = NSAlertStyleInformational;

        if ([type isEqualToString:@"confirm"]) {
            [alert addButtonWithTitle:@"Yes"];
            [alert addButtonWithTitle:@"No"];
            NSModalResponse res = [alert runModal];
            replyHandler(@(res == NSAlertFirstButtonReturn), nil);
        } else {
            [alert addButtonWithTitle:@"OK"];
            [alert runModal];
            replyHandler(@YES, nil);
        }
    } else if ([cmd isEqualToString:@"notify"]) {
        if ([NSBundle mainBundle].bundleIdentifier != nil) {
            UNUserNotificationCenter* center = [UNUserNotificationCenter currentNotificationCenter];
            [center requestAuthorizationWithOptions:(UNAuthorizationOptionAlert | UNAuthorizationOptionSound)
                                  completionHandler:^(BOOL granted, NSError* error) {
                if (!granted) {
                    dispatch_async(dispatch_get_main_queue(), ^{ replyHandler(@NO, nil); });
                    return;
                }
                UNMutableNotificationContent* content = [[UNMutableNotificationContent alloc] init];
                content.title = arg(1);
                content.body = arg(2);
                UNNotificationRequest* req = [UNNotificationRequest requestWithIdentifier:[NSUUID UUID].UUIDString
                                                                                  content:content
                                                                                  trigger:nil];
                [center addNotificationRequest:req withCompletionHandler:^(NSError* err) {
                    dispatch_async(dispatch_get_main_queue(), ^{ replyHandler(@(err == nil), nil); });
                }];
            }];
        } else {
            replyHandler(@NO, nil);
        }
    } else if ([cmd isEqualToString:@"progress"]) {
        replyHandler(@NO, nil);
    } else if ([cmd isEqualToString:@"flash"]) {
        [NSApp requestUserAttention:NSInformationalRequest];
        replyHandler(@YES, nil);
    } else if ([cmd isEqualToString:@"fullscreen"]) {
        BOOL wantFull = [arg(1) isEqualToString:@"1"];
        BOOL isFull = (self.window.styleMask & NSWindowStyleMaskFullScreen) != 0;
        if (wantFull != isFull) [self.window toggleFullScreen:nil];
        replyHandler(@YES, nil);
    } else if ([cmd isEqualToString:@"close"]) {
        [self.window performClose:nil];
        replyHandler(@YES, nil);
    } else {
        replyHandler(@NO, nil);
    }
}

@end

void cube_show_error(const char* text) {
    @autoreleasepool {
        [NSApplication sharedApplication];
        NSAlert* alert = [[NSAlert alloc] init];
        alert.messageText = @"Cube";
        alert.informativeText = text ? [NSString stringWithUTF8String:text] : @"Error";
        alert.alertStyle = NSAlertStyleCritical;
        [alert runModal];
    }
}

int cube_webview_open(const char* title, int width, int height, const char* baseDir, bool debug) {
    @autoreleasepool {
        std::string base = baseDir ? baseDir : ".";
        if (!appPak.load(base + "/app.pak")) return 1;
        if (!assetsPak.load(base + "/assets.pak")) return 2;

        [NSApplication sharedApplication];
        [NSApp setActivationPolicy:NSApplicationActivationPolicyRegular];

        CubeMacController* controller = [[CubeMacController alloc] init];

        NSMenu* menubar = [[NSMenu alloc] init];
        NSMenuItem* appMenuItem = [[NSMenuItem alloc] init];
        [menubar addItem:appMenuItem];
        NSMenu* appMenu = [[NSMenu alloc] init];
        [appMenu addItemWithTitle:@"Reload" action:@selector(reloadPage:) keyEquivalent:@"r"];
        [appMenu addItemWithTitle:@"Quit" action:@selector(terminate:) keyEquivalent:@"q"];
        [appMenuItem setSubmenu:appMenu];
        [NSApp setMainMenu:menubar];

        WKWebViewConfiguration* config = [[WKWebViewConfiguration alloc] init];
        [config setURLSchemeHandler:[[CubeSchemeHandler alloc] init] forURLScheme:@"cube"];

        NSString* bridgeJs = @"window.__cube = s => window.webkit.messageHandlers.cube.postMessage(s);";
        WKUserScript* script = [[WKUserScript alloc] initWithSource:bridgeJs
                                                      injectionTime:WKUserScriptInjectionTimeAtDocumentStart
                                                   forMainFrameOnly:YES];
        [config.userContentController addUserScript:script];
        [config.userContentController addScriptMessageHandlerWithReply:controller
                                                          contentWorld:WKContentWorld.pageWorld
                                                                  name:@"cube"];

        if (debug) {
            [config.preferences setValue:@YES forKey:@"developerExtrasEnabled"];
        }

        NSRect frame = NSMakeRect(0, 0, width, height);
        NSWindowStyleMask style = NSWindowStyleMaskTitled | NSWindowStyleMaskClosable
            | NSWindowStyleMaskMiniaturizable | NSWindowStyleMaskResizable;
        NSWindow* window = [[NSWindow alloc] initWithContentRect:frame
                                                       styleMask:style
                                                         backing:NSBackingStoreBuffered
                                                           defer:NO];
        window.title = title ? [NSString stringWithUTF8String:title] : @"Cube";
        window.collectionBehavior = NSWindowCollectionBehaviorFullScreenPrimary;
        window.delegate = controller;
        [window center];

        WKWebView* webView = [[WKWebView alloc] initWithFrame:frame configuration:config];
        webView.autoresizingMask = NSViewWidthSizable | NSViewHeightSizable;
        [window setContentView:webView];

        controller.window = window;
        controller.webView = webView;

        [webView loadRequest:[NSURLRequest requestWithURL:[NSURL URLWithString:@"cube://app/index.html"]]];
        [window makeKeyAndOrderFront:nil];
        [NSApp activateIgnoringOtherApps:YES];
        [NSApp run];
    }
    return 0;
}

#endif
