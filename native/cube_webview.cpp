#ifdef _WIN32

#include "webview/webview.h"
#include "cube_webview.h"

#include <shlwapi.h>
#include <shellapi.h>
#include <shobjidl.h>
#include <wrl.h>
#include <cstdint>
#include <cstdio>
#include <map>
#include <string>
#include <vector>

using Microsoft::WRL::Callback;
using Microsoft::WRL::ComPtr;

namespace {

const wchar_t* ORIGIN = L"https://cube.example/";

std::wstring widen(const std::string& s) {
    if (s.empty()) return std::wstring();
    int n = MultiByteToWideChar(CP_UTF8, 0, s.data(), (int)s.size(), nullptr, 0);
    std::wstring out(n, L'\0');
    MultiByteToWideChar(CP_UTF8, 0, s.data(), (int)s.size(), &out[0], n);
    return out;
}

std::string narrow(const std::wstring& s) {
    if (s.empty()) return std::string();
    int n = WideCharToMultiByte(CP_UTF8, 0, s.data(), (int)s.size(), nullptr, 0, nullptr, nullptr);
    std::string out(n, '\0');
    WideCharToMultiByte(CP_UTF8, 0, s.data(), (int)s.size(), &out[0], n, nullptr, nullptr);
    return out;
}

struct Pak {
    struct Entry { uint32_t offset; uint32_t size; };
    std::wstring path;
    std::map<std::string, Entry> entries;
    long long dataStart = 0;

    bool load(const std::wstring& file) {
        path = file;
        FILE* f = _wfopen(file.c_str(), L"rb");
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
        dataStart = _ftelli64(f);
        fclose(f);
        return ok;
    }

