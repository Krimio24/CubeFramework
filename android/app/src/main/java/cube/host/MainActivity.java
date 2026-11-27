package cube.host;

import android.Manifest;
import android.app.Activity;
import android.app.AlertDialog;
import android.app.Notification;
import android.app.NotificationChannel;
import android.app.NotificationManager;
import android.app.PendingIntent;
import android.content.Intent;
import android.content.pm.PackageManager;
import android.net.Uri;
import android.os.Build;
import android.os.Bundle;
import android.os.SystemClock;
import android.os.VibrationEffect;
import android.os.Vibrator;
import android.provider.Settings;
import android.view.View;
import android.view.WindowManager;
import android.webkit.JavascriptInterface;
import android.webkit.WebResourceRequest;
import android.webkit.WebResourceResponse;
import android.webkit.WebSettings;
import android.webkit.WebView;
import android.webkit.WebViewClient;
import android.window.OnBackInvokedDispatcher;

import java.io.ByteArrayInputStream;
import java.io.IOException;
import java.util.HashMap;
import java.util.Map;
import java.util.regex.Matcher;
import java.util.regex.Pattern;

public class MainActivity extends Activity {
    private static final String ORIGIN_HOST = "cube.example";
    private static final String CHANNEL = "cube";
    private static final int PROGRESS_ID = 1;

    private WebView web;
    private Pak appPak;
    private Pak assetsPak;
    private boolean fullscreen = true;
    private int nextNotification = 2;
    private long lastProgress = 0;
    private boolean liveActive = false;
    private boolean askedPromotion = false;
    private boolean resumed = false;

    @Override
    protected void onCreate(Bundle state) {
        super.onCreate(state);
        getWindow().addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON);

        try {
            appPak = new Pak(getAssets(), "app.pak");
            assetsPak = new Pak(getAssets(), "assets.pak");
        } catch (IOException e) {
            throw new RuntimeException(e);
        }

        getSystemService(NotificationManager.class).createNotificationChannel(
            new NotificationChannel(CHANNEL, "Alerts", NotificationManager.IMPORTANCE_DEFAULT));

        WebView.setWebContentsDebuggingEnabled(getResources().getBoolean(R.bool.cube_debug));
        web = new WebView(this);
        WebSettings settings = web.getSettings();
        settings.setJavaScriptEnabled(true);
        settings.setDomStorageEnabled(true);
        settings.setMediaPlaybackRequiresUserGesture(false);
        settings.setAllowFileAccess(false);
        settings.setAllowContentAccess(false);
        web.addJavascriptInterface(new Bridge(), "CubeAndroid");
        web.setWebViewClient(new Client());
        setContentView(web);
        web.loadUrl("https://" + ORIGIN_HOST + "/index.html");

