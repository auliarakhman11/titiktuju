Add-Type -AssemblyName System.Drawing

$srcPath = "D:\TitikTuju\landing-page\gambar\01-bekantan-kurir.png"
$dstPath = "D:\TitikTuju\landing-page\gambar\01-bekantan-kurir-cutout.png"

$src = [System.Drawing.Bitmap]::FromFile($srcPath)
$w = $src.Width
$h = $src.Height

# LockBits for super fast processing
$rect = New-Object System.Drawing.Rectangle 0, 0, $w, $h
$srcData = $src.LockBits($rect, [System.Drawing.Imaging.ImageLockMode]::ReadOnly, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
$dst = New-Object System.Drawing.Bitmap($w, $h)
$dstData = $dst.LockBits($rect, [System.Drawing.Imaging.ImageLockMode]::WriteOnly, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)

$bytes = [Math]::Abs($srcData.Stride) * $h
$rgbValues = New-Object byte[] $bytes
[System.Runtime.InteropServices.Marshal]::Copy($srcData.Scan0, $rgbValues, 0, $bytes)

# Queue-based flood fill for outer background
$visited = New-Object "bool[]" ($w * $h)
$isBg = New-Object "bool[]" ($w * $h)
$q = New-Object System.Collections.Generic.Queue[int]

for ($x = 0; $x -lt $w; $x++) {
    $idxTop = $x
    $idxBot = ($h - 1) * $w + $x
    $q.Enqueue($idxTop); $visited[$idxTop] = $true
    $q.Enqueue($idxBot); $visited[$idxBot] = $true
}
for ($y = 0; $y -lt $h; $y++) {
    $idxL = $y * $w
    $idxR = $y * $w + ($w - 1)
    $q.Enqueue($idxL); $visited[$idxL] = $true
    $q.Enqueue($idxR); $visited[$idxR] = $true
}

while ($q.Count -gt 0) {
    $idx = $q.Dequeue()
    $byteIdx = $idx * 4
    $b = $rgbValues[$byteIdx]
    $g = $rgbValues[$byteIdx + 1]
    $r = $rgbValues[$byteIdx + 2]
    
    # Check if close to white (threshold 238)
    if ($r -gt 238 -and $g -gt 238 -and $b -gt 238) {
        $isBg[$idx] = $true
        $cy = [Math]::Floor($idx / $w)
        $cx = $idx % $w
        
        # 4 neighbors
        $nList = @()
        if ($cx -gt 0) { $nList += ($idx - 1) }
        if ($cx -lt ($w - 1)) { $nList += ($idx + 1) }
        if ($cy -gt 0) { $nList += ($idx - $w) }
        if ($cy -lt ($h - 1)) { $nList += ($idx + $w) }
        
        foreach ($n in $nList) {
            if (-not $visited[$n]) {
                $visited[$n] = $true
                $q.Enqueue($n)
            }
        }
    }
}

for ($i = 0; $i -lt ($w * $h); $i++) {
    $byteIdx = $i * 4
    if ($isBg[$i]) {
        $rgbValues[$byteIdx + 3] = 0 # Alpha = 0
    }
}

[System.Runtime.InteropServices.Marshal]::Copy($rgbValues, 0, $dstData.Scan0, $bytes)
$src.UnlockBits($srcData)
$dst.UnlockBits($dstData)

$src.Dispose()
$dst.Save($dstPath, [System.Drawing.Imaging.ImageFormat]::Png)
$dst.Dispose()

Write-Host "Cutout successfully saved to $dstPath"