    bool read(const Entry& e, uint32_t from, uint32_t length, std::vector<BYTE>& out) const {
        FILE* f = _wfopen(path.c_str(), L"rb");
        if (!f) return false;
        out.resize(length);
        bool ok = _fseeki64(f, dataStart + e.offset + from, SEEK_SET) == 0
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

const wchar_t* mimeType(const std::string& name) {
    size_t dot = name.find_last_of('.');
    std::string ext = dot == std::string::npos ? "" : name.substr(dot + 1);
    for (auto& c : ext) c = (char)tolower((unsigned char)c);
    if (ext == "html") return L"text/html; charset=utf-8";
    if (ext == "js") return L"text/javascript; charset=utf-8";
    if (ext == "css") return L"text/css; charset=utf-8";
    if (ext == "json") return L"application/json; charset=utf-8";
    if (ext == "txt" || ext == "frag" || ext == "vert" || ext == "xml") return L"text/plain; charset=utf-8";
    if (ext == "png") return L"image/png";
    if (ext == "jpg" || ext == "jpeg") return L"image/jpeg";
    if (ext == "gif") return L"image/gif";
    if (ext == "webp") return L"image/webp";
    if (ext == "svg") return L"image/svg+xml";
    if (ext == "ogg") return L"audio/ogg";
    if (ext == "mp3") return L"audio/mpeg";
    if (ext == "wav") return L"audio/wav";
    if (ext == "mp4") return L"video/mp4";
    if (ext == "webm") return L"video/webm";
    if (ext == "ttf") return L"font/ttf";
    if (ext == "woff2") return L"font/woff2";
    return L"application/octet-stream";
}

Pak appPak;
Pak assetsPak;

void respond(ICoreWebView2Environment* env, ICoreWebView2WebResourceRequestedEventArgs* args,
             int status, const wchar_t* reason, const std::wstring& headers, const std::vector<BYTE>& body) {
    ComPtr<IStream> stream;
    stream.Attach(SHCreateMemStream(body.empty() ? nullptr : body.data(), (UINT)body.size()));
    ComPtr<ICoreWebView2WebResourceResponse> response;
    if (SUCCEEDED(env->CreateWebResourceResponse(stream.Get(), status, reason, headers.c_str(), &response)))
        args->put_Response(response.Get());
}

void handleRequest(ICoreWebView2Environment* env, ICoreWebView2WebResourceRequestedEventArgs* args) {
    ComPtr<ICoreWebView2WebResourceRequest> request;
    if (FAILED(args->get_Request(&request))) return;

    LPWSTR rawUri = nullptr;
    if (FAILED(request->get_Uri(&rawUri))) return;
    std::wstring uri = rawUri;
    CoTaskMemFree(rawUri);

    std::wstring origin = ORIGIN;
    if (uri.compare(0, origin.size(), origin) != 0) return;
    std::wstring rest = uri.substr(origin.size());
    rest = rest.substr(0, rest.find_first_of(L"?#"));
    std::string name = urlDecode(narrow(rest));

    if (name == "index.html") {
        appPak.entries.clear();
        assetsPak.entries.clear();
        appPak.load(std::wstring(appPak.path));
        assetsPak.load(std::wstring(assetsPak.path));
    }

    const Pak* pak = &appPak;
    if (name.compare(0, 7, "assets/") == 0) {
        pak = &assetsPak;
        name = name.substr(7);
    }

    auto it = pak->entries.find(name);
    if (it == pak->entries.end()) {
        respond(env, args, 404, L"Not Found", L"Content-Type: text/plain", std::vector<BYTE>());
        return;
    }

    uint32_t size = it->second.size;
    uint32_t from = 0;
    uint32_t to = size ? size - 1 : 0;
    bool partial = false;

    // Range requests (needed to seek audio and video)
    ComPtr<ICoreWebView2HttpRequestHeaders> requestHeaders;
    LPWSTR range = nullptr;
    if (SUCCEEDED(request->get_Headers(&requestHeaders)) && SUCCEEDED(requestHeaders->GetHeader(L"Range", &range)) && range) {
        unsigned long long a = 0, b = 0;
        int found = swscanf(range, L"bytes=%llu-%llu", &a, &b);
        if (found >= 1 && a < size) {
            from = (uint32_t)a;
            if (found == 2 && b >= a && b < size) to = (uint32_t)b;
            partial = true;
        }
        CoTaskMemFree(range);
    }

    std::vector<BYTE> body;
    uint32_t length = size ? to - from + 1 : 0;
    if (!pak->read(it->second, from, length, body)) {
        respond(env, args, 500, L"Error", L"Content-Type: text/plain", std::vector<BYTE>());
        return;
    }

    std::wstring headers = std::wstring(L"Content-Type: ") + mimeType(name)
        + L"\r\nCache-Control: no-store\r\nAccept-Ranges: bytes\r\nContent-Length: " + std::to_wstring(length);
    if (partial)
        headers += L"\r\nContent-Range: bytes " + std::to_wstring(from) + L"-" + std::to_wstring(to)
            + L"/" + std::to_wstring(size);
    respond(env, args, partial ? 206 : 200, partial ? L"Partial Content" : L"OK", headers, body);
}

// ---------- JS -> native bridge ----------

ComPtr<ITaskbarList3> taskbar;
bool trayAdded = false;
bool fullscreen = false;
LONG_PTR savedStyle = 0;
WINDOWPLACEMENT savedPlacement = { sizeof(WINDOWPLACEMENT) };

struct Call {
    std::string id;
    std::vector<std::string> args;
};

NOTIFYICONDATAW trayData(HWND hwnd) {
    NOTIFYICONDATAW data = {};
    data.cbSize = sizeof(data);
    data.hWnd = hwnd;
    data.uID = 1;
    return data;
}

void notify(HWND hwnd, const std::wstring& title, const std::wstring& text) {
    NOTIFYICONDATAW data = trayData(hwnd);
    data.uFlags = NIF_ICON | NIF_TIP | NIF_INFO;
    data.hIcon = LoadIcon(nullptr, IDI_APPLICATION);
    data.dwInfoFlags = NIIF_INFO;
    wcsncpy_s(data.szTip, title.c_str(), _TRUNCATE);
    wcsncpy_s(data.szInfoTitle, title.c_str(), _TRUNCATE);
    wcsncpy_s(data.szInfo, text.c_str(), _TRUNCATE);
    if (!trayAdded) trayAdded = Shell_NotifyIconW(NIM_ADD, &data) == TRUE;
    else Shell_NotifyIconW(NIM_MODIFY, &data);
}

void setFullscreen(HWND hwnd, bool value) {
    if (value == fullscreen) return;
    if (value) {
        savedStyle = GetWindowLongPtrW(hwnd, GWL_STYLE);
        GetWindowPlacement(hwnd, &savedPlacement);
        MONITORINFO monitor = { sizeof(MONITORINFO) };
        GetMonitorInfoW(MonitorFromWindow(hwnd, MONITOR_DEFAULTTONEAREST), &monitor);
        RECT r = monitor.rcMonitor;
        SetWindowLongPtrW(hwnd, GWL_STYLE, savedStyle & ~WS_OVERLAPPEDWINDOW);
        SetWindowPos(hwnd, HWND_TOP, r.left, r.top, r.right - r.left, r.bottom - r.top, SWP_FRAMECHANGED);
    } else {
        SetWindowLongPtrW(hwnd, GWL_STYLE, savedStyle);
        SetWindowPlacement(hwnd, &savedPlacement);
        SetWindowPos(hwnd, nullptr, 0, 0, 0, 0, SWP_NOMOVE | SWP_NOSIZE | SWP_NOZORDER | SWP_FRAMECHANGED);
    }
    fullscreen = value;
}

// Runs outside the WebView event, so modal boxes do not block it.
void runCall(webview_t w, void* pointer) {
    Call* call = static_cast<Call*>(pointer);
    std::vector<std::string>& a = call->args;
    a.resize(4);
    HWND hwnd = static_cast<HWND>(webview_get_window(w));
    const std::string cmd = a[0];
    std::string result = "true";

    if (cmd == "message") {
        UINT flags = MB_OK | MB_ICONINFORMATION;
        if (a[3] == "warning") flags = MB_OK | MB_ICONWARNING;
        if (a[3] == "error") flags = MB_OK | MB_ICONERROR;
        if (a[3] == "confirm") flags = MB_YESNO | MB_ICONQUESTION;
        int answer = MessageBoxW(hwnd, widen(a[2]).c_str(), widen(a[1]).c_str(), flags);
        result = (answer == IDOK || answer == IDYES) ? "true" : "false";
    } else if (cmd == "notify") {
        notify(hwnd, widen(a[1]), widen(a[2]));
    } else if (cmd == "progress") {
        if (taskbar) {
            TBPFLAG state = TBPF_NORMAL;
            if (a[2] == "none") state = TBPF_NOPROGRESS;
            if (a[2] == "loading") state = TBPF_INDETERMINATE;
            if (a[2] == "paused") state = TBPF_PAUSED;
            if (a[2] == "error") state = TBPF_ERROR;
            taskbar->SetProgressState(hwnd, state);
            if (state != TBPF_NOPROGRESS && state != TBPF_INDETERMINATE)
                taskbar->SetProgressValue(hwnd, (ULONGLONG)atoi(a[1].c_str()), 1000);
        } else {
            result = "false";
        }
    } else if (cmd == "flash") {
        FLASHWINFO info = { sizeof(FLASHWINFO), hwnd, FLASHW_ALL | FLASHW_TIMERNOFG, 0, 0 };
        FlashWindowEx(&info);
    } else if (cmd == "fullscreen") {
        setFullscreen(hwnd, a[1] == "1");
    } else if (cmd == "close") {
        PostMessageW(hwnd, WM_CLOSE, 0, 0);
    } else {
        result = "false";
    }

    webview_return(w, call->id.c_str(), 0, result.c_str());
    delete call;
}

// req arrives as ["a|b|c"], each part encoded with encodeURIComponent.
void onCall(const char* id, const char* req, void* arg) {
    webview_t w = static_cast<webview_t>(arg);
    std::string text = req;
    Call* call = new Call();
    call->id = id;
    if (text.size() >= 4) {
        text = text.substr(2, text.size() - 4);
        size_t start = 0;
        while (true) {
            size_t bar = text.find('|', start);
            call->args.push_back(urlDecode(text.substr(start, bar == std::string::npos ? bar : bar - start)));
            if (bar == std::string::npos) break;
            start = bar + 1;
        }
    }
    webview_dispatch(w, runCall, call);
}

} // namespace

void cube_show_error(const char* text) {
    MessageBoxW(nullptr, widen(text).c_str(), L"Cube", MB_OK | MB_ICONERROR);
}

int cube_webview_open(const char* title, int width, int height, const char* baseDir, bool debug) {
    std::wstring base = widen(baseDir);
    if (!appPak.load(base + L"\\app.pak")) return 1;
    if (!assetsPak.load(base + L"\\assets.pak")) return 2;

    webview_t w = webview_create(debug ? 1 : 0, nullptr);
    if (w == nullptr) return 3;

    auto controller = static_cast<ICoreWebView2Controller*>(
        webview_get_native_handle(w, WEBVIEW_NATIVE_HANDLE_KIND_BROWSER_CONTROLLER));
    ComPtr<ICoreWebView2> view;
    ComPtr<ICoreWebView2_2> view2;
    ComPtr<ICoreWebView2Environment> env;
    if (!controller || FAILED(controller->get_CoreWebView2(&view)) || FAILED(view.As(&view2))
        || FAILED(view2->get_Environment(&env))) {
        webview_destroy(w);
        return 4;
    }

    std::wstring filter = std::wstring(ORIGIN) + L"*";
    view->AddWebResourceRequestedFilter(filter.c_str(), COREWEBVIEW2_WEB_RESOURCE_CONTEXT_ALL);

    EventRegistrationToken token;
    view->add_WebResourceRequested(
        Callback<ICoreWebView2WebResourceRequestedEventHandler>(
            [env](ICoreWebView2*, ICoreWebView2WebResourceRequestedEventArgs* args) -> HRESULT {
                handleRequest(env.Get(), args);
                return S_OK;
            }).Get(),
        &token);

    if (SUCCEEDED(CoCreateInstance(CLSID_TaskbarList, nullptr, CLSCTX_INPROC_SERVER, IID_PPV_ARGS(&taskbar)))
        && FAILED(taskbar->HrInit()))
        taskbar.Reset();
    webview_bind(w, "__cube", onCall, w);
    HWND hwnd = static_cast<HWND>(webview_get_window(w));

    webview_set_title(w, title);
    webview_set_size(w, width, height, WEBVIEW_HINT_NONE);
    webview_navigate(w, "https://cube.example/index.html");
    webview_run(w);
    if (trayAdded) {
        NOTIFYICONDATAW data = trayData(hwnd);
        Shell_NotifyIconW(NIM_DELETE, &data);
    }
    taskbar.Reset();
    webview_destroy(w);
    return 0;
}

#elif defined(__linux__)

#include "webview/webview.h"
#include "cube_webview.h"

#include <gtk/gtk.h>
#include <webkit2/webkit2.h>
#include <cctype>
#include <cstdint>
#include <cstdio>
#include <cstdlib>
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

const char* mimeType(const std::string& name) {
    size_t dot = name.find_last_of('.');
    std::string ext = dot == std::string::npos ? "" : name.substr(dot + 1);
    for (auto& c : ext) c = (char)tolower((unsigned char)c);
    if (ext == "html") return "text/html; charset=utf-8";
    if (ext == "js") return "text/javascript; charset=utf-8";
    if (ext == "css") return "text/css; charset=utf-8";
    if (ext == "json") return "application/json; charset=utf-8";
    if (ext == "txt" || ext == "frag" || ext == "vert" || ext == "xml") return "text/plain; charset=utf-8";
    if (ext == "png") return "image/png";
    if (ext == "jpg" || ext == "jpeg") return "image/jpeg";
    if (ext == "gif") return "image/gif";
    if (ext == "webp") return "image/webp";
    if (ext == "svg") return "image/svg+xml";
    if (ext == "ogg") return "audio/ogg";
    if (ext == "mp3") return "audio/mpeg";
    if (ext == "wav") return "audio/wav";
    if (ext == "mp4") return "video/mp4";
    if (ext == "webm") return "video/webm";
    if (ext == "ttf") return "font/ttf";
    if (ext == "woff2") return "font/woff2";
    return "application/octet-stream";
}

Pak appPak;
Pak assetsPak;

void onCubeScheme(WebKitURISchemeRequest* request, gpointer) {
    const char* rawUri = webkit_uri_scheme_request_get_uri(request);
    if (!rawUri) return;
    std::string uri = rawUri;
    const std::string prefix = "cube://app/";
    if (uri.compare(0, prefix.size(), prefix) != 0) return;

    std::string rest = uri.substr(prefix.size());
    rest = rest.substr(0, rest.find_first_of("?#"));
    std::string name = urlDecode(rest);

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
        GError* err = g_error_new_literal(g_quark_from_static_string("cube"), 404, "Not Found");
        webkit_uri_scheme_request_finish_error(request, err);
        g_error_free(err);
        return;
    }

