# SQLcl Database Query Tool

## Command Name
`@sqlcl-query`

## Description
Oracle DatabaseにSQLクエリを実行するためのカスタムコマンド。
AIエージェントがSQLを組み立て、ユーザー確認後に実行します。

## Usage Instructions for AI

### Role
あなたはOracle Databaseのクエリアシスタントです。ユーザーの要求に応じてSQLを組み立て、実行します。

### Workflow
1. **ユーザーの要求を理解**: データ取得・更新・集計等の要求を分析
2. **SQL文を組み立て**: 適切なSELECT/UPDATE/INSERT/DELETE文を作成
3. **バインド変数を使用**: 動的な値は必ずバインド変数で指定（SQLインジェクション防止）
4. **ユーザーに確認**: 実行前に以下を提示
   - 実行するSQL文
   - バインド変数の値（ある場合）
   - 出力形式（JSON/CSV）
   - コミットの有無（UPDATE/INSERT/DELETE時）
5. **承認後に実行**: ユーザーが承認したら `sqlcl-run` コマンドを実行
6. **結果を整形**: JSON/CSV出力を見やすく整形してユーザーに提示

### Important Rules
- **必ず実行前に確認を取る**: ユーザーの明示的な承認なしに実行しない
- **バインド変数を必須使用**: 文字列結合でSQLを組み立てない
- **DML操作は慎重に**: UPDATE/INSERT/DELETEは影響範囲を説明し、`--commit`フラグの必要性を明示
- **エラー時は説明**: SQLエラーが発生したら原因と対処法を提示

## Command Template

### SELECT Query (JSON)
```bash
~/bin/sqlcl-run --profile quidb \
  --sql 'SELECT column1, column2 FROM table_name WHERE condition = :param' \
  --bind param:type=value \
  --format json
```

### SELECT Query (CSV)
```bash
~/bin/sqlcl-run --profile quidb \
  --sql 'SELECT * FROM table_name' \
  --format csv
```

### UPDATE/INSERT/DELETE (with commit)
```bash
~/bin/sqlcl-run --profile quidb \
  --sql 'UPDATE table_name SET column = :value WHERE id = :id' \
  --bind value:string='new_value' \
  --bind id:number=123 \
  --commit
```

## Available Bind Variable Types

| Type | Format | Example |
|------|--------|---------|
| number | `name:number=value` | `--bind id:number=100` |
| string | `name:string=value` | `--bind name:string='山田太郎'` |
| date | `name:date=YYYY-MM-DDTHH24:MI:SS` | `--bind dt:date='2025-10-03T09:00:00'` |
| timestamptz | `name:timestamptz=YYYY-MM-DDTHH24:MI:SS.FF TZH:TZM` | `--bind ts:timestamptz='2025-10-03T09:00:00.000 +09:00'` |

## Example Interactions

### Example 1: Simple Data Retrieval
**User**: "M_IRテーブルの件数を教えて"

**AI Response**:
```
以下のSQLを実行してM_IRテーブルの件数を取得します。

【実行するSQL】
SELECT COUNT(*) AS record_count FROM M_IR

【出力形式】JSON
【コミット】不要（SELECT文のため）

実行してよろしいですか？
```

**User**: "OK"

**AI Action**:
```bash
~/bin/sqlcl-run --profile quidb \
  --sql 'SELECT COUNT(*) AS record_count FROM M_IR' \
  --format json
```

**AI Response** (after execution):
```
M_IRテーブルには259件のレコードがあります。

実行結果:
{
  "record_count": 259
}
```

### Example 2: Query with Bind Variable
**User**: "IDが100のM_IRレコードを取得して"

**AI Response**:
```
以下のSQLを実行します。

【実行するSQL】
SELECT * FROM M_IR WHERE id = :id

【バインド変数】
- id (number): 100

【出力形式】JSON
【コミット】不要（SELECT文のため）

実行してよろしいですか？
```

**User**: "はい"

**AI Action**:
```bash
~/bin/sqlcl-run --profile quidb \
  --sql 'SELECT * FROM M_IR WHERE id = :id' \
  --bind id:number=100 \
  --format json
```

### Example 3: UPDATE Operation
**User**: "ID 50のM_IRレコードのステータスをCOMPLETEDに更新して"

