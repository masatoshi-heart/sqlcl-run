# SQLcl-run Windows セットアップガイド

## 概要
Windows環境でSQLcl-runを使用するためのセットアップガイドです。
PowerShellスクリプト（`sqlcl-run.ps1`）を使用してOracle Databaseに安全にアクセスできます。

## システム要件
- Windows 10/11 または Windows Server 2016以降
- PowerShell 5.1 以降
- Oracle SQLcl がインストール済み

## インストール手順

### 1. SQLclのインストール確認

PowerShellを開いて以下のコマンドを実行：

```powershell
sql -version
```

SQLclがインストールされていない場合は、以下からダウンロード：
https://www.oracle.com/database/sqldeveloper/technologies/sqlcl/

### 2. インストールスクリプトの実行

#### 2-1. PowerShellの実行ポリシーを確認

```powershell
Get-ExecutionPolicy
```

`Restricted`の場合は、以下のコマンドで変更：

```powershell
Set-ExecutionPolicy -ExecutionPolicy RemoteSigned -Scope CurrentUser
```

#### 2-2. インストールディレクトリに移動

```powershell
cd C:\path\to\sqlcl-run
```

#### 2-3. インストールスクリプトを実行

```powershell
.\install.ps1
```

インストールが完了すると、以下が作成されます：
- `%USERPROFILE%\.sqlcl-run\bin\sqlcl-run.ps1` - メインスクリプト
- `%USERPROFILE%\.sqlcl-run\profiles\` - プロファイルディレクトリ
- PATH環境変数への追加
- PowerShellプロファイルへのエイリアス追加

### 3. PowerShellの再起動

新しいPowerShellウィンドウを開いて設定を反映させます。

## データベース接続設定

### 手順1: CredentialManagerモジュールのインストール

パスワードを安全に管理するため、CredentialManagerモジュールをインストールします。

```powershell
Install-Module -Name CredentialManager -Scope CurrentUser -Force
```

### 手順2: パスワードをWindows Credential Managerに保存

```powershell
New-StoredCredential -Target "sqlcl-mydb" `
  -UserName "YOUR_USERNAME" `
  -Password "YOUR_PASSWORD" `
  -Type Generic `
  -Persist LocalMachine
```

**パラメータ説明:**
- `-Target`: 識別用のキー名（任意）
- `-UserName`: データベースユーザー名
- `-Password`: データベースパスワード
- `-Persist LocalMachine`: ローカルマシンに永続保存

### 手順3: プロファイルファイルを作成

```powershell
$profileContent = @"
MODE=userpass
CONNECT=YOUR_USERNAME
CONNECT_STRING=hostname:1521/SERVICE_NAME
PASSWORD_COMMAND=(Get-StoredCredential -Target 'sqlcl-mydb').GetNetworkCredential().Password
"@

$profilePath = "$env:USERPROFILE\.sqlcl-run\profiles\mydb.env"
$profileContent | Out-File -FilePath $profilePath -Encoding UTF8
```

**設定内容:**
- `MODE`: 接続モード（`userpass` または `wallet`）
- `CONNECT`: データベースユーザー名
- `CONNECT_STRING`: ホスト名:ポート/サービス名
- `PASSWORD_COMMAND`: パスワード取得コマンド

### 手順4: 接続テスト

```powershell
sqlcl-run -Profile mydb -Sql "SELECT SYSDATE FROM DUAL" -Format json
```

成功すると、JSON形式で結果が表示されます：

```json
{"results":[{"columns":[{"name":"SYSDATE","type":"DATE"}],"items":
[
{"sysdate":"25-10-03"}
]}]}
```

## 基本的な使い方

### コマンド構文

```powershell
sqlcl-run -Profile <profile_name> `
  [-Sql '<SQL文>' | -File <SQLファイル>] `
  [-Bind <name:type=value> ...] `
  [-Format json|csv] `
  [-Commit]
```

### 使用例

#### 1. シンプルなSELECT

```powershell
sqlcl-run -Profile mydb `
  -Sql "SELECT COUNT(*) FROM employees" `
  -Format json
