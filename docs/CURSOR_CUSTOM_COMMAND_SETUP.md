# Cursor カスタムコマンド設定ガイド - SQLcl Database Query Tool

## 概要
CursorのAIエージェントがOracle Databaseに安全にアクセスできるカスタムコマンド `@sqlcl-query` を作成しました。

## セットアップ手順

### 1. カスタムコマンドファイルの配置
カスタムコマンド定義ファイルは既に作成済みです：

```
.cursor/sqlcl_custom_command.md
```

これを、`.cursor/commands/sqlcl_custom_command.md` に配置してください。

### 2. Cursorでの使用方法

#### Step 1: Cursorを開く
このプロジェクトディレクトリをCursorで開きます。

#### Step 2: カスタムコマンドを参照
Cursorのチャット画面で、以下のように入力します：

```
/sqlcl_custom_command M_IRテーブルの件数を教えて
```

または、AIに自然言語で指示：

```
M_IRテーブルからIDが100以上のレコードを取得して
```

#### Step 3: AIの確認を待つ
AIは以下の情報を提示します：
- 実行するSQL文
- バインド変数（ある場合）
- 出力形式
- コミットの有無

#### Step 4: 承認して実行
内容を確認後、「OK」「実行して」等と返答するとクエリが実行されます。

## カスタムコマンドの特徴

### 🔒 安全性
- **実行前に必ず確認**: AIが勝手にSQLを実行しない
- **バインド変数必須**: SQLインジェクション防止
- **トランザクション制御**: UPDATE/DELETE時は明示的なコミット確認

### 🎯 使いやすさ
- **自然言語で指示**: SQLの詳細を知らなくても使える
- **結果を整形**: JSON/CSVを見やすく表示
- **エラー時のサポート**: 原因と対処法を提示

### 🚀 柔軟性
- **複雑なクエリに対応**: JOIN, サブクエリ, 集計関数等
- **複数バインド変数**: 動的な条件指定が可能
- **ファイル実行**: 長いSQLはファイルで管理

## 使用例

### 例1: シンプルなデータ取得
**あなた**:
```
/sqlcl_custom_command M_IRテーブルの全レコード数を教えて
```

**AI**:
```
以下のSQLを実行してM_IRテーブルの件数を取得します。

【実行するSQL】
SELECT COUNT(*) AS record_count FROM M_IR

【出力形式】JSON
【コミット】不要（SELECT文のため）

実行してよろしいですか？
```

**あなた**: `OK`

**AI**:
```
M_IRテーブルには259件のレコードがあります。

実行結果:
{
  "record_count": 259
}
```

---

### 例2: 条件付き検索
**あなた**:
```
M_IRテーブルからステータスがACTIVEのレコードを5件取得
```

**AI**:
```
以下のSQLを実行します。

【実行するSQL】
SELECT * FROM M_IR
WHERE status = :status
  AND ROWNUM <= :limit

【バインド変数】
- status (string): 'ACTIVE'
- limit (number): 5

【出力形式】JSON
【コミット】不要（SELECT文のため）

実行してよろしいですか？
```

**あなた**: `実行して`

**AI**: *(結果を整形して表示)*

---

### 例3: データ更新
**あなた**:
```
ID 50のM_IRレコードのステータスをCOMPLETEDに変更
```

**AI**:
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

**あなた**: `はい、実行`

**AI**:
```
更新が完了しました。ID=50のレコードのステータスをCOMPLETEDに変更し、コミットしました。
```

---

### 例4: 集計・グループ化
**あなた**:
```
M_IRテーブルをステータス別に集計して件数とCSV形式で出力
```

**AI**:
```
以下のSQLを実行します。

【実行するSQL】
SELECT
  status,
  COUNT(*) AS count
FROM M_IR
GROUP BY status
ORDER BY count DESC

【出力形式】CSV
【コミット】不要（SELECT文のため）

実行してよろしいですか？
```

**あなた**: `OK`

**AI**:
```
"STATUS","COUNT"
"ACTIVE",120
"PENDING",89
"COMPLETED",50
```

