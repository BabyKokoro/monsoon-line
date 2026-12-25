# Small local web server for trying the installable version. Only this computer can reach it.
$port = 8060
$root = Join-Path $PSScriptRoot 'web'
$types = @{ '.html'='text/html; charset=utf-8'; '.js'='text/javascript'; '.json'='application/manifest+json'; '.wasm'='application/wasm'; '.png'='image/png'; '.pck'='application/octet-stream' }
$listener = New-Object System.Net.HttpListener
$listener.Prefixes.Add("http://localhost:$port/")
$listener.Start()
Write-Host "Monsoon Line: http://localhost:$port/"
Write-Host "Biarkan jendela ini terbuka saat pertama kali membuka game. Tutup untuk berhenti."
while ($listener.IsListening) {
    $context = $listener.GetContext()
    $response = $context.Response
    try {
        $name = [System.IO.Path]::GetFileName($context.Request.Url.LocalPath)
        if ($name -eq '') { $name = 'index.html' }
        $file = Join-Path $root $name
        if (Test-Path -LiteralPath $file -PathType Leaf) {
            $bytes = [System.IO.File]::ReadAllBytes($file)
            $type = $types[[System.IO.Path]::GetExtension($file)]
            if ($type) { $response.ContentType = $type }
            $response.AddHeader('Cache-Control', 'no-cache')
            $response.ContentLength64 = $bytes.Length
            $response.OutputStream.Write($bytes, 0, $bytes.Length)
        } else { $response.StatusCode = 404 }
    } catch { } finally { try { $response.Close() } catch { } }
}
