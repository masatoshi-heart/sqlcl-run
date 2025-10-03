# SQLcl ユーザー・パスワード接続の実行計画

## 概要
Oracle Walletを使用せず、ユーザー名・パスワード・接続情報を指定してSQLclで接続する実行計画です。
macOS Keychainを使用してパスワードを安全に管理します。

## 前提条件
- SQLclがインストール済み（`sql`コマンドが利用可能）
- macOS環境（Keychainを使用）
- Oracleデータベースが稼働中（ローカルまたはリモート）

## 実行ステップ

### Step 1: 接続情報の確認
以下の情報を事前に確認してください：

- **ユーザー名**: 例: `APP`, `SYSTEM`, `ADMIN`
- **ホスト**: 例: `localhost`, `192.168.1.100`
- **ポート**: 例: `1521`
- **サービス名/SID**: 例: `XEPDB1`, `ORCL`, `FREE`
- **パスワード**: データベースユーザーのパスワード

接続文字列の形式:
```
ユーザー名@//ホスト:ポート/サービス名
例: APP@//localhost:1521/XEPDB1
```

### Step 2: macOS Keychainへのパスワード保存
セキュリティのため、パスワードをmacOS Keychainに保存します。

```bash
# サービス名を「sqlcl-local」として保存する例
security add-generic-password \
  -a "$USER" \
  -s sqlcl-local \
  -w 'YourDatabasePassword'
```

**パラメータ説明:**
- `-a`: アカウント名（通常は現在のユーザー）
- `-s`: サービス名（識別用のキー名、任意）
- `-w`: パスワード（実際のDBパスワード）

**確認:**
```bash
# パスワードが正しく保存されているか確認
security find-generic-password -s sqlcl-local -w
```

### Step 3: プロファイル設定ファイルの作成
`~/.sqlcl-run/profiles/` ディレクトリにプロファイル設定を作成します。

```bash
# ディレクトリ作成
mkdir -p ~/.sqlcl-run/profiles
chmod 700 ~/.sqlcl-run/profiles

# プロファイルファイル作成（例: local.env）
cat > ~/.sqlcl-run/profiles/local.env << 'EOF'
MODE=userpass
CONNECT='APP@//localhost:1521/XEPDB1'
PASSWORD_COMMAND='security find-generic-password -s sqlcl-local -w'
EOF

# ファイルのパーミッション設定（読み取り専用、所有者のみ）
chmod 600 ~/.sqlcl-run/profiles/local.env
```

**プロファイル設定内容:**
- `MODE=userpass`: ユーザー・パスワード認証モード
- `CONNECT`: 接続文字列（ユーザー名@//ホスト:ポート/サービス名）
- `PASSWORD_COMMAND`: パスワードを取得するコマンド

### Step 4: sqlcl-runスクリプトの配置
`cursor_sqlcl.md` の設計に基づいた `sqlcl-run` スクリプトを配置します。

```bash
# スクリプト配置先（例）
mkdir -p ~/bin

# スクリプトをコピー（実装済みの場合）
# または cursor_sqlcl.md の 232-332行目のスクリプトを ~/bin/sqlcl-run として保存

chmod 700 ~/bin/sqlcl-run

# PATHに追加（~/.zshrc または ~/.bash_profile に追記）
export PATH="$HOME/bin:$PATH"
```

### Step 5: 接続テスト
シンプルなSELECT文で接続をテストします。

```bash
# デュアルテーブルから現在日時を取得
sqlcl-run --profile local \
  --sql 'SELECT SYSDATE FROM DUAL' \
  --format json
```

**期待される出力:**
```json
[
  {
    "SYSDATE": "2025-10-03T13:45:30"
  }
]
```

**終了コード確認:**
```bash
echo $?
# 0 = 成功
# 非0 = エラー
```

### Step 6: バインド変数を使用したクエリ実行
安全なバインド変数を使用した実行例：

```bash
# 数値バインド
sqlcl-run --profile local \
  --sql 'SELECT * FROM employees WHERE department_id = :dept_id' \
  --bind dept_id:number=10 \
  --format json

# 文字列バインド
sqlcl-run --profile local \
  --sql 'SELECT * FROM employees WHERE last_name = :name' \
  --bind name:string='Smith' \
  --format csv

# 日付バインド
sqlcl-run --profile local \
  --sql 'SELECT * FROM orders WHERE order_date >= :from_date' \
  --bind from_date:date='2025-01-01T00:00:00' \
  --format json
```

### Step 7: DML実行とコミット
データ更新時は `--commit` オプションを明示的に指定します。

```bash
# UPDATE実行（コミット付き）
sqlcl-run --profile local \
  --sql 'UPDATE employees SET salary = salary * 1.05 WHERE employee_id = :emp_id' \
  --bind emp_id:number=100 \
  --commit

# INSERT実行（コミット付き）
sqlcl-run --profile local \
  --sql 'INSERT INTO audit_log (action, created_at) VALUES (:action, SYSTIMESTAMP)' \
  --bind action:string='test_insert' \
  --commit
```

