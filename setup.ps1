# Downloads the native dependencies into .\deps
$ErrorActionPreference = "Stop"
$deps = Join-Path $PSScriptRoot "deps"
New-Item -ItemType Directory -Force $deps | Out-Null

$wv = Join-Path $deps "webview"
if (-not (Test-Path $wv)) {
    $zip = Join-Path $deps "webview.zip"
    Invoke-WebRequest "https://github.com/webview/webview/archive/refs/tags/0.12.0.zip" -OutFile $zip -UseBasicParsing
    Expand-Archive $zip $deps -Force
    Rename-Item (Join-Path $deps "webview-0.12.0") "webview"
    Remove-Item $zip
}

$sdk = Join-Path $deps "webview2"
if (-not (Test-Path $sdk)) {
    $zip = Join-Path $deps "webview2.zip"
    Invoke-WebRequest "https://www.nuget.org/api/v2/package/Microsoft.Web.WebView2" -OutFile $zip -UseBasicParsing
    Expand-Archive $zip $sdk -Force
    Remove-Item $zip
}
Write-Host "Dependencies ready."
