"""임시 로컬 Git 저장소에서 검증기의 성공과 실패를 확인합니다."""

import os
import shutil
import subprocess
from pathlib import Path
from tempfile import TemporaryDirectory

ROOT = Path(__file__).resolve().parents[1]
PATHS = (
    "README.md", "AGENTS.md", "CLAUDE.md", "GEMINI.md", "DEV-TEMPLATE-CHANGELOG.md",
    ".env.example", ".gitignore", ".gitattributes", ".github/pull_request_template.md",
    ".github/workflows/ci.yml", "docs/common", "docs/project", "prompts", "scripts", "tests",
)


def verify(project, expected_message=None):
    result = subprocess.run(
        ["bash", "scripts/validate.sh"], cwd=project, capture_output=True,
        text=True, encoding="utf-8", errors="replace",
        env={**os.environ, "LC_ALL": "C", "PYTHONUTF8": "1"},
    )
    output = result.stdout + result.stderr
    if expected_message is None:
        if result.returncode:
            raise AssertionError(output)
    elif result.returncode == 0 or expected_message not in output:
        raise AssertionError(f"예상한 검증 실패를 찾지 못했습니다: {expected_message}\n{output}")


def main():
    with TemporaryDirectory(prefix="mntfree-template-") as directory:
        project = Path(directory)
        for relative in PATHS:
            source = ROOT / relative
            target = project / relative
            target.parent.mkdir(parents=True, exist_ok=True)
            if source.is_dir():
                shutil.copytree(source, target)
            else:
                shutil.copyfile(source, target)

        subprocess.run(["git", "init", "-q", "-b", "main"], cwd=project, check=True)
        subprocess.run(["git", "-c", "core.autocrlf=false", "add", "."], cwd=project, check=True)
        verify(project)

        for name in ("docs/common/automatic-cd.md", "prompts/automatic-cd.md"):
            document = project / name
            content = document.read_bytes()
            missing = f"필수 파일이 없거나 비어 있습니다: {name}"
            document.unlink()
            verify(project, missing)
            document.write_bytes(b"")
            verify(project, missing)
            document.write_bytes(content + b"\n[fixture](missing-cd-guide.md)\n")
            verify(project, f"로컬 문서 링크 대상이 없습니다: {name} → missing-cd-guide.md")
            document.write_bytes(content)

        readme = project / "README.md"
        original = readme.read_bytes()
        readme.write_bytes(original + b"\n[fixture](missing-validation-target.md)\n")
        verify(project, "missing-validation-target.md")
        readme.write_bytes(original + b"\ntrailing space \n")
        verify(project, "trailing whitespace")
        readme.write_bytes(original + b"\n<<<<<<< fixture\n")
        verify(project, "leftover conflict marker")
        readme.write_bytes(original)

        (project / "docs/common/runner-environment.md").unlink()
        verify(project, "필수 파일이 없거나 비어 있습니다: docs/common/runner-environment.md")
        shutil.copyfile(
            ROOT / "docs/common/runner-environment.md",
            project / "docs/common/runner-environment.md",
        )
        verify(project)

        (project / "docs/project/api.md").unlink()
        verify(project, "docs/project/api.md")
        shutil.copyfile(ROOT / "docs/project/api.md", project / "docs/project/api.md")
        verify(project)

        (project / "docs/project/project-rules.md").unlink()
        verify(project, "docs/project/project-rules.md")
        shutil.copyfile(
            ROOT / "docs/project/project-rules.md",
            project / "docs/project/project-rules.md",
        )
        verify(project)

    print("임시 Git 저장소 초기화와 누락·링크·공백·충돌 표식 실패 감지를 확인했습니다.")


if __name__ == "__main__":
    main()