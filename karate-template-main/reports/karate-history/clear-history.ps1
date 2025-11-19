# Clear Karate report history
$here = Split-Path -Parent $MyInvocation.MyCommand.Path
$runs = Get-ChildItem -Path $here -Directory -Filter 'run-*' -ErrorAction SilentlyContinue
foreach($d in $runs){ Remove-Item -Recurse -Force -LiteralPath $d.FullName -ErrorAction SilentlyContinue }
Write-Host "History cleared. Re-run 'mvn verify' to regenerate index."
