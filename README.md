# MnTfree AI 개발 템플릿 v1.0

개인·소규모 서비스를 위한 공통 개발 표준, AI 지침, 프로젝트 양식과 비배포 검증입니다. [공통 작업 지침](AGENTS.md)에서 작업별 문서로 이동하고 [변경 이력](CHANGELOG.md)에서 버전을 확인합니다.

## 신규 프로젝트 시작

1. [dev-template](https://github.com/Jin2ouS/dev-template)에서 **Use this template → Create a new repository**를 선택해 소유자·이름·공개 범위를 확인합니다. 기본 옵션은 기본 브랜치 파일을 복제하며 새 커밋 이력으로 시작합니다. [GitHub 템플릿 사용 안내](https://docs.github.com/en/repositories/creating-and-managing-repositories/creating-a-repository-from-a-template)
2. 새 저장소를 클론합니다. README에 서비스 목적, 담당자, 설치·실행·테스트 명령과 운영 문서 위치를 적습니다. [공통 지침](AGENTS.md)에 서비스 문서를 연결합니다.
3. [기술 선택 기준](docs/common/tech-stack.md)에 따라 필요한 기술을 고르고 [신규 프로젝트 프롬프트](prompts/new-project.md)로 요구사항과 설계를 작성합니다. 환경 설정이 필요하면 `.env.example`을 참고하고 자격 증명은 승인된 방식으로 주입합니다.
4. 작업 브랜치에서 아래 검증을 실행하고 서비스의 정적 검사, 테스트, 빌드를 CI에 추가합니다. 첫 PR은 [완료 기준](docs/common/development-guide.md)과 [Git 절차](docs/common/git-workflow.md)를 따릅니다.

## 검증

Git, Bash, Python 3.9 이상이 필요합니다. Windows에서는 Git Bash에서 실행합니다.

```bash
bash scripts/validate.sh
bash tests/test-validate.sh
```

기본 CI는 `main` push와 PR에서 같은 명령으로 필수 파일, 로컬 문서 링크, 공백·충돌 표식 및 실패 감지를 확인합니다. 템플릿의 러너 선택, 서비스 검증과 배포 후 확인은 [CI/CD 가이드](docs/common/cicd.md)를 따릅니다.

## 기존 프로젝트에 확대 적용

템플릿 변경은 자동 동기화되지 않습니다. 별도 승인 후 프로젝트마다 표준 버전과 도입 범위를 기록하고 PR을 엽니다. 기존 스택·러너·인증·운영 설정을 보존하면서 공통 규칙과 검증을 선별 도입합니다. 프로젝트 문서와 에이전트 지침은 기존 규약에 맞춰 병합하고 적용 및 보류 항목을 PR에 남깁니다.
