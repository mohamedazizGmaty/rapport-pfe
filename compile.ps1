# compile.ps1
# Compiles main.tex -> a new numbered PDF each run (main_1.pdf, main_2.pdf ...)
# Cleans stale aux files first, then runs 3 passes to fully populate:
#   - Table of Contents
#   - List of Figures
#   - List of Tables
#   - Cross-references and labels

$base    = 'main'
$ext     = '.pdf'
$num     = 1

while (Test-Path "${base}_${num}${ext}") { $num++ }
$jobname = "${base}_${num}"

Write-Host "==================================================" -ForegroundColor Cyan
Write-Host "  Compiling main.tex => $jobname.pdf"              -ForegroundColor Cyan
Write-Host "==================================================" -ForegroundColor Cyan

# Clean stale auxiliary files for a completely fresh compile
Write-Host "`nCleaning stale aux files..." -ForegroundColor DarkGray
@("${base}.aux","${base}.toc","${base}.lof","${base}.lot","${base}.out","${base}.log") |
    ForEach-Object { Remove-Item $_ -ErrorAction SilentlyContinue }
Get-ChildItem -Filter "${base}_*.aux","${base}_*.toc","${base}_*.lof","${base}_*.lot" |
    Remove-Item -ErrorAction SilentlyContinue

$hasWarnings = $false

foreach ($pass in 1, 2, 3) {
    Write-Host "`n[Pass $pass/3]..." -ForegroundColor Yellow
    $out   = pdflatex -interaction=nonstopmode "-jobname=$jobname" main.tex 2>&1
    $warns = $out | Where-Object { $_ -match "Warning|Error|Fatal" }
    if ($warns) {
        $warns | Select-Object -First 5
        $hasWarnings = $true
    } else {
        Write-Host "  No warnings." -ForegroundColor Green
        $hasWarnings = $false
    }
}

Write-Host ""
$pdfPath = "${jobname}.pdf"
if (Test-Path $pdfPath) {
    $info = Get-Item $pdfPath
    $mb   = [math]::Round($info.Length / 1MB, 1)

    $tocPath = "${jobname}.toc"
    $lofPath = "${jobname}.lof"
    $lotPath = "${jobname}.lot"
    if (Test-Path $tocPath) { Write-Host "TOC: $((Get-Content $tocPath).Count) entries" -ForegroundColor DarkGray }
    if (Test-Path $lofPath) { Write-Host "LOF: $((Get-Content $lofPath).Count) entries" -ForegroundColor DarkGray }
    if (Test-Path $lotPath) { Write-Host "LOT: $((Get-Content $lotPath).Count) entries" -ForegroundColor DarkGray }

    if ($hasWarnings) {
        Write-Host "DONE (with warnings): $($info.Name)  ($mb MB)" -ForegroundColor Yellow
    } else {
        Write-Host "SUCCESS (clean): $($info.Name)  ($mb MB)" -ForegroundColor Green
    }
} else {
    Write-Host "ERROR: PDF was not generated. Check ${jobname}.log for details." -ForegroundColor Red
}
