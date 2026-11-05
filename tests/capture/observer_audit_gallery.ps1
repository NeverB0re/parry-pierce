# 실제 렌더 PNG를 검수용 축소판으로 모은다. 게임 에셋은 읽거나 변경하지 않는다.
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing
$artDir = (Resolve-Path (Join-Path $PSScriptRoot '../../docs/art')).Path
$groups = @('pc','compact','touch','touch-compact','ui','ui-touch')
foreach ($mode in $groups) {
    $shots = @(Get-ChildItem -LiteralPath $artDir -Filter "observer-audit-$mode-*.png" | Where-Object {
        ($mode -ne 'touch' -or $_.BaseName -notmatch 'touch-compact') -and
        ($mode -ne 'ui' -or $_.BaseName -notmatch 'ui-touch')
    } | Sort-Object Name)
    for ($page = 0; $page -lt [math]::Ceiling($shots.Count / 8.0); $page++) {
        $count = [math]::Min(8, $shots.Count - $page * 8)
        $canvas = [System.Drawing.Bitmap]::new(1280, [int]([math]::Ceiling($count / 2.0) * 380))
        $gfx = [System.Drawing.Graphics]::FromImage($canvas)
        $font = [System.Drawing.Font]::new('Consolas', 14)
        try {
            $gfx.Clear([System.Drawing.Color]::FromArgb(12,24,33))
            for ($i = 0; $i -lt $count; $i++) {
                $file = $shots[$page * 8 + $i]
                $source = [System.Drawing.Image]::FromFile($file.FullName)
                try {
                    $x = ($i % 2) * 640
                    $y = [int]([math]::Floor($i / 2) * 380)
                    $gfx.DrawString($file.BaseName.Replace('observer-audit-',''), $font, [System.Drawing.Brushes]::White, $x + 8, $y + 1)
                    $gfx.DrawImage($source, [System.Drawing.Rectangle]::new($x, $y + 20, 640, 360))
                } finally { $source.Dispose() }
            }
            $canvas.Save((Join-Path $artDir "observer-audit-review-$mode-$($page + 1).png"), [System.Drawing.Imaging.ImageFormat]::Png)
        } finally {
            $font.Dispose()
            $gfx.Dispose()
            $canvas.Dispose()
        }
    }
    Write-Output "OBSERVER GALLERY $mode $($shots.Count) captures"
}
