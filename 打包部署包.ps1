# 同步站点文件到 netlify-deploy 并打包 netlify-deploy.zip（供 Netlify 拖拽部署 / CLI 使用）
$ErrorActionPreference = "Stop"
$root = $PSScriptRoot
$deploy = Join-Path $root "netlify-deploy"
$zipPath = Join-Path $root "netlify-deploy.zip"

$syncFiles = @(
    "index.html",
    "styles.css",
    "translations.js",
    "script.js",
    "netlify.toml",
    "records.html",
    "setup.html",
    "setup.js",
    "config-wizard.html",
    "email-mapping.html",
    "admin-settings.html"
)

Write-Host "==> 同步文件到 netlify-deploy ..."
foreach ($name in $syncFiles) {
    $src = Join-Path $root $name
    if (-not (Test-Path $src)) { continue }
    Copy-Item -LiteralPath $src -Destination (Join-Path $deploy $name) -Force
    Write-Host "    $name"
}

Write-Host "==> 同步 data/ 根目录图片与素材 ..."
$dataSrc = Join-Path $root "data"
$dataDst = Join-Path $deploy "data"
if (-not (Test-Path $dataDst)) { New-Item -ItemType Directory -Path $dataDst | Out-Null }
Get-ChildItem -LiteralPath $dataSrc -File | ForEach-Object {
    Copy-Item -LiteralPath $_.FullName -Destination (Join-Path $dataDst $_.Name) -Force
    Write-Host "    data/$($_.Name)"
}

$extraAssets = @(
    "share-og-20260915v2.jpg",
    "AIMakeMoney.png",
    "AIMakeMoneyC.png",
    "AIMakeMoneyE.png",
    "line-qrcode.png.jpg",
    "get customer.png",
    "cannot get customer.png"
)
foreach ($asset in $extraAssets) {
    $fromDeploy = Join-Path $dataDst $asset
    if (Test-Path $fromDeploy) { continue }
    $fromBk1 = Join-Path $dataSrc "BK1\$asset"
    if (Test-Path $fromBk1) {
        Copy-Item -LiteralPath $fromBk1 -Destination $fromDeploy -Force
        Write-Host "    data/$asset (from BK1)"
    }
}

Write-Host "==> 打包 netlify-deploy.zip（不含 data/BK* 备份）..."
if (Test-Path $zipPath) { Remove-Item -LiteralPath $zipPath -Force }

Add-Type -AssemblyName System.IO.Compression
Add-Type -AssemblyName System.IO.Compression.FileSystem

$zip = [System.IO.Compression.ZipFile]::Open($zipPath, [System.IO.Compression.ZipArchiveMode]::Create)
try {
    Get-ChildItem -LiteralPath $deploy -Recurse -File | ForEach-Object {
        $rel = $_.FullName.Substring($deploy.Length + 1) -replace '\\', '/'
        if ($rel -match '(^|/)BK[0-9]+(/|$)') { return }
        [System.IO.Compression.ZipFileExtensions]::CreateEntryFromFile($zip, $_.FullName, $rel) | Out-Null
    }
}
finally {
    $zip.Dispose()
}

$sizeMb = [math]::Round((Get-Item -LiteralPath $zipPath).Length / 1MB, 2)
Write-Host ""
Write-Host "完成: $zipPath ($sizeMb MB)"
Write-Host "Netlify: 后台 Deploys -> 拖拽 zip，或 publish directory 选 netlify-deploy 文件夹"