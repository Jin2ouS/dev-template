"""템플릿에 필요한 파일과 로컬 Markdown 참조를 검사합니다."""

import re
from pathlib import Path
from urllib.parse import unquote, urlsplit

COMMON = ("tech-stack", "security", "git-workflow",
          "testing-guide", "cicd", "operations", "ui-ux-guide", "runner-environment",
          "automatic-cd")
PROJECT = ("project-rules", "requirements", "architecture", "database", "api")
PROMPTS = ("new-project", "feature-request", "bug-fix", "automatic-cd")
REQUIRED = (
    "README.md", "AGENTS.md", "CLAUDE.md", "GEMINI.md", "DEV-TEMPLATE-CHANGELOG.md",
    ".env.example", ".gitignore", ".gitattributes", ".github/pull_request_template.md",
    ".github/workflows/ci.yml", "scripts/validate.sh", "scripts/validate_docs.py",
    "tests/test-validate.sh", "tests/test_validate.py",
    *(f"docs/common/{name}.md" for name in COMMON),
    *(f"docs/project/{name}.md" for name in PROJECT),
    *(f"prompts/{name}.md" for name in PROMPTS),
)
LINK = re.compile(r"\]\(\s*(?:<([^>]+)>|([^\s)]+))")
IMPORT = re.compile(r"^\s*@([^\s]+)\s*$", re.MULTILINE)
FENCE = re.compile(r"^ {0,3}(`{3,}|~{3,}).*$")


def markdown_body(content):
    marker = ""
    for line in content.splitlines():
        fence = FENCE.match(line)
        if marker:
            if fence and line.strip() == fence[1] and fence[1].startswith(marker):
                marker = ""
        elif fence:
            marker = fence[1]
        else:
            yield line


def local_targets(path, content):
    prose = "\n".join(markdown_body(content))
    for match in LINK.finditer(prose):
        destination = urlsplit(match[1] or match[2])
        if destination.path and not (destination.scheme or destination.netloc):
            yield unquote(destination.path)
    if path.name in {"CLAUDE.md", "GEMINI.md"}:
        yield from IMPORT.findall(prose)


def main():
    root = Path.cwd().resolve()
    problems = []
    for name in REQUIRED:
        path = root / name
        if not path.is_file() or path.stat().st_size == 0:
            problems.append(f"필수 파일이 없거나 비어 있습니다: {name}")
            continue
        if path.suffix != ".md":
            continue
        for target in local_targets(path, path.read_text(encoding="utf-8")):
            destination = (path.parent / target).resolve()
            if not destination.is_relative_to(root) or not destination.exists():
                problems.append(f"로컬 문서 링크 대상이 없습니다: {name} → {target}")
    for problem in problems:
        print(problem)
    return int(bool(problems))


if __name__ == "__main__":
    raise SystemExit(main())