---

### 例5: 複雑な条件での検索
**あなた**:
```
2025年10月以降に作成されて、ステータスがACTIVEまたはPENDINGのレコードを新しい順に取得
```

**AI**:
```
以下のSQLを実行します。

【実行するSQL】
SELECT * FROM M_IR
WHERE created_at >= :from_date
  AND status IN (:status1, :status2)
ORDER BY created_at DESC

【バインド変数】
- from_date (date): '2025-10-01T00:00:00'
- status1 (string): 'ACTIVE'
- status2 (string): 'PENDING'

【出力形式】JSON
【コミット】不要（SELECT文のため）

実行してよろしいですか？
```

## トラブルシューティング

### カスタムコマンドが認識されない
**原因**: `.cursor/sqlcl_custom_command.md` が正しく配置されていない

**対処**:
```bash
ls -la .cursor/sqlcl_custom_command.md
# ファイルが存在することを確認
```

### 接続エラーが発生
**原因**: プロファイル設定またはデータベース接続の問題

**対処**:
```bash
# 直接接続テスト
~/bin/sqlcl-run --profile quidb --sql 'SELECT 1 FROM DUAL' --format json
```

### バインド変数のエラー
**原因**: 型指定が正しくない

**対処**: AIに型を明示的に指示
```
IDは数値型、名前は文字列型でバインドして
```

## セキュリティ注意事項

### ✅ 推奨される使い方
- SELECT文での情報取得
- バインド変数を使用した条件指定
- トランザクション影響範囲の確認

### ⚠️ 注意が必要な操作
- UPDATE/DELETE文（必ず影響範囲を確認）
- 大量データの更新（件数を事前確認）
- DDL操作（CREATE/DROP等）は慎重に

### ❌ 絶対にしないこと
- AIの確認なしに自動実行させる
- パスワードやシークレットをクエリに含める
- WHERE句なしのDELETE/UPDATE（全件削除/更新）

## カスタムコマンドファイルの編集

AIの振る舞いをカスタマイズしたい場合は、`.cursor/sqlcl_custom_command.md` を編集してください。

### 編集例: デフォルトの出力形式をCSVに変更
```markdown
【出力形式】CSV  ← JSONから変更
```

### 編集例: 追加の安全チェックを追加
```markdown
### Additional Safety Checks
- Always show row count before UPDATE/DELETE
- Require double confirmation for operations affecting >10 rows
```

## Cursorとの統合フロー

```
User Request
    ↓
@sqlcl-query (Cursor Custom Command)
    ↓
AI reads: .cursor/sqlcl_custom_command.md
    ↓
AI builds SQL with bind variables
    ↓
AI presents: SQL + binds + format + commit flag
    ↓
User confirms: "OK" / "実行"
    ↓
AI executes: ~/bin/sqlcl-run --profile quidb ...
    ↓
AI formats and presents results
```

## 応用例

### データ分析
```
過去1週間のM_IRテーブルの日別レコード作成数をグラフ用にCSVで取得
```

### レポート生成
```
ステータスごとの平均処理時間と最大値・最小値を計算して
```

### データ検証
```
M_IRテーブルで重複しているIDがあるかチェック
```

### データメンテナンス
```
30日以上前のステータスがCOMPLETEDのレコードをアーカイブテーブルに移動
```

## まとめ

このカスタムコマンドにより：
- **安全**: 実行前に必ず確認、バインド変数でインジェクション防止
- **簡単**: 自然言語で指示、SQLの詳細は不要
- **強力**: 複雑なクエリも対応、集計・結合・サブクエリ等

AIエージェントと協力して、効率的かつ安全にデータベース操作を行えます。

## 関連ドキュメント
- [sqlcl-run_README.md](./sqlcl-run_README.md) - sqlcl-runコマンドの詳細
- [sqlcl_userpass_execution_plan.md](./sqlcl_userpass_execution_plan.md) - セットアップガイド
- [.cursor/sqlcl_custom_command.md](./.cursor/sqlcl_custom_command.md) - カスタムコマンド定義
