#!/usr/bin/env bash
set -euo pipefail

cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.."
if command -v python3 >/dev/null 2>&1 && python3 --version >/dev/null 2>&1; then
  python_cmd=python3
else
  python_cmd=python
fi
"$python_cmd" scripts/validate_docs.py

empty_tree="$(git hash-object -w -t tree --stdin </dev/null)"
git -c core.whitespace=blank-at-eol,blank-at-eof,space-before-tab diff --check "$empty_tree" -- \
  README.md AGENTS.md CLAUDE.md GEMINI.md DEV-TEMPLATE-CHANGELOG.md .env.example .gitignore \
  .gitattributes docs/common docs/project prompts scripts tests \
  .github/pull_request_template.md .github/workflows/ci.yml
printf '%s\n' '템플릿 파일, 문서 참조, 공백 및 충돌 표식을 확인했습니다.'
