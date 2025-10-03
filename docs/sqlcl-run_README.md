# sqlcl-run コマンド使用ガイド

## 概要
`sqlcl-run` は、Oracle SQLclを非対話的に実行するためのラッパースクリプトです。
1コマンドでデータベースへの接続→SQL実行→結果取得→切断を安全に行えます。

## 特徴
- **セキュア**: パスワードはmacOS Keychainで管理、コマンド履歴に残らない
- **シンプル**: 1コマンドで完結、対話的なプロンプト不要
- **安全**: バインド変数でSQLインジェクション防止
- **機械可読**: JSON/CSV形式で出力、パース・自動化が容易
- **エラーハンドリング**: 失敗時は非ゼロ終了コードを返却
- **トランザクション制御**: デフォルトはロールバック、明示的コミット可能

## インストール状況
- **スクリプト**: `~/bin/sqlcl-run`
- **プロファイル**: `~/.sqlcl-run/profiles/quidb.env`
- **パスワード**: macOS Keychain (サービス名: `sqlcl-quidb`)

## 基本的な使い方

### コマンド構文
```bash
sqlcl-run --profile <profile_name> \
  [--sql '<SQL文>' | --file <SQLファイルパス>] \
  [--bind name:type=value ...] \
  [--format json|csv] \
  [--commit]
```

### オプション
| オプション | 必須 | 説明 | デフォルト |
|-----------|------|------|-----------|
| `--profile` | ✓ | 接続プロファイル名 | - |
| `--sql` | * | 実行するSQL文（インライン） | - |
| `--file` | * | 実行するSQLファイルのパス | - |
| `--bind` | | バインド変数 (複数指定可) | - |
| `--format` | | 出力形式 (`json` or `csv`) | `json` |
| `--commit` | | 明示的にコミット | ロールバック |

\* `--sql` または `--file` のいずれかが必須

## 使用例

### 1. シンプルなSELECT（JSON形式）
```bash
~/bin/sqlcl-run --profile quidb \
  --sql 'SELECT SYSDATE FROM DUAL' \
  --format json
```

**出力:**
```json
{"results":[{"columns":[{"name":"SYSDATE","type":"DATE"}],"items":
[
{"sysdate":"25-10-03"}
]}]}
```

### 2. テーブルの行数を取得
```bash
~/bin/sqlcl-run --profile quidb \
  --sql 'SELECT COUNT(*) FROM M_IR' \
  --format json
```

**出力:**
```json
{"results":[{"columns":[{"name":"COUNT(*)","type":"NUMBER"}],"items":
[
{"count(*)":259}
]}]}
```

### 3. CSV形式で出力
```bash
~/bin/sqlcl-run --profile quidb \
  --sql 'SELECT SYSDATE, USER, 123 AS num FROM DUAL' \
  --format csv
```

**出力:**
```csv
"SYSDATE","USER","NUM"
25-10-03,"OSV_BK",123
```

### 4. バインド変数を使用（数値）
```bash
~/bin/sqlcl-run --profile quidb \
  --sql 'SELECT * FROM M_IR WHERE id = :id' \
  --bind id:number=100 \
  --format json
```

### 5. バインド変数を使用（文字列）
```bash
~/bin/sqlcl-run --profile quidb \
  --sql 'SELECT * FROM employees WHERE name = :name' \
  --bind name:string='田中太郎' \
  --format json
```

### 6. 複数のバインド変数
```bash
~/bin/sqlcl-run --profile quidb \
  --sql 'SELECT * FROM orders WHERE customer_id = :cid AND status = :st' \
  --bind cid:number=42 \
  --bind st:string='ACTIVE' \
  --format json
```

### 7. 日付バインド変数
```bash
~/bin/sqlcl-run --profile quidb \
  --sql 'SELECT * FROM logs WHERE created_at >= :from_date' \
  --bind from_date:date='2025-10-01T00:00:00' \
  --format json
```

### 8. UPDATE文の実行（コミット付き）
```bash
~/bin/sqlcl-run --profile quidb \
  --sql 'UPDATE M_IR SET status = :status WHERE id = :id' \
  --bind status:string='COMPLETED' \
  --bind id:number=123 \
  --commit
```

### 9. INSERT文の実行（コミット付き）
```bash
~/bin/sqlcl-run --profile quidb \
  --sql 'INSERT INTO audit_log (action, user_id) VALUES (:action, :uid)' \
  --bind action:string='LOGIN' \
  --bind uid:number=100 \
  --commit
```

### 10. SQLファイルを実行
```bash
# report.sql ファイルを作成
cat > /tmp/report.sql << 'EOF'
SELECT
  department,
  COUNT(*) as emp_count,
  AVG(salary) as avg_salary
FROM employees
WHERE hire_date >= :from_date
GROUP BY department
ORDER BY department;
EOF

# ファイルを指定して実行
~/bin/sqlcl-run --profile quidb \
  --file /tmp/report.sql \
  --bind from_date:date='2024-01-01T00:00:00' \
  --format csv
```

## バインド変数の型

| 型 | 指定方法 | 例 |
|---|---------|---|
| **数値** | `name:number=value` | `--bind id:number=123` |
| **文字列** | `name:string=value` | `--bind name:string='山田'` |
| **日付** | `name:date=YYYY-MM-DDTHH24:MI:SS` | `--bind dt:date='2025-10-03T09:00:00'` |
| **タイムスタンプ(TZ)** | `name:timestamptz=YYYY-MM-DDTHH24:MI:SS.FF TZH:TZM` | `--bind ts:timestamptz='2025-10-03T09:00:00.000 +09:00'` |

## プロファイル管理

### 現在のプロファイル: `quidb`
**場所:** `~/.sqlcl-run/profiles/quidb.env`

