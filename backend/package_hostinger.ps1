# Bisma Tailors — Hostinger Deployment Packaging Script
$ProgressPreference = 'SilentlyContinue'

Write-Host "==========================================================" -ForegroundColor Cyan
Write-Host "  BISMA TAILORS — PACKAGING FOR HOSTINGER SHARED HOSTING  " -ForegroundColor Cyan
Write-Host "==========================================================" -ForegroundColor Cyan

$backendDir = $PSScriptRoot
$distDir = Join-Path $backendDir "dist"
$zipOutput = Join-Path $distDir "bisma_tailors_hostinger_release.zip"

if (Test-Path $distDir) {
    Remove-Item -Recurse -Force $distDir
}
New-Item -ItemType Directory -Path $distDir | Out-Null

Write-Host "`n[1/4] Preparing directories..." -ForegroundColor Yellow
$tempStaging = Join-Path $distDir "staging"
New-Item -ItemType Directory -Path $tempStaging | Out-Null

# Copy source directories
$foldersToCopy = @("app", "bootstrap", "config", "database", "public", "resources", "routes", "vendor")
foreach ($folder in $foldersToCopy) {
    $src = Join-Path $backendDir $folder
    if (Test-Path $src) {
        Write-Host "  Copying $folder..." -ForegroundColor DarkGray
        Copy-Item -Path $src -Destination (Join-Path $tempStaging $folder) -Recurse -Force
    }
}

# Create storage hierarchy
Write-Host "`n[2/4] Setting up clean storage directory..." -ForegroundColor Yellow
$storageFolders = @(
    "storage\app\public",
    "storage\framework\cache\data",
    "storage\framework\sessions",
    "storage\framework\views",
    "storage\logs"
)
foreach ($sf in $storageFolders) {
    $targetPath = Join-Path $tempStaging $sf
    New-Item -ItemType Directory -Path $targetPath -Force | Out-Null
    Set-Content -Path (Join-Path $targetPath ".gitignore") -Value "*`n!.gitignore"
}

# Copy root deployment files
Write-Host "`n[3/4] Copying deployment configuration..." -ForegroundColor Yellow
$filesToCopy = @("artisan", "composer.json", ".env.production.example")
foreach ($file in $filesToCopy) {
    $src = Join-Path $backendDir $file
    if (Test-Path $src) {
        Copy-Item -Path $src -Destination (Join-Path $tempStaging $file) -Force
    }
}

# Compress into release archive using UNIX forward-slashes for Linux compatibility
Write-Host "`n[4/4] Creating Linux-compatible zip bundle: $zipOutput..." -ForegroundColor Yellow
Add-Type -AssemblyName System.IO.Compression
Add-Type -AssemblyName System.IO.Compression.FileSystem

if (Test-Path $zipOutput) {
    Remove-Item -Force $zipOutput
}

$archive = [System.IO.Compression.ZipFile]::Open($zipOutput, [System.IO.Compression.ZipArchiveMode]::Create)
$stagingLength = $tempStaging.Length

Get-ChildItem -Path $tempStaging -Recurse | Where-Object { -not $_.PSIsContainer } | ForEach-Object {
    $relPath = $_.FullName.Substring($stagingLength).TrimStart('\', '/').Replace('\', '/')
    [System.IO.Compression.ZipFileExtensions]::CreateEntryFromFile($archive, $_.FullName, $relPath, [System.IO.Compression.CompressionLevel]::Optimal) | Out-Null
}
$archive.Dispose()

# Cleanup staging
Remove-Item -Recurse -Force $tempStaging

$zipItem = Get-Item $zipOutput
$zipSizeMb = [math]::Round($zipItem.Length / 1MB, 2)
Write-Host "Archive created successfully: $zipOutput" -ForegroundColor Green

