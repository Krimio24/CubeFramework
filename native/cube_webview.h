#pragma once

// Crea la ventana, sirve app.pak y assets.pak desde baseDir y bloquea hasta cerrar.
// Devuelve 0 si todo fue bien; otro valor indica el paso que fallo.
int cube_webview_open(const char* title, int width, int height, const char* baseDir, bool debug);

// Muestra un cuadro de error nativo.
void cube_show_error(const char* text);
