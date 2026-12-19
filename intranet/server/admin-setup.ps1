# ACLiSS 管理者ページの設定（サーバーで1回だけ実行する）
#
# 使い方: 管理者として開いた PowerShell で、このファイルのあるフォルダに移動してから
#   powershell -ExecutionPolicy Bypass -File .\admin-setup.ps1
#
# やること:
#   1. IISに「基本認証」と「URL承認」の機能を入れる（入っていなければ）
#   2. 管理者ページを見られる人のグループ「ACLiSS-Admins」を作る
#   3. 管理者ページの下の logs/ を、IISのログフォルダにつなぐ
#   4. 管理者ページを「https・ID/パスワード必須」にする（だれでも見られる設定を外す）
#   5. ログフォルダを読めるようにする
# 何度実行しても同じ状態になる。人の追加は admin-add-user.ps1 で行う。

param(
  [string]$Site = 'Default Web Site',
  [string]$AppPath = 'acliss'
)
$ErrorActionPreference = 'Stop'
$group = 'ACLiSS-Admins'

Write-Host '1/5 IISの機能を確認しています（入れる場合は数分かかります）...'
$need = @('Web-Basic-Auth', 'Web-Url-Auth') | Where-Object { -not (Get-WindowsFeature $_).Installed }
if ($need) { Install-WindowsFeature $need | Out-Null }
Import-Module WebAdministration

$siteObj = Get-Website -Name $Site
if (-not $siteObj) { throw "IISにサイト「$Site」が見つかりません。" }
# admin フォルダの場所（ディスク上）。アプリのフォルダ（$AppPath）がIISのアプリケーション・仮想ディレクトリなら、その置き場所から探す
$appVdir = Get-WebVirtualDirectory -Site $Site -Name $AppPath -ErrorAction SilentlyContinue
$appApp = Get-WebApplication -Site $Site -Name $AppPath -ErrorAction SilentlyContinue
if ($appApp) { $appDir = [Environment]::ExpandEnvironmentVariables($appApp.PhysicalPath) }
elseif ($appVdir) { $appDir = [Environment]::ExpandEnvironmentVariables($appVdir.PhysicalPath) }
else { $appDir = Join-Path ([Environment]::ExpandEnvironmentVariables($siteObj.physicalPath)) $AppPath }
$adminDir = Join-Path $appDir 'admin'
if (-not (Test-Path (Join-Path $adminDir 'index.html'))) {
  throw "$adminDir に index.html が見つかりません。入れ替え用zipの中の admin フォルダを、アプリのフォルダに上書きしてから（アプリのフォルダ名が違う時は -AppPath フォルダ名 を付けて）、もう一度実行してください。"
}
Write-Host "  管理者ページのフォルダ: $adminDir"
$logDir = Join-Path ([Environment]::ExpandEnvironmentVariables($siteObj.logFile.directory)) ('W3SVC' + $siteObj.id)
if (-not (Test-Path $logDir)) { throw "IISのログフォルダ $logDir が見つかりません。" }

Write-Host "2/5 グループ「$group」を用意しています..."
if (-not (Get-LocalGroup -Name $group -ErrorAction SilentlyContinue)) {
  New-LocalGroup -Name $group -Description 'ACLiSS 管理者ページを見られる人' | Out-Null
}

Write-Host "3/5 logs/ を $logDir につないでいます..."
if ($appApp) { New-WebVirtualDirectory -Site $Site -Application $AppPath -Name 'admin/logs' -PhysicalPath $logDir -Force | Out-Null }
else { New-WebVirtualDirectory -Site $Site -Name "$AppPath/admin/logs" -PhysicalPath $logDir -Force | Out-Null }

Write-Host '4/5 ID・パスワードと https を必須にしています...'
$ps = 'MACHINE/WEBROOT/APPHOST'
$loc = "$Site/$AppPath/admin"
$auth = 'system.webServer/security/authentication'
Set-WebConfigurationProperty -PSPath $ps -Location $loc -Filter "$auth/anonymousAuthentication" -Name enabled -Value $false
Set-WebConfigurationProperty -PSPath $ps -Location $loc -Filter "$auth/windowsAuthentication" -Name enabled -Value $false
Set-WebConfigurationProperty -PSPath $ps -Location $loc -Filter "$auth/basicAuthentication" -Name enabled -Value $true
Set-WebConfigurationProperty -PSPath $ps -Location $loc -Filter "$auth/basicAuthentication" -Name defaultLogonDomain -Value $env:COMPUTERNAME
Set-WebConfigurationProperty -PSPath $ps -Location $loc -Filter "$auth/basicAuthentication" -Name realm -Value 'ACLiSS'
Set-WebConfigurationProperty -PSPath $ps -Location $loc -Filter 'system.webServer/security/access' -Name sslFlags -Value 'Ssl'

Write-Host '5/5 ログフォルダを読めるようにしています...'
icacls $logDir /grant "${group}:(OI)(CI)RX" "IIS_IUSRS:(OI)(CI)RX" | Out-Null

$https = Get-WebBinding -Name $Site -Protocol https
Write-Host ''
Write-Host '設定が終わりました。' -ForegroundColor Green
Write-Host "  管理者ページ: https://<サーバーのIPアドレス>/$AppPath/admin/"
Write-Host '  見る人の追加: powershell -ExecutionPolicy Bypass -File .\admin-add-user.ps1'
if (-not $https) {
  Write-Host '  ※ このサイトにはまだ https の設定がありません。https を設定するまで管理者ページは開けません。' -ForegroundColor Yellow
}
