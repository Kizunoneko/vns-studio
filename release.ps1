# ============================================================
#  VNS Studio · 一键发布（桌面版 + 自动清理旧版本）
#  用法：  powershell -ExecutionPolicy Bypass -File .\release.ps1
#
#  做的事：
#    1) 从 VNS.new.html 读版本号 -> desktop/package.json
#    2) 同步到 desktop\app\index.html
#    3) 生成图标
#    4) 打包 Windows 安装包
#    5) 拷到桌面 + 生成 update.json + 放进 gitsite\downloads
#    6) 删除桌面 / release 里的旧安装包（只留最新）
#    7) 覆盖升级已安装的副本（D:\VHS-STUDIO\VNS Studio），同步卸载列表版本号
# ============================================================

$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $MyInvocation.MyCommand.Path
Set-Location $root
if (-not (Test-Path 'VNS.new.html')) { throw 'cannot find VNS.new.html' }
# 仓库根：可能就在当前目录，也可能在 gitsite/ 子目录
$repo = if (Test-Path (Join-Path $root '.git')) { '.' } else { 'gitsite' }

Write-Host '[1/7] reading version ...' -ForegroundColor Cyan
node 'desktop\sync-version.js'
if ($LASTEXITCODE -ne 0) { throw 'version sync failed' }
$pkgVersion = (node -p "require('./desktop/package.json').version").Trim()
Write-Host ('      ' + $pkgVersion) -ForegroundColor DarkGray

Write-Host '[2/7] syncing html to desktop ...' -ForegroundColor Cyan
New-Item -ItemType Directory -Force -Path 'desktop\app' | Out-Null
Copy-Item 'VNS.new.html' 'desktop\app\index.html' -Force
if (Test-Path 'desktop\app\fonts\zpix.woff2') { node 'desktop\patch-font.js' }

Write-Host '[3/7] building icon ...' -ForegroundColor Cyan
node 'desktop\make-icon.js'

Write-Host '[4/7] packaging installer ...' -ForegroundColor Cyan
if (-not (Test-Path 'desktop\node_modules\electron')) {
  Push-Location 'desktop'
  npm install --no-audit --no-fund --registry https://registry.npmmirror.com
  Pop-Location
}
$env:ELECTRON_MIRROR = 'https://npmmirror.com/mirrors/electron/'
$env:ELECTRON_BUILDER_BINARIES_MIRROR = 'https://npmmirror.com/mirrors/electron-builder-binaries/'
Push-Location 'desktop'
npm run dist
Pop-Location

$setup = Get-ChildItem 'release\VNS-Studio-Setup-*.exe' -ErrorAction SilentlyContinue |
         Sort-Object LastWriteTime -Descending | Select-Object -First 1
if (-not $setup) { throw 'build failed: no installer found' }

Write-Host '[5/7] publishing to web + desktop ...' -ForegroundColor Cyan
$dl = Join-Path $repo 'downloads'
New-Item -ItemType Directory -Force -Path $dl | Out-Null
Get-ChildItem (Join-Path $dl 'VNS-Studio-Setup-*.exe') -ErrorAction SilentlyContinue | Remove-Item -Force
Copy-Item $setup.FullName (Join-Path $dl $setup.Name) -Force
node 'desktop\update-readme.js'
node 'desktop\make-update-json.js'

$desktopCopy = Join-Path ([Environment]::GetFolderPath('Desktop')) $setup.Name
Copy-Item $setup.FullName $desktopCopy -Force

Write-Host '[6/7] removing old installers ...' -ForegroundColor Cyan
Get-ChildItem ([Environment]::GetFolderPath('Desktop')) -Filter 'VNS-Studio-Setup-*.exe' -ErrorAction SilentlyContinue |
  Where-Object { $_.Name -ne $setup.Name } | ForEach-Object { Remove-Item $_.FullName -Force; Write-Host ('      removed ' + $_.Name) -ForegroundColor DarkGray }
Get-ChildItem 'release\VNS-Studio-Setup-*.exe' -ErrorAction SilentlyContinue |
  Where-Object { $_.Name -ne $setup.Name } | ForEach-Object { Remove-Item $_.FullName -Force }

Write-Host '[7/7] upgrading installed copy ...' -ForegroundColor Cyan
$installed = 'D:\VHS-STUDIO\VNS Studio'
if (Test-Path (Join-Path $installed 'VNS Studio.exe')) {
  $running = Get-Process -Name 'VNS Studio' -ErrorAction SilentlyContinue
  if ($running) {
    Write-Host '      程序正在运行，跳过覆盖升级（关掉后重跑本脚本即可）' -ForegroundColor Yellow
  } else {
    $seven = Join-Path $root 'desktop\node_modules\7zip-bin\win\x64\7za.exe'
    if (Test-Path $seven) {
      $tmp = Join-Path $root '_upd_stage'
      Remove-Item $tmp -Recurse -Force -ErrorAction SilentlyContinue
      New-Item -ItemType Directory -Force -Path $tmp | Out-Null
      & $seven x $setup.FullName "-o$tmp" -y | Out-Null
      Copy-Item ($tmp + '\*') -Destination $installed -Recurse -Force
      Remove-Item $tmp -Recurse -Force -ErrorAction SilentlyContinue
      Write-Host ('      upgraded: ' + $installed) -ForegroundColor DarkGray
      $key = Get-ChildItem 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall' -ErrorAction SilentlyContinue |
        Where-Object { (Get-ItemProperty $_.PSPath -ErrorAction SilentlyContinue).DisplayName -like 'VNS Studio*' } |
        Select-Object -First 1
      if ($key) {
        Set-ItemProperty $key.PSPath -Name DisplayName -Value ('VNS Studio ' + $pkgVersion) -ErrorAction SilentlyContinue
        Set-ItemProperty $key.PSPath -Name DisplayVersion -Value $pkgVersion -ErrorAction SilentlyContinue
      }
    }
  }
} else {
  Write-Host '      no installed copy at D:\VHS-STUDIO\VNS Studio, skipped' -ForegroundColor DarkGray
}

Write-Host ''
Write-Host '----------------------------------------' -ForegroundColor Green
Write-Host ('installer: ' + $setup.FullName) -ForegroundColor Green
Write-Host ('desktop:   ' + $desktopCopy) -ForegroundColor Green
Write-Host ('version:   ' + $pkgVersion) -ForegroundColor Green
Write-Host '----------------------------------------' -ForegroundColor Green