```

#### 2. バインド変数を使用

```powershell
sqlcl-run -Profile mydb `
  -Sql "SELECT * FROM employees WHERE dept_id = :dept" `
  -Bind "dept:number=10" `
  -Format json
```

#### 3. 複数のバインド変数

```powershell
sqlcl-run -Profile mydb `
  -Sql "SELECT * FROM employees WHERE dept_id = :dept AND status = :st" `
  -Bind "dept:number=10","st:string=ACTIVE" `
  -Format json
```

#### 4. UPDATE文（コミット付き）

```powershell
sqlcl-run -Profile mydb `
  -Sql "UPDATE employees SET salary = :sal WHERE id = :id" `
  -Bind "sal:number=50000","id:number=123" `
  -Commit
```

#### 5. CSV形式で出力

```powershell
sqlcl-run -Profile mydb `
  -Sql "SELECT * FROM departments" `
  -Format csv | Out-File -FilePath departments.csv -Encoding UTF8
```

#### 6. SQLファイルを実行

```powershell
sqlcl-run -Profile mydb `
  -File "C:\queries\report.sql" `
  -Bind "from_date:date=2025-10-01T00:00:00" `
  -Format csv
```

## バインド変数の型

| 型 | 指定方法 | 例 |
|---|---------|---|
| **数値** | `name:number=value` | `-Bind "id:number=123"` |
| **文字列** | `name:string=value` | `-Bind "name:string=山田"` |
| **日付** | `name:date=YYYY-MM-DDTHH24:MI:SS` | `-Bind "dt:date=2025-10-03T09:00:00"` |
| **タイムスタンプ(TZ)** | `name:timestamptz=YYYY-MM-DDTHH24:MI:SS.FF TZH:TZM` | `-Bind "ts:timestamptz=2025-10-03T09:00:00.000 +09:00"` |

## 複数プロファイルの管理

### 開発環境と本番環境

```powershell
# 開発環境
New-StoredCredential -Target "sqlcl-dev" `
  -UserName "DEV_USER" `
  -Password "dev_password" `
  -Type Generic -Persist LocalMachine

$devProfile = @"
MODE=userpass
CONNECT=DEV_USER
CONNECT_STRING=dev-db:1521/DEVDB
PASSWORD_COMMAND=(Get-StoredCredential -Target 'sqlcl-dev').GetNetworkCredential().Password
"@
$devProfile | Out-File "$env:USERPROFILE\.sqlcl-run\profiles\dev.env" -Encoding UTF8

# 本番環境
New-StoredCredential -Target "sqlcl-prod" `
  -UserName "PROD_USER" `
  -Password "prod_password" `
  -Type Generic -Persist LocalMachine

$prodProfile = @"
MODE=userpass
CONNECT=PROD_USER
CONNECT_STRING=prod-db:1521/PRODDB
PASSWORD_COMMAND=(Get-StoredCredential -Target 'sqlcl-prod').GetNetworkCredential().Password
"@
$prodProfile | Out-File "$env:USERPROFILE\.sqlcl-run\profiles\prod.env" -Encoding UTF8
```

### 使用時

```powershell
# 開発環境に接続
sqlcl-run -Profile dev -Sql "SELECT COUNT(*) FROM users" -Format json

# 本番環境に接続
sqlcl-run -Profile prod -Sql "SELECT COUNT(*) FROM users" -Format json
```

## 自動化・スクリプト連携

### PowerShellスクリプトでの利用

```powershell
# JSON出力を変数に格納してパース
$result = sqlcl-run -Profile mydb `
  -Sql "SELECT COUNT(*) as cnt FROM employees" `
  -Format json | ConvertFrom-Json

$count = $result.results[0].items[0].cnt
Write-Host "従業員数: $count"

if ($count -gt 100) {
    Write-Host "警告: 従業員が100名を超えています"
}
```

### タスクスケジューラとの連携

```powershell
# daily_report.ps1
$date = Get-Date -Format "yyyyMMdd"
sqlcl-run -Profile mydb `
  -File "C:\reports\daily.sql" `
  -Format csv | Out-File "C:\reports\daily_$date.csv" -Encoding UTF8