**内容:**
```bash
MODE=userpass
CONNECT='OSV_BK'
CONNECT_STRING='192.168.8.11:1521/QUIDB'
PASSWORD_COMMAND='security find-generic-password -s sqlcl-quidb -w'
```

### 新しいプロファイルの追加

#### 1. パスワードをKeychainに保存
```bash
security add-generic-password \
  -a "$USER" \
  -s sqlcl-newdb \
  -w 'YourPassword'
```

#### 2. プロファイルファイルを作成
```bash
cat > ~/.sqlcl-run/profiles/newdb.env << 'EOF'
MODE=userpass
CONNECT='USERNAME'
CONNECT_STRING='hostname:port/service_name'
PASSWORD_COMMAND='security find-generic-password -s sqlcl-newdb -w'
EOF

chmod 600 ~/.sqlcl-run/profiles/newdb.env
```

#### 3. 新しいプロファイルで接続
```bash
~/bin/sqlcl-run --profile newdb \
  --sql 'SELECT USER FROM DUAL' \
  --format json
```

## エラーハンドリング

### 終了コードの確認
```bash
~/bin/sqlcl-run --profile quidb \
  --sql 'SELECT * FROM non_existent_table' \
  --format json

echo "終了コード: $?"
# 非ゼロ = エラー発生
```

### よくあるエラーと対処法

#### 1. プロファイルが見つからない
```
Error: Profile not found: ~/.sqlcl-run/profiles/xxx.env
```
**対処:** プロファイルファイルが存在するか確認
```bash
ls -la ~/.sqlcl-run/profiles/
```

#### 2. パスワードが取得できない
```
Error: security: SecKeychainSearchCopyNext: The specified item could not be found
```
**対処:** Keychainにパスワードが登録されているか確認
```bash
security find-generic-password -s sqlcl-quidb -w
```

#### 3. テーブルが存在しない
```json
{"error":"ORA-00942: table or view does not exist"}
```
**対処:** テーブル名やスキーマを確認
```bash
~/bin/sqlcl-run --profile quidb \
  --sql 'SELECT table_name FROM user_tables' \
  --format csv
```

#### 4. 接続エラー
```
ORA-01017: invalid username/password
```
**対処:** パスワードを再設定
```bash
security delete-generic-password -s sqlcl-quidb
security add-generic-password -a "$USER" -s sqlcl-quidb -w 'CorrectPassword'
```

## 自動化・スクリプト連携

### シェルスクリプトでの利用
```bash
#!/bin/bash

# JSON出力を変数に格納
RESULT=$(~/bin/sqlcl-run --profile quidb \
  --sql 'SELECT COUNT(*) as cnt FROM M_IR' \
  --format json)

# jqでパース
COUNT=$(echo "$RESULT" | jq -r '.results[0].items[0].cnt')

echo "M_IRテーブルの行数: $COUNT"

if [ "$COUNT" -gt 250 ]; then
  echo "警告: データが250件を超えています"
fi
```

### CSVファイルとして保存
```bash
~/bin/sqlcl-run --profile quidb \
  --sql 'SELECT * FROM M_IR WHERE status = :st' \
  --bind st:string='ACTIVE' \
  --format csv > /tmp/active_items.csv
```

### 定期実行（cron）
```bash
# crontab -e で以下を追加
# 毎日午前9時にレポート生成
0 9 * * * ~/bin/sqlcl-run --profile quidb --file ~/reports/daily.sql --format csv > ~/reports/daily_$(date +\%Y\%m\%d).csv
```

## セキュリティのベストプラクティス

### ✅ 推奨
- パスワードはmacOS Keychainで管理
- プロファイルファイルは600パーミッション
- 必ずバインド変数を使用（SQLインジェクション防止）
- DML実行時は`--commit`を明示的に指定

### ❌ 非推奨
- パスワードをコマンドラインに直接記述
- 文字列結合でSQLを組み立て
- プロファイルファイルを共有フォルダに配置
- 本番環境で`SELECT *`を多用

## トラブルシューティング

### デバッグモード
環境変数 `DEBUG_SQLCL=1` を設定すると、生成されたSQLファイルが `/tmp/last-sqlcl-run.sql` に保存されます。

```bash
DEBUG_SQLCL=1 ~/bin/sqlcl-run --profile quidb \
  --sql 'SELECT * FROM M_IR' \
  --format json

# 生成されたSQLを確認
cat /tmp/last-sqlcl-run.sql
```

### SQLcl バージョン確認
```bash
sql -version
```

### プロファイル一覧
```bash
ls -la ~/.sqlcl-run/profiles/
```

### パスワード一覧（Keychain）
```bash
security find-generic-password -s sqlcl-quidb
```

## パフォーマンス Tips

### 大量データの取得
```bash
# ページング処理
~/bin/sqlcl-run --profile quidb \
  --sql 'SELECT * FROM large_table WHERE ROWNUM <= :limit OFFSET :offset' \
  --bind limit:number=1000 \
  --bind offset:number=0 \
  --format json
```

### インデックス活用
```bash
# WHERE句でインデックスカラムを使用
~/bin/sqlcl-run --profile quidb \
  --sql 'SELECT * FROM M_IR WHERE id = :id' \
  --bind id:number=123 \
  --format json
```

## まとめ

`sqlcl-run` を使用することで：
- 安全にOracleデータベースへアクセス
- シェルスクリプトや自動化ツールとの連携が容易
- JSON/CSV形式でデータを取得し、他のツールでパース可能
- バインド変数でSQLインジェクションを防止

## 関連ドキュメント
- [sqlcl_userpass_execution_plan.md](./sqlcl_userpass_execution_plan.md) - 詳細なセットアップガイド
- [cursor_sqlcl.md](./cursor_sqlcl.md) - 設計ドキュメント
