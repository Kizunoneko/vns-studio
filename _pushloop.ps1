$ErrorActionPreference = 'Continue'
Set-Location 'C:\Users\tea5sssss\VNS-Studio-src'
$log = 'C:\Users\tea5sssss\VNS-Studio-src\pushloop.log'
"start $(Get-Date -Format o)" | Out-File $log -Encoding utf8
for ($i = 1; $i -le 12; $i++) {
  "attempt $i $(Get-Date -Format o)" | Out-File $log -Append -Encoding utf8
  $out = & git push origin main 2>&1
  $out | Out-File $log -Append -Encoding utf8
  if ($LASTEXITCODE -eq 0) {
    "OK" | Out-File $log -Append -Encoding utf8
    break
  }
  Start-Sleep -Seconds 12
}
"done $(Get-Date -Format o)" | Out-File $log -Append -Encoding utf8