**重要:** `--commit` を指定しない場合、デフォルトでロールバックされます。

### Step 8: SQLファイルの実行
複雑なSQLは別ファイルに記述して実行します。

```bash
# SQLファイル例: /tmp/report.sql
cat > /tmp/report.sql << 'EOF'
SELECT
  department_id,
  COUNT(*) as employee_count,
  AVG(salary) as avg_salary
FROM employees
WHERE hire_date >= :from_date
GROUP BY department_id
ORDER BY department_id;
EOF

# ファイルを指定して実行
sqlcl-run --profile local \
  --file /tmp/report.sql \
  --bind from_date:date='2024-01-01T00:00:00' \
  --format json
```

## エラーハンドリング

### 接続エラー
```bash
# エラー例: ORA-01017: invalid username/password
# 対処: Keychainのパスワードを確認
security find-generic-password -s sqlcl-local -w

# パスワード更新
security delete-generic-password -s sqlcl-local
security add-generic-password -a "$USER" -s sqlcl-local -w 'NewPassword'
```

### プロファイルエラー
```bash
# エラー例: Profile not found: ~/.sqlcl-run/profiles/local.env
# 対処: プロファイルファイルの存在確認
ls -la ~/.sqlcl-run/profiles/

# ファイルが存在しない場合は Step 3 を再実行
```

### SQLエラー
```bash
# エラー例: ORA-00942: table or view does not exist
# 対処: テーブル名やスキーマを確認
sqlcl-run --profile local \
  --sql 'SELECT table_name FROM user_tables' \
  --format csv
```

## セキュリティチェックリスト

- [ ] パスワードをKeychainに保存済み
- [ ] プロファイルファイルのパーミッションが600
- [ ] `~/.sqlcl-run/profiles/` のパーミッションが700
- [ ] `sqlcl-run` スクリプトのパーミッションが700
- [ ] パスワードをコマンド履歴に残していない
- [ ] SQLはバインド変数を使用（文字列結合を避ける）
- [ ] DML実行時は `--commit` を明示的に指定

## 複数プロファイルの管理

開発環境、本番環境など複数の接続先を管理する場合：

```bash
# 開発環境
cat > ~/.sqlcl-run/profiles/dev.env << 'EOF'
MODE=userpass
CONNECT='APP_DEV@//dev-db.example.com:1521/DEVDB'
PASSWORD_COMMAND='security find-generic-password -s sqlcl-dev -w'
EOF

# 本番環境（読み取り専用ユーザー推奨）
cat > ~/.sqlcl-run/profiles/prod.env << 'EOF'
MODE=userpass
CONNECT='APP_READONLY@//prod-db.example.com:1521/PRODDB'
PASSWORD_COMMAND='security find-generic-password -s sqlcl-prod -w'
EOF

# パーミッション設定
chmod 600 ~/.sqlcl-run/profiles/*.env
```

使用時:
```bash
# 開発環境に接続
sqlcl-run --profile dev --sql 'SELECT COUNT(*) FROM users' --format json

# 本番環境に接続
sqlcl-run --profile prod --sql 'SELECT COUNT(*) FROM users' --format json
```

## トラブルシューティング

### SQLclのパスが通っていない場合
```bash
# SQLclのインストール場所を確認
which sql

# 見つからない場合、環境変数を設定
export SQLCLI_BIN=/path/to/sqlcl/bin/sql

# または sqlcl-run 内で直接指定
# スクリプトの最終行付近: "${SQLCLI_BIN:=sql}" を実際のパスに変更
```

### Keychainアクセスエラー
```bash
# エラー: security: SecKeychainSearchCopyNext: The specified item could not be found in the keychain.
# 対処: パスワードが保存されているか確認
security find-generic-password -s sqlcl-local

# 存在しない場合は再登録
security add-generic-password -a "$USER" -s sqlcl-local -w 'YourPassword'
```

### タイムゾーン関連エラー
```bash
# タイムゾーン付きタイムスタンプを使用する場合
sqlcl-run --profile local \
  --sql 'SELECT * FROM events WHERE event_time >= :ts' \
  --bind ts:timestamptz='2025-10-03T09:00:00.000 +09:00' \
  --format json
```

## まとめ

この実行計画により、Oracle WalletなしでもセキュアにSQLclを使用できます。

**主な利点:**
- パスワードをコマンドラインに露出しない
- バインド変数でSQLインジェクションを防止
- JSON/CSV形式で結果を取得、パースが容易
- エラー時の終了コードで自動化に対応
- 複数環境をプロファイルで管理

**次のステップ:**
1. Step 1-4で環境をセットアップ
2. Step 5で接続テスト
3. Step 6-8で実際のクエリ実行
4. 必要に応じて複数プロファイルを設定