        if (Build.VERSION.SDK_INT >= 33) {
            getOnBackInvokedDispatcher().registerOnBackInvokedCallback(
                OnBackInvokedDispatcher.PRIORITY_DEFAULT, this::sendBack);
        }
    }

    /** The back button reaches the game as the Escape key. */
    private void sendBack() {
        web.evaluateJavascript("for (const t of ['keydown','keyup'])"
            + " window.dispatchEvent(new KeyboardEvent(t, {code: 'Escape', key: 'Escape'}))", null);
    }

    @Override
    @SuppressWarnings("deprecation")
    public void onBackPressed() {
        sendBack();
    }

    @Override
    protected void onPause() {
        resumed = false;
        // Keep the page running while a Live Update is in progress
        if (!liveActive) {
            web.onPause();
            web.pauseTimers();
        }
        super.onPause();
    }

    @Override
    protected void onResume() {
        super.onResume();
        resumed = true;
        web.resumeTimers();
        web.onResume();
    }

    @Override
    protected void onDestroy() {
        getSystemService(NotificationManager.class).cancel(PROGRESS_ID);
        web.destroy();
        super.onDestroy();
    }

    @Override
    public void onWindowFocusChanged(boolean focused) {
        super.onWindowFocusChanged(focused);
        if (focused) applyFullscreen();
    }

    @SuppressWarnings("deprecation")
    private void applyFullscreen() {
        int flags = View.SYSTEM_UI_FLAG_VISIBLE;
        if (fullscreen) {
            flags = View.SYSTEM_UI_FLAG_FULLSCREEN | View.SYSTEM_UI_FLAG_HIDE_NAVIGATION
                | View.SYSTEM_UI_FLAG_IMMERSIVE_STICKY | View.SYSTEM_UI_FLAG_LAYOUT_STABLE
                | View.SYSTEM_UI_FLAG_LAYOUT_FULLSCREEN | View.SYSTEM_UI_FLAG_LAYOUT_HIDE_NAVIGATION;
        }
        getWindow().getDecorView().setSystemUiVisibility(flags);
    }

    private final class Client extends WebViewClient {
        @Override
        public boolean shouldOverrideUrlLoading(WebView view, WebResourceRequest request) {
            // The native bridge must only be available to the game's pages
            return !ORIGIN_HOST.equals(request.getUrl().getHost());
        }

        @Override
        public WebResourceResponse shouldInterceptRequest(WebView view, WebResourceRequest request) {
            Uri uri = request.getUrl();
            if (!ORIGIN_HOST.equals(uri.getHost()) || uri.getPath() == null) return null;

            String name = uri.getPath().replaceFirst("^/", "");
            Pak pak = appPak;
            if (name.startsWith("assets/")) {
                pak = assetsPak;
                name = name.substring(7);
            }

            Pak.Entry entry = pak.find(name);
            Map<String, String> headers = new HashMap<>();
            headers.put("Cache-Control", "no-store");
            if (entry == null)
                return response(name, 404, "Not Found", headers, new byte[0]);

            int from = 0;
            int to = entry.size - 1;
            boolean partial = false;
            String range = request.getRequestHeaders().get("Range");
            if (range != null) {
                Matcher match = Pattern.compile("bytes=(\\d+)-(\\d*)").matcher(range);
                if (match.matches()) {
                    long a = Long.parseLong(match.group(1));
                    long b = match.group(2).isEmpty() ? to : Long.parseLong(match.group(2));
                    if (a < entry.size && b >= a) {
                        from = (int) a;
                        to = (int) Math.min(b, to);
                        partial = true;
                    }
                }
            }

            try {
                byte[] data = pak.read(entry, from, Math.max(0, to - from + 1));
                headers.put("Accept-Ranges", "bytes");
                headers.put("Content-Length", String.valueOf(data.length));
                if (partial)
                    headers.put("Content-Range", "bytes " + from + "-" + to + "/" + entry.size);
                return response(name, partial ? 206 : 200, partial ? "Partial Content" : "OK", headers, data);
            } catch (IOException e) {
                return response(name, 500, "Error", headers, new byte[0]);
            }
        }
    }

    private WebResourceResponse response(String name, int status, String reason, Map<String, String> headers, byte[] data) {
        return new WebResourceResponse(mimeType(name), "utf-8", status, reason, headers, new ByteArrayInputStream(data));
    }

    private static String mimeType(String name) {
        String ext = name.substring(name.lastIndexOf('.') + 1).toLowerCase(java.util.Locale.ROOT);
        switch (ext) {
            case "html": return "text/html";
            case "js": return "text/javascript";
            case "css": return "text/css";
            case "json": return "application/json";
            case "txt": case "frag": case "vert": case "xml": return "text/plain";
            case "png": return "image/png";
            case "jpg": case "jpeg": return "image/jpeg";
            case "gif": return "image/gif";
            case "webp": return "image/webp";
            case "svg": return "image/svg+xml";
            case "ogg": return "audio/ogg";
            case "mp3": return "audio/mpeg";
            case "wav": return "audio/wav";
            case "mp4": return "video/mp4";
            case "webm": return "video/webm";
            case "ttf": return "font/ttf";
            case "woff2": return "font/woff2";
            default: return "application/octet-stream";
        }
    }

    private final class Bridge {
        @JavascriptInterface
        public void call(final int id, final String payload) {
            runOnUiThread(() -> handle(id, payload.split("\\|", -1)));
        }
    }

    private void resolve(int id, boolean value) {
        web.evaluateJavascript("window.__cubeResolve(" + id + "," + value + ")", null);
    }

    private static String arg(String[] parts, int index) {
        return index < parts.length ? Uri.decode(parts[index]) : "";
    }

    private void handle(int id, String[] parts) {
        switch (arg(parts, 0)) {
            case "message":
                showMessage(id, arg(parts, 1), arg(parts, 2), arg(parts, 3));
                return;
            case "notify":
                resolve(id, post(nextNotification++, builder(arg(parts, 1)).setContentText(arg(parts, 2)).setAutoCancel(true)));
                return;
            case "progress":
                resolve(id, progress(arg(parts, 1), arg(parts, 2), arg(parts, 3)));
                return;
            case "vibrate":
                resolve(id, vibrate(arg(parts, 1), arg(parts, 2)));
                return;
            case "fullscreen":
                fullscreen = arg(parts, 1).equals("1");
                applyFullscreen();
                break;
            case "close":
                finish();
                break;
            default:
                resolve(id, false);
                return;
        }
        resolve(id, true);
    }

    @SuppressWarnings("deprecation")
    private boolean vibrate(String intensity, String milliseconds) {
        Vibrator vibrator = getSystemService(Vibrator.class);
        if (vibrator == null || !vibrator.hasVibrator()) return false;
        // Phones without amplitude control ignore the intensity
        int amplitude = Math.max(1, Math.min(255, (int) Math.round(Double.parseDouble(intensity) * 255)));
        long duration = Math.max(1, Math.min(5000, Long.parseLong(milliseconds)));
        vibrator.vibrate(VibrationEffect.createOneShot(duration, amplitude));
        return true;
    }

    private void showMessage(int id, String title, String text, String type) {
        final boolean[] answer = {false};
        AlertDialog.Builder dialog = new AlertDialog.Builder(this).setTitle(title).setMessage(text);
        if (type.equals("confirm")) {
            dialog.setPositiveButton(android.R.string.yes, (d, which) -> answer[0] = true);
            dialog.setNegativeButton(android.R.string.no, null);
        } else {
            dialog.setPositiveButton(android.R.string.ok, (d, which) -> answer[0] = true);
        }
        dialog.setOnDismissListener(d -> resolve(id, answer[0]));
        dialog.show();
    }

    private Notification.Builder builder(String title) {
        PendingIntent open = PendingIntent.getActivity(this, 0, new Intent(this, MainActivity.class),
            PendingIntent.FLAG_IMMUTABLE);
        return new Notification.Builder(this, CHANNEL)
            .setSmallIcon(android.R.drawable.ic_dialog_info)
            .setContentTitle(title.isEmpty() ? getString(R.string.cube_title) : title)
            .setContentIntent(open);
    }

    /** The first time it asks for permission and returns false. */
    private boolean post(int id, Notification.Builder builder) {
        if (Build.VERSION.SDK_INT >= 33
            && checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) != PackageManager.PERMISSION_GRANTED) {
            requestPermissions(new String[] {Manifest.permission.POST_NOTIFICATIONS}, 1);
            return false;
        }
        getSystemService(NotificationManager.class).notify(id, builder.build());
        return true;
    }

    /** Android 16+ uses ProgressStyle and asks to be shown as a Live Update. */
    private boolean progress(String amount, String state, String title) {
        if (state.equals("none")) {
            liveActive = false;
            // Finished while in the background: pause now
            if (!resumed) {
                web.onPause();
                web.pauseTimers();
            }
            getSystemService(NotificationManager.class).cancel(PROGRESS_ID);
            return true;
        }

        int value = amount.isEmpty() ? 0 : Integer.parseInt(amount);
        boolean loading = state.equals("loading");
        long now = SystemClock.elapsedRealtime();
        // Android drops updates that come too fast
        if (state.equals("normal") && value < 1000 && now - lastProgress < 300) return true;
        lastProgress = now;

        Notification.Builder builder = builder(title).setOngoing(true).setOnlyAlertOnce(true);
        if (Build.VERSION.SDK_INT >= 36) {
            Notification.ProgressStyle style = new Notification.ProgressStyle()
                .addProgressSegment(new Notification.ProgressStyle.Segment(1000))
                .setProgress(value)
                .setProgressIndeterminate(loading);
            builder.setStyle(style);
            builder.getExtras().putBoolean("android.requestPromotedOngoing", true);
            if (!loading) builder.setShortCriticalText((value / 10) + "%");
            askForPromotion();
        } else {
            builder.setProgress(1000, value, loading);
        }
        liveActive = post(PROGRESS_ID, builder);
        return liveActive;
    }

    /** The user can turn Live Updates off per app; open the settings once if so. */
    private void askForPromotion() {
        if (Build.VERSION.SDK_INT < 36 || askedPromotion) return;
        if (getSystemService(NotificationManager.class).canPostPromotedNotifications()) return;
        askedPromotion = true;
        startActivity(new Intent(Settings.ACTION_APP_NOTIFICATION_SETTINGS)
            .putExtra(Settings.EXTRA_APP_PACKAGE, getPackageName()));
    }
}