    std::vector<uint8_t> body;
    if (!pak->read(it->second, 0, it->second.size, body)) {
        GError* err = g_error_new_literal(g_quark_from_static_string("cube"), 500, "Read Error");
        webkit_uri_scheme_request_finish_error(request, err);
        g_error_free(err);
        return;
    }

    gpointer buf = g_malloc(body.empty() ? 1 : body.size());
    if (!body.empty()) memcpy(buf, body.data(), body.size());
    GInputStream* stream = g_memory_input_stream_new_from_data(buf, (gssize)body.size(), g_free);
    webkit_uri_scheme_request_finish(request, stream, (gint64)body.size(), mimeType(name));
    g_object_unref(stream);
}

struct Call {
    std::string id;
    std::vector<std::string> args;
};

void runCall(webview_t w, void* pointer) {
    Call* call = static_cast<Call*>(pointer);
    std::vector<std::string>& a = call->args;
    a.resize(4);
    GtkWindow* win = GTK_WINDOW(webview_get_window(w));
    const std::string cmd = a[0];
    std::string result = "true";

    if (cmd == "message") {
        GtkMessageType type = GTK_MESSAGE_INFO;
        GtkButtonsType buttons = GTK_BUTTONS_OK;
        if (a[3] == "warning") type = GTK_MESSAGE_WARNING;
        if (a[3] == "error") type = GTK_MESSAGE_ERROR;
        if (a[3] == "confirm") {
            type = GTK_MESSAGE_QUESTION;
            buttons = GTK_BUTTONS_YES_NO;
        }
        GtkWidget* dialog = gtk_message_dialog_new(win, GTK_DIALOG_MODAL, type, buttons, "%s", a[2].c_str());
        gtk_window_set_title(GTK_WINDOW(dialog), a[1].c_str());
        gint answer = gtk_dialog_run(GTK_DIALOG(dialog));
        gtk_widget_destroy(dialog);
        result = (answer == GTK_RESPONSE_OK || answer == GTK_RESPONSE_YES) ? "true" : "false";
    } else if (cmd == "notify") {
        const gchar* argv[] = { "notify-send", a[1].c_str(), a[2].c_str(), nullptr };
        if (!g_spawn_async(nullptr, const_cast<gchar**>(argv), nullptr, G_SPAWN_SEARCH_PATH, nullptr, nullptr, nullptr, nullptr))
            result = "false";
    } else if (cmd == "progress") {
        result = "false";
    } else if (cmd == "flash") {
        if (win) gtk_window_set_urgency_hint(win, TRUE);
    } else if (cmd == "fullscreen") {
        if (win) {
            if (a[1] == "1") gtk_window_fullscreen(win);
            else gtk_window_unfullscreen(win);
        }
    } else if (cmd == "close") {
        webview_terminate(w);
    } else {
        result = "false";
    }

    webview_return(w, call->id.c_str(), 0, result.c_str());
    delete call;
}

void onCall(const char* id, const char* req, void* arg) {
    webview_t w = static_cast<webview_t>(arg);
    std::string text = req;
    Call* call = new Call();
    call->id = id;
    if (text.size() >= 4) {
        text = text.substr(2, text.size() - 4);
        size_t start = 0;
        while (true) {
            size_t bar = text.find('|', start);
            call->args.push_back(urlDecode(text.substr(start, bar == std::string::npos ? bar : bar - start)));
            if (bar == std::string::npos) break;
            start = bar + 1;
        }
    }
    webview_dispatch(w, runCall, call);
}

} // namespace

