# SQLcl-run Installation Script for Windows
# Requires PowerShell 5.1 or higher

#Requires -Version 5.1

Write-Host "==========================================" -ForegroundColor Cyan
Write-Host "  SQLcl-run インストールスクリプト (Windows)" -ForegroundColor Cyan
Write-Host "==========================================" -ForegroundColor Cyan
Write-Host ""

function Write-Success {
    param([string]$Message)
    Write-Host "✓ $Message" -ForegroundColor Green
}

function Write-Warning-Custom {
    param([string]$Message)
    Write-Host "⚠ $Message" -ForegroundColor Yellow
}

function Write-Error-Custom {
    param([string]$Message)
    Write-Host "✗ $Message" -ForegroundColor Red
}

# Check if running as Administrator (optional, but recommended for PATH modification)
$isAdmin = ([Security.Principal.WindowsPrincipal] [Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)

if (-not $isAdmin) {
    Write-Warning-Custom "管理者権限で実行されていません。ユーザー環境変数のみ設定されます。"
    Write-Host ""
}

# 1. Check SQLcl installation
Write-Host "1. SQLclのインストール確認..." -ForegroundColor White
$sqlCmd = Get-Command sql -ErrorAction SilentlyContinue
if (-not $sqlCmd) {
    Write-Error-Custom "SQLclがインストールされていません。先にSQLclをインストールしてください。"
    Write-Host ""
    Write-Host "SQLclダウンロード: https://www.oracle.com/database/sqldeveloper/technologies/sqlcl/"
    exit 1
}
Write-Success "SQLcl が見つかりました: $($sqlCmd.Source)"
Write-Host ""

# 2. Create installation directory
Write-Host "2. インストールディレクトリの作成..." -ForegroundColor White
$InstallDir = Join-Path $env:USERPROFILE ".sqlcl-run\bin"
if (-not (Test-Path $InstallDir)) {
    New-Item -ItemType Directory -Path $InstallDir -Force | Out-Null
}
Write-Success "ディレクトリを作成しました: $InstallDir"
Write-Host ""

# 3. Copy sqlcl-run.ps1 script
Write-Host "3. sqlcl-run.ps1 スクリプトのコピー..." -ForegroundColor White
$ScriptDir = Split-Path -Parent $PSCommandPath
$SourceScript = Join-Path $ScriptDir "bin\sqlcl-run.ps1"

if (-not (Test-Path $SourceScript)) {
    Write-Error-Custom "sqlcl-run.ps1 が見つかりません: $SourceScript"
    exit 1
}

Copy-Item $SourceScript -Destination $InstallDir -Force
Write-Success "sqlcl-run.ps1 を $InstallDir にコピーしました"
Write-Host ""

# 4. Create profile directory
Write-Host "4. プロファイルディレクトリの作成..." -ForegroundColor White
$ProfileDir = Join-Path $env:USERPROFILE ".sqlcl-run\profiles"
if (-not (Test-Path $ProfileDir)) {
    New-Item -ItemType Directory -Path $ProfileDir -Force | Out-Null
}
Write-Success "プロファイルディレクトリを作成しました: $ProfileDir"
Write-Host ""

# 5. Add to PATH
Write-Host "5. PATH環境変数の設定..." -ForegroundColor White
$currentPath = [Environment]::GetEnvironmentVariable("Path", "User")
if ($currentPath -notlike "*$InstallDir*") {
    Write-Host "   PATHに $InstallDir を追加します..."
    [Environment]::SetEnvironmentVariable(
        "Path",
        "$currentPath;$InstallDir",
        "User"
    )
    # Update current session PATH
    $env:Path += ";$InstallDir"
    Write-Success "PATHに追加しました（ユーザー環境変数）"
    Write-Warning-Custom "新しいPowerShellセッションで有効になります"
} else {
    Write-Success "$InstallDir は既にPATHに含まれています"
}
Write-Host ""

# 6. Create PowerShell alias (optional)
Write-Host "6. PowerShellエイリアスの作成（オプション）..." -ForegroundColor White
$ProfilePath = $PROFILE
if (-not (Test-Path $ProfilePath)) {
    New-Item -ItemType File -Path $ProfilePath -Force | Out-Null
}

$aliasDefinition = @"

# SQLcl-run alias
function sqlcl-run {
    & "$InstallDir\sqlcl-run.ps1" @args
}
"@

$profileContent = Get-Content $ProfilePath -Raw -ErrorAction SilentlyContinue
if ($profileContent -notlike "*sqlcl-run*") {
    Add-Content -Path $ProfilePath -Value $aliasDefinition
    Write-Success "PowerShellプロファイルにエイリアスを追加しました"
    Write-Warning-Custom "新しいPowerShellセッションで 'sqlcl-run' コマンドが使用可能になります"
} else {
    Write-Success "エイリアスは既に設定されています"
}
Write-Host ""

# 7. Database connection setup guide
Write-Host "7. 次のステップ: データベース接続設定" -ForegroundColor White
Write-Host "==========================================" -ForegroundColor Cyan
Write-Host ""
Write-Host "データベースに接続するには、以下の手順でプロファイルを作成してください：" -ForegroundColor White
Write-Host ""
Write-Host "【手順1】パスワードをWindows Credential Managerに保存" -ForegroundColor Yellow
Write-Host @"
  # CredentialManagerモジュールをインストール（初回のみ）
  Install-Module -Name CredentialManager -Scope CurrentUser -Force

  # パスワードを保存
  New-StoredCredential -Target "sqlcl-YOUR_DB_NAME" ``
    -UserName "YOUR_USERNAME" ``
    -Password "YOUR_PASSWORD" ``
    -Type Generic -Persist LocalMachine
"@ -ForegroundColor Gray
Write-Host ""

Write-Host "【手順2】プロファイルファイルを作成" -ForegroundColor Yellow
Write-Host @"
  `$profileContent = @"
MODE=userpass
CONNECT=USERNAME
CONNECT_STRING=hostname:port/service_name
PASSWORD_COMMAND=(Get-StoredCredential -Target 'sqlcl-YOUR_DB_NAME').GetNetworkCredential().Password
"@

  `$profileContent | Out-File -FilePath "$ProfileDir\YOUR_PROFILE_NAME.env" -Encoding UTF8
"@ -ForegroundColor Gray
Write-Host ""

Write-Host "【手順3】接続テスト" -ForegroundColor Yellow
Write-Host @"
  sqlcl-run.ps1 -Profile YOUR_PROFILE_NAME ``
    -Sql "SELECT SYSDATE FROM DUAL" ``
    -Format json
"@ -ForegroundColor Gray
Write-Host ""
Write-Host "詳細は docs\sqlcl_windows_setup.md を参照してください。" -ForegroundColor White
Write-Host ""

# 8. Cursor custom command setup
Write-Host "8. Cursorカスタムコマンドのセットアップ（オプション）" -ForegroundColor White
Write-Host "==========================================" -ForegroundColor Cyan
Write-Host ""
Write-Host "Cursorでカスタムコマンドを使用する場合：" -ForegroundColor White
Write-Host ""
Write-Host "【手順1】プロジェクトディレクトリに.cursorフォルダを作成" -ForegroundColor Yellow
Write-Host "  mkdir C:\path\to\your\project\.cursor" -ForegroundColor Gray
Write-Host ""
Write-Host "【手順2】カスタムコマンド定義をコピー" -ForegroundColor Yellow
Write-Host "  copy .cursor\sqlcl_custom_command.md C:\path\to\your\project\.cursor\" -ForegroundColor Gray
Write-Host ""
Write-Host "詳細は docs\CURSOR_CUSTOM_COMMAND_SETUP.md を参照してください。" -ForegroundColor White
Write-Host ""

# 9. Completion message
Write-Host "==========================================" -ForegroundColor Cyan
Write-Host ""
Write-Success "インストールが完了しました！"
Write-Host ""
Write-Host "ドキュメント:" -ForegroundColor White
Write-Host "  - docs\sqlcl-run_README.md              : 使用方法の詳細" -ForegroundColor Gray
Write-Host "  - docs\sqlcl_windows_setup.md           : Windows セットアップガイド" -ForegroundColor Gray
Write-Host "  - docs\CURSOR_CUSTOM_COMMAND_SETUP.md   : Cursor連携ガイド" -ForegroundColor Gray
Write-Host ""
Write-Host "サンプルプロファイル:" -ForegroundColor White
Write-Host "  - profiles-example\example-windows.env  : プロファイル設定例" -ForegroundColor Gray
Write-Host ""
Write-Host "次回のPowerShellセッションから以下のコマンドが使用可能です：" -ForegroundColor White
Write-Host "  sqlcl-run -Profile mydb -Sql 'SELECT SYSDATE FROM DUAL' -Format json" -ForegroundColor Cyan
Write-Host ""
Write-Host "==========================================" -ForegroundColor Cyan
Write-Host ""
Write-Host "PowerShellを再起動してください。" -ForegroundColor Yellow
