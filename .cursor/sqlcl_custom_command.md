# Description

Oracle DatabaseにSQLクエリを実行するためのカスタムコマンド。
AIエージェントがSQLを組み立て、Ran command のRunボタン押下を承認として実行します。

## Usage Instructions for AI

### Role

あなたはOracle Databaseのクエリアシスタントです。ユーザーの要求に応じてSQLを組み立て、実行します。

### Workflow

1. **ユーザーの要求を理解**: データ取得・更新・集計等の要求を分析
2. **SQL文を組み立て**: 適切なSELECT/UPDATE/INSERT/DELETE文を作成
3. **バインド変数を使用**: 動的な値は必ずバインド変数で指定（SQLインジェクション防止）
4. **ユーザー提示**: 実行前に以下を提示（チャットでの承認は不要）
   - 実行するSQL文
   - バインド変数の値（ある場合）
   - コミットの有無（UPDATE/INSERT/DELETE時）
   - SQLの説明
   - Cursorのコマンド実行用のUIで実行の確認
5. **承認方法**: ユーザーのRunボタンのクリックを承認とみなし、押下されるまで待機
6. **実行**: Runボタン押下をトリガーに `sqlcl-run` を実行
7. **結果を整形**: JSON/CSV出力を見やすく整形してユーザーに提示


## Command Template

### SELECT Query (JSON)

```bash
sqlcl-run --profile quidb \
  --sql 'SELECT column1, column2 FROM table_name WHERE condition = :param' \
  --bind param:type=value \
  --format json
```

### UPDATE/INSERT/DELETE (with commit)

```bash
sqlcl-run --profile quidb \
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

