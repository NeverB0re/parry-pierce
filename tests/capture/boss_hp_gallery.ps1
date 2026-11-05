# 비교용 실제 렌더를 가로로 모은다. 런타임 에셋은 변경하지 않는다.
$ErrorActionPreference='Stop'
Add-Type -AssemblyName System.Drawing
$art=(Resolve-Path (Join-Path $PSScriptRoot '../../docs/art')).Path
foreach($tag in @('ko','ko-small','en-small')) {
    $scenes=if($tag -eq 'en-small'){@('half')}else{@('half','dense','flash','low','exposed','offscreen','fortress')}
    foreach($scene in $scenes) {
        $bitmap=[Drawing.Bitmap]::new(1920,390)
        $graphics=[Drawing.Graphics]::FromImage($bitmap)
        $font=[Drawing.Font]::new('Consolas',18)
        try {
            $graphics.Clear([Drawing.Color]::FromArgb(11,23,32))
            for($i=0;$i -lt 3;$i++) {
                $variant=@('A','B','C')[$i]
                $source=[Drawing.Image]::FromFile((Join-Path $art "hp-study-$tag-$scene-$variant.png"))
                try {
                    $label=@('A / CORE RING','B / TOP BAR','C / BOTTOM BAR')[$i]
                    $graphics.DrawString($label,$font,[Drawing.Brushes]::White,$i*640+12,2)
                    $graphics.DrawImage($source,[Drawing.Rectangle]::new($i*640,30,640,360))
                } finally {$source.Dispose()}
            }
            $bitmap.Save((Join-Path $art "hp-compare-$tag-$scene.png"),[Drawing.Imaging.ImageFormat]::Png)
        } finally {$font.Dispose();$graphics.Dispose();$bitmap.Dispose()}
    }
}