void cube_show_error(const char* text) {
    if (gtk_init_check(nullptr, nullptr)) {
        GtkWidget* dialog = gtk_message_dialog_new(nullptr, GTK_DIALOG_MODAL, GTK_MESSAGE_ERROR, GTK_BUTTONS_OK, "%s", text);
        gtk_window_set_title(GTK_WINDOW(dialog), "Cube");
        gtk_dialog_run(GTK_DIALOG(dialog));
        gtk_widget_destroy(dialog);
    } else {
        fprintf(stderr, "Cube error: %s\n", text);
    }
}

int cube_webview_open(const char* title, int width, int height, const char* baseDir, bool debug) {
    std::string base = baseDir ? baseDir : ".";
    if (!appPak.load(base + "/app.pak")) return 1;
    if (!assetsPak.load(base + "/assets.pak")) return 2;

    webview_t w = webview_create(debug ? 1 : 0, nullptr);
    if (w == nullptr) return 3;

    WebKitWebView* view = WEBKIT_WEB_VIEW(
        webview_get_native_handle(w, WEBVIEW_NATIVE_HANDLE_KIND_BROWSER_CONTROLLER));
    if (!view) {
        webview_destroy(w);
        return 4;
    }

    WebKitWebContext* ctx = webkit_web_view_get_context(view);
    webkit_web_context_register_uri_scheme(ctx, "cube", onCubeScheme, nullptr, nullptr);

    webview_bind(w, "__cube", onCall, w);
    webview_set_title(w, title);
    webview_set_size(w, width, height, WEBVIEW_HINT_NONE);
    webview_navigate(w, "cube://app/index.html");
    webview_run(w);
    webview_destroy(w);
    return 0;
}

#endif
