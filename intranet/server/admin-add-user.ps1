# ACLiSS 管理者ページを見られる人を追加する（パスワードの変更にも使える）
#
# 使い方: 管理者として開いた PowerShell で、このファイルのあるフォルダに移動してから
#   powershell -ExecutionPolicy Bypass -File .\admin-add-user.ps1
#
# サーバーの中だけのアカウント（ローカルユーザー）を作り、グループ「ACLiSS-Admins」に入れる。
# このアカウントは管理者ページを見るためだけのもので、サーバーへのリモートデスクトップには使えない。
# 見られなくする時:  Remove-LocalGroupMember -Group ACLiSS-Admins -Member <ユーザー名>
# アカウントごと消す時: Remove-LocalUser -Name <ユーザー名>

$ErrorActionPreference = 'Stop'
$group = 'ACLiSS-Admins'
if (-not (Get-LocalGroup -Name $group -ErrorAction SilentlyContinue)) {
  throw "グループ「$group」がありません。先に admin-setup.ps1 を実行してください。"
}

function Plain([securestring]$s) {
  $b = [Runtime.InteropServices.Marshal]::SecureStringToBSTR($s)
  try { [Runtime.InteropServices.Marshal]::PtrToStringBSTR($b) } finally { [Runtime.InteropServices.Marshal]::ZeroFreeBSTR($b) }
}

$name = Read-Host 'ユーザー名（半角英数字。例: acliss-yamada）'
if ($name -notmatch '^[A-Za-z0-9._-]{1,20}$') { throw 'ユーザー名は半角の英数字と . _ - で、20文字までにしてください。' }
$exists = [bool](Get-LocalUser -Name $name -ErrorAction SilentlyContinue)
if (-not $exists) { $full = Read-Host '表示名（例: 検査部 山田）' }

$pw = Read-Host 'パスワード（10文字以上・英大文字/小文字/数字を混ぜる。画面には出ません）' -AsSecureString
$pw2 = Read-Host 'もう一度同じパスワード' -AsSecureString
if ((Plain $pw) -ne (Plain $pw2)) { throw 'パスワードが一致しません。もう一度やり直してください。' }
if ((Plain $pw).Length -lt 10) { throw 'パスワードは10文字以上にしてください。' }

if ($exists) {
  try { Set-LocalUser -Name $name -Password $pw }
  catch [Microsoft.PowerShell.Commands.InvalidPasswordException] {
    throw 'このサーバーのパスワードの決まり（Windowsの「複雑さの要件」など）に合いませんでした。英大文字・記号を混ぜるか、もっと長くしてください。'
  }
  Write-Host "「$name」のパスワードを変更しました。"
} else {
  try {
    New-LocalUser -Name $name -FullName $full -Description 'ACLiSS 管理者ページ用' -Password $pw -PasswordNeverExpires -UserMayNotChangePassword | Out-Null
  } catch [Microsoft.PowerShell.Commands.InvalidPasswordException] {
    throw 'このサーバーのパスワードの決まり（Windowsの「複雑さの要件」など）に合いませんでした。英大文字・記号を混ぜるか、もっと長くしてください。'
  }
  Write-Host "「$name」を作りました。"
}
if (-not (Get-LocalGroupMember -Group $group | Where-Object { $_.Name -like "*\$name" })) {
  Add-LocalGroupMember -Group $group -Member $name
}
Write-Host "「$name」は管理者ページを見られます。ログイン画面では、ユーザー名「$name」と今のパスワードを入れてください。" -ForegroundColor Green
