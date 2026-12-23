<#
.SYNOPSIS
Konversi MP4 hasil render final (41 detik, 1280x720, 24fps) menjadi format Ogg Theora (.ogv) untuk Godot 4.7 OpeningVideoScene.tscn.
Script ini otomatis membuat backup opening.ogv lama sebelum menyalin video baru.
Membutuhkan FFmpeg terpasang di PATH Windows.
#>
param(
    [Parameter(Mandatory=$true)]
    [string]$InputMp4
)

if (-not (Test-Path $InputMp4)) {
    Write-Error "File MP4 tidak ditemukan: $InputMp4"
    exit 1
}

$ffmpeg = Get-Command ffmpeg -ErrorAction SilentlyContinue
if (-not $ffmpeg) {
    Write-Error "FFmpeg belum terpasang di PATH. Install dengan: winget install Gyan.FFmpeg"
    exit 1
}

$targetMp4 = "a:\Game\Fallen\assets\Scene\opening.mp4"
$targetOgv = "a:\Game\Fallen\assets\Scene\opening.ogv"
$timestamp = Get-Date -Format "yyyyMMdd_HHmmss"

if (Test-Path $targetOgv) {
    Copy-Item $targetOgv "$targetOgv.bak_$timestamp" -Force
    Write-Host "Backup dibuat: $targetOgv.bak_$timestamp" -ForegroundColor Cyan
}

# 1. Rapikan resolusi 1280x720 24fps MP4
ffmpeg -y -i $InputMp4 -vf "scale=1280:720:force_original_aspect_ratio=decrease,pad=1280:720:(ow-iw)/2:(oh-ih)/2" -r 24 -c:v libx264 -crf 18 -c:a aac -b:a 192k $targetMp4

# 2. Encode ke Ogg Theora + Vorbis (.ogv) standar VideoStreamPlayer Godot 4.7
ffmpeg -y -i $targetMp4 -c:v libtheora -q:v 8 -c:a libvorbis -q:a 6 $targetOgv

Write-Host "Selesai! opening.ogv baru siap dites di Godot 4.7 (src/ui/OpeningVideoScene.tscn)." -ForegroundColor Green
