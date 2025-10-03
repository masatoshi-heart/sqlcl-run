# SQLcl-run - Oracle Database Query Wrapper Tool

## 概要
`sqlcl-run` は、Oracle SQLclを非対話的に安全に実行するためのラッパースクリプトです。
1コマンドでデータベースへの接続→SQL実行→結果取得→切断を完結できます。

**クロスプラットフォーム対応**: macOS と Windows の両方で動作します。

## 主な特徴
- ✅ **セキュア**: パスワードはmacOS Keychain / Windows Credential Managerで管理
- ✅ **シンプル**: 1コマンドで完結、対話不要
- ✅ **安全**: バインド変数でSQLインジェクション防止
- ✅ **機械可読**: JSON/CSV形式で出力
- ✅ **自動化対応**: CI/CD、スクリプト連携が容易
- ✅ **Cursor連携**: AIエージェントからのデータベース操作
- ✅ **クロスプラットフォーム**: macOS (bash) / Windows (PowerShell)

## インストール

### プラットフォーム別ガイド

#### 📘 macOS / Linux ユーザー
→ [macOS インストール手順](#macos-インストール手順)

#### 📗 Windows ユーザー
→ [Windows インストール手順](#windows-インストール手順)

---

## macOS インストール手順

### 前提条件
- macOS または Linux
- Oracle SQLcl がインストール済み
- bash シェル

### インストール手順

1. **このディレクトリに移動**
   ```bash
   cd sqlcl-run
   ```

2. **インストールスクリプトを実行**
   ```bash
   ./install.sh
   ```

3. **PATHを設定**（install.shの指示に従う）
   ```bash
   # zshの場合
   echo 'export PATH="$HOME/bin:$PATH"' >> ~/.zshrc
   source ~/.zshrc

   # bashの場合
   echo 'export PATH="$HOME/bin:$PATH"' >> ~/.bash_profile
   source ~/.bash_profile
   ```

4. **データベース接続設定**

   #### 4-1. パスワードをKeychainに保存
   ```bash
   security add-generic-password \
     -a "$USER" \
     -s sqlcl-mydb \
     -w 'YOUR_DATABASE_PASSWORD'
   ```

   #### 4-2. プロファイルを作成
   ```bash
   cat > ~/.sqlcl-run/profiles/mydb.env << 'EOF'
   MODE=userpass
   CONNECT='USERNAME'
   CONNECT_STRING='hostname:1521/SERVICE_NAME'
   PASSWORD_COMMAND='security find-generic-password -s sqlcl-mydb -w'
   EOF

   chmod 600 ~/.sqlcl-run/profiles/mydb.env
   ```

   #### 4-3. 接続テスト
   ```bash
   sqlcl-run --profile mydb \
     --sql 'SELECT SYSDATE FROM DUAL' \
     --format json
   ```

---

## Windows インストール手順

### 前提条件
- Windows 10/11 または Windows Server 2016以降
- PowerShell 5.1 以降
- Oracle SQLcl がインストール済み

### インストール手順

1. **PowerShellの実行ポリシーを設定**
   ```powershell
   Set-ExecutionPolicy -ExecutionPolicy RemoteSigned -Scope CurrentUser
   ```

2. **このディレクトリに移動**
   ```powershell
   cd C:\path\to\sqlcl-run
   ```

3. **インストールスクリプトを実行**
   ```powershell
   .\install.ps1
   ```

4. **PowerShellを再起動**して設定を反映

5. **データベース接続設定**

   #### 5-1. CredentialManagerモジュールをインストール
   ```powershell
   Install-Module -Name CredentialManager -Scope CurrentUser -Force
   ```

   #### 5-2. パスワードをWindows Credential Managerに保存
   ```powershell
   New-StoredCredential -Target "sqlcl-mydb" `
     -UserName "YOUR_USERNAME" `
     -Password "YOUR_PASSWORD" `
     -Type Generic -Persist LocalMachine
   ```

   #### 5-3. プロファイルを作成
   ```powershell
   $profileContent = @"
   MODE=userpass
   CONNECT=YOUR_USERNAME
   CONNECT_STRING=hostname:1521/SERVICE_NAME
   PASSWORD_COMMAND=(Get-StoredCredential -Target 'sqlcl-mydb').GetNetworkCredential().Password
   "@

   $profileContent | Out-File "$env:USERPROFILE\.sqlcl-run\profiles\mydb.env" -Encoding UTF8
   ```

   #### 5-4. 接続テスト
   ```powershell
   sqlcl-run -Profile mydb -Sql "SELECT SYSDATE FROM DUAL" -Format json
   ```

**詳細なWindowsセットアップガイド**: [docs/sqlcl_windows_setup.md](docs/sqlcl_windows_setup.md)

---

## ディレクトリ構成

```
sqlcl-run/
├── README.md                    # このファイル
├── install.sh                   # インストールスクリプト (macOS/Linux)
├── install.ps1                  # インストールスクリプト (Windows)
├── bin/
│   ├── sqlcl-run               # メインスクリプト (bash)
│   └── sqlcl-run.ps1           # メインスクリプト (PowerShell)
├── docs/
│   ├── sqlcl-run_README.md                 # 詳細な使用方法
│   ├── sqlcl_userpass_execution_plan.md    # macOS セットアップガイド
│   ├── sqlcl_windows_setup.md              # Windows セットアップガイド
│   └── CURSOR_CUSTOM_COMMAND_SETUP.md      # Cursor連携ガイド
├── profiles-example/
│   ├── example.env             # プロファイル設定例 (macOS/Linux)
│   └── example-windows.env     # プロファイル設定例 (Windows)
└── .cursor/
    └── sqlcl_custom_command.md # Cursorカスタムコマンド定義
```

## 基本的な使い方

### macOS/Linux (bash)

#### コマンド構文
```bash
sqlcl-run --profile <profile_name> \
  [--sql '<SQL文>' | --file <SQLファイル>] \
  [--bind name:type=value ...] \
  [--format json|csv] \
  [--commit]
```

#### 使用例

##### 1. シンプルなSELECT
```bash
sqlcl-run --profile mydb \
  --sql 'SELECT COUNT(*) FROM employees' \
  --format json
```

### Windows (PowerShell)

#### コマンド構文
```powershell
sqlcl-run -Profile <profile_name> `
  [-Sql '<SQL文>' | -File <SQLファイル>] `
  [-Bind <name:type=value> ...] `
  [-Format json|csv] `
  [-Commit]
```

#### 使用例

##### 1. シンプルなSELECT
```powershell
sqlcl-run -Profile mydb `
  -Sql "SELECT COUNT(*) FROM employees" `
  -Format json
```

#### 2. バインド変数を使用
```bash
sqlcl-run --profile mydb \
  --sql 'SELECT * FROM employees WHERE dept_id = :dept' \
  --bind dept:number=10 \
  --format json
```

#### 3. UPDATE文（コミット付き）
```bash
sqlcl-run --profile mydb \
  --sql 'UPDATE employees SET salary = :sal WHERE id = :id' \
  --bind sal:number=50000 \
  --bind id:number=123 \
  --commit
```

#### 4. CSV形式で出力
```bash
sqlcl-run --profile mydb \
  --sql 'SELECT * FROM departments' \
  --format csv > departments.csv
```

## Cursor連携（オプション）

AIエージェントからデータベースを操作できるカスタムコマンドを提供しています。

### セットアップ

1. **プロジェクトに.cursorディレクトリを作成**
   ```bash
   mkdir -p /path/to/your/project/.cursor
   ```

2. **カスタムコマンド定義をコピー**
   ```bash
   cp .cursor/sqlcl_custom_command.md /path/to/your/project/.cursor/
   ```

3. **Cursorで使用**
   ```
   @sqlcl-query テーブルの件数を教えて
   ```

詳細は `docs/CURSOR_CUSTOM_COMMAND_SETUP.md` を参照してください。

## セキュリティ

### 推奨事項
- ✅ パスワードはmacOS Keychainで管理
- ✅ プロファイルファイルは600パーミッション
- ✅ 必ずバインド変数を使用
- ✅ DML実行時は`--commit`を明示

### 非推奨
- ❌ パスワードをコマンドラインに直接記述
- ❌ 文字列結合でSQLを組み立て
- ❌ プロファイルファイルを共有フォルダに配置

## トラブルシューティング

### SQLclが見つからない
```bash
# SQLclのインストール確認
which sql
sql -version

# パスが通っていない場合
export PATH="/path/to/sqlcl/bin:$PATH"
```

### 接続エラー
```bash
# Keychainからパスワードが取得できるか確認
security find-generic-password -s sqlcl-mydb -w

# プロファイル設定を確認
cat ~/.sqlcl-run/profiles/mydb.env
```

### パーミッションエラー
```bash
# ディレクトリとファイルのパーミッション修正
chmod 700 ~/.sqlcl-run ~/.sqlcl-run/profiles
chmod 600 ~/.sqlcl-run/profiles/*.env
chmod 700 ~/bin/sqlcl-run
```

## よくある質問（FAQ）

### Q1. 複数のデータベースに接続したい
A. プロファイルを複数作成してください。

```bash
# 開発環境
security add-generic-password -a "$USER" -s sqlcl-dev -w 'dev_password'
cat > ~/.sqlcl-run/profiles/dev.env << 'EOF'
MODE=userpass
CONNECT='DEV_USER'
CONNECT_STRING='dev-db:1521/DEVDB'
PASSWORD_COMMAND='security find-generic-password -s sqlcl-dev -w'
EOF

# 本番環境
security add-generic-password -a "$USER" -s sqlcl-prod -w 'prod_password'
cat > ~/.sqlcl-run/profiles/prod.env << 'EOF'
MODE=userpass
CONNECT='PROD_USER'
CONNECT_STRING='prod-db:1521/PRODDB'
PASSWORD_COMMAND='security find-generic-password -s sqlcl-prod -w'
EOF

# 使用時
sqlcl-run --profile dev --sql 'SELECT ...'
sqlcl-run --profile prod --sql 'SELECT ...'
```

### Q2. パスワードを変更したい
```bash
# 古いパスワードを削除
security delete-generic-password -s sqlcl-mydb

# 新しいパスワードを追加
security add-generic-password -a "$USER" -s sqlcl-mydb -w 'new_password'
```

### Q3. Oracle Walletを使用したい
プロファイルを以下のように設定してください：

```bash
cat > ~/.sqlcl-run/profiles/wallet.env << 'EOF'
MODE=wallet
TNS_ALIAS=YOUR_TNS_ALIAS
SQLNET_ORA_DIR=/path/to/wallet/directory
EOF
```

### Q4. CI/CDで使用したい
```bash
# GitHub Actions, Jenkins等での使用例
sqlcl-run --profile ci \
  --sql 'SELECT COUNT(*) FROM users' \
  --format json | jq '.results[0].items[0]'
```

## サポート

### ドキュメント
- **使用方法**: `docs/sqlcl-run_README.md`
- **セットアップガイド**: `docs/sqlcl_userpass_execution_plan.md`
- **Cursor連携**: `docs/CURSOR_CUSTOM_COMMAND_SETUP.md`

### 問題が発生した場合
1. `install.sh` を再実行
2. パーミッション設定を確認
3. SQLclが正しくインストールされているか確認
4. プロファイル設定を再確認

## ライセンス
このツールはチーム内での使用を目的としています。

## バージョン
- **Version**: 1.0.0
- **Last Updated**: 2025-10-03

---

## クイックスタート（まとめ）

```bash
# 1. インストール
cd sqlcl-run
./install.sh

# 2. PATHを設定
echo 'export PATH="$HOME/bin:$PATH"' >> ~/.zshrc
source ~/.zshrc

# 3. パスワード登録
security add-generic-password -a "$USER" -s sqlcl-mydb -w 'password'

# 4. プロファイル作成
cat > ~/.sqlcl-run/profiles/mydb.env << 'EOF'
MODE=userpass
CONNECT='USERNAME'
CONNECT_STRING='host:1521/SERVICE'
PASSWORD_COMMAND='security find-generic-password -s sqlcl-mydb -w'
EOF
chmod 600 ~/.sqlcl-run/profiles/mydb.env

# 5. テスト実行
sqlcl-run --profile mydb --sql 'SELECT SYSDATE FROM DUAL' --format json
```

これで準備完了です！