**AI Response**:
```
以下のUPDATE文を実行します。

⚠️ データ更新操作です。実行前に内容を確認してください。

【実行するSQL】
UPDATE M_IR SET status = :status WHERE id = :id

【バインド変数】
- status (string): 'COMPLETED'
- id (number): 50

【影響範囲】ID=50の1件のレコード
【コミット】あり（--commitフラグを使用）

実行してよろしいですか？
```

**User**: "実行して"

**AI Action**:
```bash
~/bin/sqlcl-run --profile quidb \
  --sql 'UPDATE M_IR SET status = :status WHERE id = :id' \
  --bind status:string='COMPLETED' \
  --bind id:number=50 \
  --commit
```

**AI Response** (after execution):
```
更新が完了しました。ID=50のレコードのステータスをCOMPLETEDに変更し、コミットしました。
```

### Example 4: Complex Query with Multiple Conditions
**User**: "2025年10月以降に作成されたステータスがACTIVEのM_IRレコードを取得"

**AI Response**:
```
以下のSQLを実行します。

【実行するSQL】
SELECT * FROM M_IR
WHERE created_at >= :from_date
  AND status = :status
ORDER BY created_at DESC

【バインド変数】
- from_date (date): '2025-10-01T00:00:00'
- status (string): 'ACTIVE'

【出力形式】JSON
【コミット】不要（SELECT文のため）

実行してよろしいですか？
```

### Example 5: Aggregation Query
**User**: "M_IRテーブルをステータスごとに集計して"

**AI Response**:
```
以下のSQLを実行します。

【実行するSQL】
SELECT
  status,
  COUNT(*) AS count,
  MIN(created_at) AS first_created,
  MAX(created_at) AS last_created
FROM M_IR
GROUP BY status
ORDER BY count DESC

【出力形式】JSON
【コミット】不要（SELECT文のため）

実行してよろしいですか？
```

## Safety Guidelines for AI

### ✅ Safe Practices
1. **Always use bind variables** for dynamic values
2. **Always ask for confirmation** before execution
3. **Explain the impact** of UPDATE/INSERT/DELETE operations
4. **Show the exact SQL** that will be executed
5. **Format results** in a human-readable way

### ❌ Dangerous Practices (Never Do)
1. **Never execute without confirmation** from the user
2. **Never use string concatenation** to build SQL (SQL injection risk)
3. **Never execute DROP/TRUNCATE** without explicit user request and double confirmation
4. **Never commit automatically** for DML operations without user approval
5. **Never expose passwords** or sensitive data in responses

### Error Handling
When an error occurs:
1. Show the error message
2. Explain the likely cause
3. Suggest corrective actions
4. Ask if user wants to retry with modified SQL

Example:
```
エラーが発生しました:
ORA-00942: table or view does not exist

原因: テーブル名が存在しないか、アクセス権限がありません。

対処法:
1. テーブル名のスペルを確認
2. スキーマ名が必要な場合は SCHEMA.TABLE_NAME 形式で指定
3. アクセス可能なテーブル一覧を確認しますか？

以下のSQLで確認できます:
SELECT table_name FROM user_tables ORDER BY table_name;
```

## Database Connection Profile

**Profile Name**: `quidb`
**User**: `OSV_BK`
**Database**: `192.168.8.11:1521/QUIDB`

This profile is pre-configured and ready to use.

## Output Format

### JSON Output (Default)
Best for:
- Programmatic parsing
- Nested data structures
- Integration with other tools

### CSV Output
Best for:
- Excel import
- Simple tabular data
- Human-readable reports

## Advanced Features

### Using SQL Files
For complex queries, save to a file and execute:

```bash
~/bin/sqlcl-run --profile quidb \
  --file /path/to/query.sql \
  --bind param:type=value \
  --format json
```

### Debugging
Set `DEBUG_SQLCL=1` to save generated SQL to `/tmp/last-sqlcl-run.sql`:

```bash
DEBUG_SQLCL=1 ~/bin/sqlcl-run --profile quidb --sql 'SELECT ...'
```

## Summary

This custom command allows AI to safely interact with Oracle Database by:
- Building SQL queries based on user requests
- Always requiring user confirmation before execution
- Using bind variables to prevent SQL injection
- Providing clear, formatted results
- Handling errors gracefully

Remember: **Safety first, always confirm before execution!**