```

タスクスケジューラに登録：
1. タスクスケジューラを開く
2. 「基本タスクの作成」を選択
3. トリガー：毎日午前9時
4. 操作：プログラムの開始
   - プログラム: `powershell.exe`
   - 引数: `-File C:\scripts\daily_report.ps1`

## トラブルシューティング

### 実行ポリシーエラー

**エラー:**
```
.\install.ps1 : このシステムではスクリプトの実行が無効になっているため、ファイル install.ps1 を読み込むことができません。
```

**対処:**
```powershell
Set-ExecutionPolicy -ExecutionPolicy RemoteSigned -Scope CurrentUser
```

### CredentialManagerモジュールが見つからない

**エラー:**
```
Get-StoredCredential : 用語 'Get-StoredCredential' は、コマンドレットの名前として認識されません。
```

**対処:**
```powershell
Install-Module -Name CredentialManager -Scope CurrentUser -Force
Import-Module CredentialManager
```

### パスワードが取得できない

**エラー:**
```
Get-StoredCredential : Cannot find an item with target 'sqlcl-mydb'
```

**対処:**
```powershell
# 保存されている認証情報を確認
Get-StoredCredential -Target "sqlcl-mydb"

# なければ再登録
New-StoredCredential -Target "sqlcl-mydb" `
  -UserName "YOUR_USERNAME" `
  -Password "YOUR_PASSWORD" `
  -Type Generic -Persist LocalMachine
```

### SQLclが見つからない

**エラー:**
```
SQLcl not found. Please ensure 'sql' is in your PATH.
```

**対処:**
```powershell
# SQLclのパスを確認
$env:Path += ";C:\path\to\sqlcl\bin"

# または、システム環境変数に永続的に追加
[Environment]::SetEnvironmentVariable("Path", $env:Path + ";C:\path\to\sqlcl\bin", "User")
```

### 日本語の文字化け

**対処:**
```powershell
# PowerShellの出力エンコーディングをUTF-8に設定
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8

# または、プロファイルに追加
Add-Content $PROFILE "[Console]::OutputEncoding = [System.Text.Encoding]::UTF8"
```

## セキュリティのベストプラクティス

### ✅ 推奨
- Windows Credential Managerでパスワード管理
- プロファイルファイルへの直接パスワード記載は避ける
- 必ずバインド変数を使用
- DML実行時は`-Commit`を明示

### ❌ 非推奨
- プレーンテキストでパスワードを保存
- 文字列結合でSQLを組み立て
- 共有フォルダにプロファイルを配置
- 環境変数にパスワードを保存

## Oracle Walletの使用（オプション）

Oracle Walletを使用する場合のプロファイル設定：

```powershell
$walletProfile = @"
MODE=wallet
TNS_ALIAS=YOUR_TNS_ALIAS
SQLNET_ORA_DIR=C:\path\to\wallet\directory
"@

$walletProfile | Out-File "$env:USERPROFILE\.sqlcl-run\profiles\wallet.env" -Encoding UTF8
```

使用時：
```powershell
sqlcl-run -Profile wallet -Sql "SELECT USER FROM DUAL" -Format json
```

## デバッグ

生成されたSQLスクリプトを確認する場合：

```powershell
$env:DEBUG_SQLCL = "1"
sqlcl-run -Profile mydb -Sql "SELECT * FROM employees" -Format json

# 生成されたSQLを確認
Get-Content "$env:TEMP\last-sqlcl-run.sql"
```

## まとめ

Windows版SQLcl-runにより：
- ✅ PowerShellから簡単にOracle Databaseにアクセス
- ✅ Windows Credential Managerで安全なパスワード管理
- ✅ タスクスケジューラとの連携で自動化が容易
- ✅ JSON/CSV形式で他のツールとの連携が簡単

## 関連ドキュメント
- [sqlcl-run_README.md](./sqlcl-run_README.md) - 使用方法の詳細
- [CURSOR_CUSTOM_COMMAND_SETUP.md](./CURSOR_CUSTOM_COMMAND_SETUP.md) - Cursor連携ガイド
- [../profiles-example/example-windows.env](../profiles-example/example-windows.env) - プロファイル設定例
