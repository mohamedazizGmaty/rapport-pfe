# compile.ps1
# Compiles main.tex → a new numbered PDF each run (main_1.pdf, main_2.pdf ...)
# Cleans stale aux files first, then runs 3 passes to fully populate:
#   - Table of Contents
#   - List of Figures
#   - Cross-references and labels

$base = 'main'
$ext  = '.pdf'
$num  = 1

while (Test-Path "${base}_${num}${ext}") { $num++ }
$jobname = "${base}_${num}"

Write-Host "==================================================" -ForegroundColor Cyan
Write-Host "  Compiling main.tex => $jobname.pdf"              -ForegroundColor Cyan
Write-Host "==================================================" -ForegroundColor Cyan

# Clean stale auxiliary files for a fresh compile
Write-Host "`nCleaning stale aux files..." -ForegroundColor DarkGray
Remove-Item -ErrorAction SilentlyContinue "${base}.aux","${base}.toc","${base}.lof","${base}.lot","${base}.out","${base}.log"
Get-ChildItem -Filter "${base}_*.aux","${base}_*.toc","${base}_*.lof","${base}_*.out" | Remove-Item -ErrorAction SilentlyContinue

$hasWarnings = $false

foreach ($pass in 1, 2, 3) {
    Write-Host "`n[Pass $pass/3]..." -ForegroundColor Yellow
    $out = pdflatex -interaction=nonstopmode "-jobname=$jobname" main.tex 2>&1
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
if (Test-Path "${jobname}.pdf") {
    $info = Get-Item "${jobname}.pdf"
    $mb   = [math]::Round($info.Length / 1MB, 1)

    # Verify TOC and LOF were generated
    if (Test-Path "${jobname}.toc") {
        $tocLines = (Get-Content "${jobname}.toc").Count
        Write-Host "TOC: $tocLines entries" -ForegroundColor DarkGray
    }
    if (Test-Path "${jobname}.lof") {
        $lofLines = (Get-Content "${jobname}.lof").Count
        Write-Host "LOF: $lofLines entries" -ForegroundColor DarkGray
    }

    if ($hasWarnings) {
        Write-Host "DONE (with warnings): $($info.Name)  ($mb MB)" -ForegroundColor Yellow
    } else {
        Write-Host "SUCCESS (clean): $($info.Name)  ($mb MB)" -ForegroundColor Green
    }
} else {
    Write-Host "ERROR: PDF was not generated. Check ${jobname}.log for details." -ForegroundColor Red
}
