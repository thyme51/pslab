# Omdoeber GoPro JPG-billeder (GOPR####.JPG) ud fra det faktiske optagelsestidspunkt
# fundet i EXIF-metadata (DateTimeOriginal) - ikke filens import-/kopieringsdato.
# Traekker samtidig et antal timer fra (default 1) for at rette GoProets manglende sommertid.
#
# Brug:
#   .\rename-gopro-photos.ps1                      # udfoer omdoebning
#   .\rename-gopro-photos.ps1 -WhatIf              # vis kun hvad der ville ske
#   .\rename-gopro-photos.ps1 -HoursToSubtract 0   # spring tidskorrektion over

param(
    [string]$Folder = "C:\Ukraine",
    [string]$NameFilter = "GOPR*.jpg",
    [int]$HoursToSubtract = 1,
    [switch]$WhatIf
)

Add-Type -AssemblyName System.Drawing

if (-not (Test-Path $Folder)) {
    Write-Host "Mappen blev ikke fundet: $Folder" -ForegroundColor Red
    exit 1
}

function Get-ExifDateTaken {
    param([string]$Path)
    $img = $null
    try {
        $img = [System.Drawing.Image]::FromFile($Path)
        try {
            $propItem = $img.GetPropertyItem(36867)  # 0x9003 DateTimeOriginal
        } catch {
            $propItem = $img.GetPropertyItem(306)    # 0x0132 DateTime (fallback)
        }
        $raw = [System.Text.Encoding]::ASCII.GetString($propItem.Value).Trim([char]0)
        return [DateTime]::ParseExact($raw, "yyyy:MM:dd HH:mm:ss", $null)
    } catch {
        return $null
    } finally {
        if ($img) { $img.Dispose() }
    }
}

$files = Get-ChildItem -Path $Folder -File -Filter $NameFilter

if ($files.Count -eq 0) {
    Write-Host "Ingen filer fundet der matcher '$NameFilter' i $Folder" -ForegroundColor Yellow
    exit 0
}

Write-Host "Fandt $($files.Count) fil(er)." -ForegroundColor DarkCyan

foreach ($file in $files) {
    $dt = Get-ExifDateTaken -Path $file.FullName

    if (-not $dt) {
        Write-Host "Ingen EXIF-optagetidspunkt fundet, springer over: $($file.Name)" -ForegroundColor Yellow
        continue
    }

    $adjusted = $dt.AddHours(-$HoursToSubtract)
    $newBaseName = "$($adjusted.ToString('yyyy-MM-dd_HH-mm-ss'))_$($file.BaseName)"
    $newName = "$newBaseName$($file.Extension)"
    $newPath = Join-Path $file.DirectoryName $newName

    if (Test-Path $newPath) {
        Write-Host "Springer over (maalnavn findes allerede): $($file.Name)" -ForegroundColor Yellow
        continue
    }

    if ($WhatIf) {
        Write-Host "[WhatIf] $($file.Name) -> $newName" -ForegroundColor Cyan
    } else {
        Rename-Item -Path $file.FullName -NewName $newName
        Write-Host "Omdoebt: $($file.Name) -> $newName" -ForegroundColor Green
    }
}
