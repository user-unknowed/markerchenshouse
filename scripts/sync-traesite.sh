#!/bin/sh
# 把当前结账出的仓库内容发布到 Traesite 站点（FunctionWeb / nodejs20）。
# 必须在 Trae 运行时内执行：trae-deploy 的凭据由宿主注入，独立 CI 无法提供。
set -eu

SITE_ID="${TRAE_SITE_ID:-37l0wd9z3rg07eklrpf}"
SKILL_DIR="${TRAE_DEPLOY_SKILL_DIR:-/data/user/plugins/trae-remote-official/deployment/0.0.58/skills/deployment}"
REPO_DIR="${REPO_DIR:-$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)}"
APP_TAGS="${TRAE_APP_TAGS:-156,289,101}"

CLI="$SKILL_DIR/scripts/trae-deploy"
[ -x "$CLI" ] || { echo "找不到 trae-deploy: $CLI" >&2; exit 1; }

cd "$REPO_DIR"
SHA=$(git rev-parse --short HEAD)

TMP=$(mktemp -d "${TMPDIR:-/tmp}/traesite-src.XXXXXX")
trap 'rm -rf "$TMP"' EXIT INT TERM

mkdir -p "$TMP/public"
cp -R index.html post.html about.html admin.html 404.html css js data images "$TMP/public/"

node "$SKILL_DIR/scripts/prepare-static-function.mjs" --source-dir "$TMP" >"$TMP/prepare.json"
PREP=$(python3 -c "import json;print(json.load(open('$TMP/prepare.json'))['data']['source_dir'])")

sh "$CLI" deployments create \
  --site-id "$SITE_ID" \
  --title "同步仓库 main（$SHA）" \
  --description "源：GitHub 仓库 user-unknowed/markerchenshouse main 分支（$SHA）；部署范围：博客页面、data 数据与图片资源；用途：保持线上站点与仓库内容一致。" \
  --type function-web \
  --source-dir "$PREP" \
  --execution-config "$PREP/execution-config.json" \
  --app-tags "$APP_TAGS" >"$TMP/create.json"

DEP=$(python3 -c "import json;print(json.load(open('$TMP/create.json'))['data']['deployment_id'])")
echo "deployment: $DEP"
sh "$CLI" deployments wait --deployment-id "$DEP"
