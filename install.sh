#!/usr/bin/env bash
set -euo pipefail

echo "=========================================="
echo "  SQLcl-run インストールスクリプト"
echo "=========================================="
echo ""

# カラー定義
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m' # No Color

# エラーハンドリング
error_exit() {
  echo -e "${RED}エラー: $1${NC}" >&2
  exit 1
}

success() {
  echo -e "${GREEN}✓ $1${NC}"
}

warning() {
  echo -e "${YELLOW}⚠ $1${NC}"
}

# SQLclのチェック
echo "1. SQLclのインストール確認..."
if ! command -v sql &> /dev/null; then
  error_exit "SQLclがインストールされていません。先にSQLclをインストールしてください。"
fi
success "SQLcl が見つかりました: $(which sql)"
echo ""

# ~/bin ディレクトリの作成
echo "2. ~/bin ディレクトリの作成..."
mkdir -p ~/bin
chmod 700 ~/bin
success "~/bin ディレクトリを作成しました"
echo ""

# sqlcl-run スクリプトのコピー
echo "3. sqlcl-run スクリプトのインストール..."
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cp "${SCRIPT_DIR}/bin/sqlcl-run" ~/bin/sqlcl-run
chmod 700 ~/bin/sqlcl-run
success "sqlcl-run を ~/bin にコピーしました"
echo ""

# プロファイルディレクトリの作成
echo "4. プロファイルディレクトリの作成..."
mkdir -p ~/.sqlcl-run/profiles
chmod 700 ~/.sqlcl-run ~/.sqlcl-run/profiles
success "~/.sqlcl-run/profiles ディレクトリを作成しました"
echo ""

# PATHの確認
echo "5. PATH設定の確認..."
if [[ ":$PATH:" != *":$HOME/bin:"* ]]; then
  warning "~/bin がPATHに含まれていません"
  echo ""
  echo "以下のコマンドを実行して、シェル設定ファイルに追加してください："
  echo ""
  if [ -f ~/.zshrc ]; then
    echo "  echo 'export PATH=\"\$HOME/bin:\$PATH\"' >> ~/.zshrc"
    echo "  source ~/.zshrc"
  elif [ -f ~/.bash_profile ]; then
    echo "  echo 'export PATH=\"\$HOME/bin:\$PATH\"' >> ~/.bash_profile"
    echo "  source ~/.bash_profile"
  else
    echo "  echo 'export PATH=\"\$HOME/bin:\$PATH\"' >> ~/.profile"
    echo "  source ~/.profile"
  fi
  echo ""
else
  success "~/bin は既にPATHに含まれています"
fi
echo ""

# 接続設定のガイド
echo "6. 次のステップ: データベース接続設定"
echo "=========================================="
echo ""
echo "データベースに接続するには、以下の手順でプロファイルを作成してください："
echo ""
echo "【手順1】パスワードをmacOS Keychainに保存"
echo "  security add-generic-password \\"
echo "    -a \"\$USER\" \\"
echo "    -s sqlcl-YOUR_DB_NAME \\"
echo "    -w 'YOUR_PASSWORD'"
echo ""
echo "【手順2】プロファイルファイルを作成"
echo "  cat > ~/.sqlcl-run/profiles/YOUR_PROFILE_NAME.env << 'EOF'"
echo "  MODE=userpass"
echo "  CONNECT='USERNAME'"
echo "  CONNECT_STRING='hostname:port/service_name'"
echo "  PASSWORD_COMMAND='security find-generic-password -s sqlcl-YOUR_DB_NAME -w'"
echo "  EOF"
echo ""
echo "【手順3】パーミッション設定"
echo "  chmod 600 ~/.sqlcl-run/profiles/YOUR_PROFILE_NAME.env"
echo ""
echo "【手順4】接続テスト"
echo "  ~/bin/sqlcl-run --profile YOUR_PROFILE_NAME \\"
echo "    --sql 'SELECT SYSDATE FROM DUAL' \\"
echo "    --format json"
echo ""
echo "詳細は docs/sqlcl_userpass_execution_plan.md を参照してください。"
echo ""

# Cursorカスタムコマンドの案内
echo "7. Cursorカスタムコマンドのセットアップ（オプション）"
echo "=========================================="
echo ""
echo "Cursorでカスタムコマンドを使用する場合："
echo ""
echo "【手順1】プロジェクトディレクトリに.cursorフォルダを作成"
echo "  mkdir -p /path/to/your/project/.cursor"
echo ""
echo "【手順2】カスタムコマンド定義をコピー"
echo "  cp ${SCRIPT_DIR}/.cursor/sqlcl_custom_command.md /path/to/your/project/.cursor/"
echo ""
echo "詳細は docs/CURSOR_CUSTOM_COMMAND_SETUP.md を参照してください。"
echo ""

# 完了メッセージ
echo "=========================================="
echo ""
success "インストールが完了しました！"
echo ""
echo "ドキュメント:"
echo "  - docs/sqlcl-run_README.md              : 使用方法の詳細"
echo "  - docs/sqlcl_userpass_execution_plan.md : セットアップガイド"
echo "  - docs/CURSOR_CUSTOM_COMMAND_SETUP.md   : Cursor連携ガイド"
echo ""
echo "サンプルプロファイル:"
echo "  - profiles-example/example.env          : プロファイル設定例"
echo ""
echo "=========================================="
