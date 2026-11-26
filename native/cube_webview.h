#pragma once

// Creates the window, serves app.pak and assets.pak from baseDir and blocks until closed.
// Returns 0 on success; any other value is the step that failed.
int cube_webview_open(const char* title, int width, int height, const char* baseDir, bool debug);

// Shows a native error box.
void cube_show_error(const char* text);
