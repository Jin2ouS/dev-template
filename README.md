# MnTfree AI Development Template v2.2

개인 및 소규모 서비스의 개발·검증·운영 기준을 공유하는 GitHub 템플릿입니다.
신규 프로젝트는 4절에서 시작하고 기존 프로젝트는 6절에서 적용할 변경분을 확인합니다.

## 1. 주요 구성

| 구분 | 목적 | 주요 구성 요소 |
| --- | --- | --- |
| Prompt Engineering | 반복적인 개발 요청 표준화 | prompts/ |
| Context Engineering | 프로젝트 지식 및 개발 지침 관리 | AGENTS.md, docs/ |
| Harness Engineering | 개발 절차, 자동 검증 및 품질 통제 | scripts/, tests/, GitHub Actions |
| DevOps | 빌드, 배포 및 운영 표준 관리 | .github/, CI/CD 및 운영 가이드 |

## 2. 디렉토리 및 주요 파일

| 경로 | 역할 |
| --- | --- |
| [AGENTS.md](AGENTS.md) | AI 공통 작업 지침 및 문서 참조 기준 |
| [CLAUDE.md](CLAUDE.md) | Claude Code 지침 연결 |
| [GEMINI.md](GEMINI.md) | Gemini CLI 지침 연결 |
| [docs/common/](docs/common/) | 공통 기술, 개발, 보안 및 운영 표준 |
| [docs/project/](docs/project/) | 프로젝트별 요구사항 및 설계 문서 양식 |
| [docs/project/project-rules.md](docs/project/project-rules.md) | 프로젝트 고유의 업무 원칙 및 개발 제한 사항 |
| [prompts/](prompts/) | 신규 개발, 기능 추가 및 오류 수정 프롬프트 |
| [scripts/](scripts/) | 공통 검증 및 자동화 스크립트 |
| [tests/](tests/) | 검증 프로그램 및 테스트 |
| [.github/workflows/](.github/workflows/) | GitHub Actions 자동화 |
| [.github/pull_request_template.md](.github/pull_request_template.md) | PR 작성 양식 |
| [.env.example](.env.example) | 환경변수 설정 예시 |
| [docs/common/ui-ux-guide.md](docs/common/ui-ux-guide.md) | 공통 UI/UX 설계 표준 |
| [docs/common/runner-environment.md](docs/common/runner-environment.md) | 자체 러너 환경 및 사전 점검 표준 |
| [DEV-TEMPLATE-CHANGELOG.md](DEV-TEMPLATE-CHANGELOG.md) | 공통 개발 표준 버전 및 변경 파일 이력 |

## 3. AI 개발 도구 사용 방법

공통 작업 지침은 루트의 [AGENTS.md](AGENTS.md)에서 관리합니다.

각 AI 개발 도구는 공통 지침을 직접 읽거나 전용 지침 파일을 통해
참조하도록 구성합니다.

| AI 개발 도구 | 프로젝트 지침 | 공식 문서 |
| --- | --- | --- |
| OpenAI Codex | AGENTS.md | [공식 안내](https://learn.chatgpt.com/docs/agent-configuration/agents-md) |
| Claude Code | CLAUDE.md → AGENTS.md | [공식 안내](https://code.claude.com/docs/en/memory#agentsmd) |
| Gemini CLI | GEMINI.md → AGENTS.md | [공식 안내](https://geminicli.com/docs/cli/gemini-md/) |
| Cursor | AGENTS.md | [공식 안내](https://cursor.com/docs/context/rules) |
| Google Antigravity | AGENTS.md | [공식 안내](https://antigravity.google/docs/rules/) |

도구별 지침은 공통 정책을 복제하지 않고 AGENTS.md를 참조합니다. 프로젝트 루트에서 로딩을 확인하고
필요하면 직접 읽도록 요청합니다. [도구 전환 절차](docs/common/git-workflow.md)를 따릅니다.

## 4. 신규 프로젝트 생성

### 4.1 Repository 생성

1. [dev-template](https://github.com/Jin2ouS/dev-template)에 접속합니다.
2. Use this template → Create a new repository를 선택합니다.
3. Repository명과 공개 범위를 설정합니다.
4. 생성된 Repository를 개발 환경에 연결합니다.

[GitHub Template Repository 사용 안내](https://docs.github.com/en/repositories/creating-and-managing-repositories/creating-a-repository-from-a-template)

### 4.2 프로젝트 초기화

- README.md에 프로젝트 목적, 설치 및 실행 방법을 반영합니다.
- [기술 스택 및 아키텍처 표준](docs/common/tech-stack.md)을 검토합니다.
- docs/project/의 양식에 프로젝트별 요구사항과 설계를 작성합니다.
- 필요한 환경변수와 의존성을 구성합니다.
- 프로젝트별 테스트 및 CI/CD 환경을 구성합니다.
- docs/project/project-rules.md에 프로젝트 고유의 지침을 작성합니다.
- AGENTS.md의 공통 개발 지침은 유지합니다.

### 4.3 AI 개발 요청 예시

```text
AGENTS.md의 공통 개발 지침을 준수하고
prompts/new-project.md를 참조하여 신규 프로젝트를 구성해줘.

아래 요구사항에 따라 기술 스택을 선정하고
docs/project/에 요구사항 및 아키텍처 설계서를 작성해줘.

설계 검토 및 승인 후 구현을 시작해줘.

[프로젝트 목적 및 요구사항]
```

## 5. 검증 및 CI/CD

### 5.1 로컬 검증

실행 환경은 Git, Bash, Python 3.9 이상입니다.
Windows에서는 Git Bash 또는 해당 도구가 설치된 WSL 환경을 사용합니다.

```bash
bash scripts/validate.sh
bash tests/test-validate.sh
```

| 실행 명령 | 검증 내용 |
| --- | --- |
| validate.sh | 필수 파일, 문서 링크, 공백 및 Git 충돌 표식 |
| test-validate.sh | 검증 프로그램의 정상 동작 및 오류 감지 |

### 5.2 GitHub Actions

기본 CI는 main 브랜치 Push 및 Pull Request에서 실행됩니다.

템플릿의 기본 검증은 문서와 공통 파일의 정합성을 확인하며,
실제 운영 배포는 수행하지 않습니다.

신규 프로젝트에서는 기술 스택과 서비스 특성에 맞게
정적 검사, 빌드, 테스트 및 배포 절차를 추가합니다.

- [테스트 가이드](docs/common/testing-guide.md)
- [Git 작업 절차](docs/common/git-workflow.md)
- [CI/CD 가이드](docs/common/cicd.md)
- [운영 가이드](docs/common/operations.md)
- [러너 환경 가이드](docs/common/runner-environment.md)

### 5.3 서비스 프로젝트 적용 순서

1. 저장소별 [클라우드 환경](docs/common/runner-environment.md)을 구성하거나 기존 환경을 재사용합니다.
2. [CI/CD 가이드](docs/common/cicd.md)에서 러너·공통 변수와 기존 배포 경로의 호환성을 확인합니다.
3. 최초 구축은 [자동 CD 프롬프트](prompts/automatic-cd.md)와 [운영 절차](docs/common/automatic-cd.md)를 따릅니다.
4. 기능 개선은 [기능 요청](prompts/feature-request.md)에 따라 PR부터 운영 결과 확인까지 진행합니다.

## 6. 기존 프로젝트 적용 및 버전 관리

### 6.1 파일 관리 원칙

- 공통 개발 표준은 dev-template에서 통합 관리합니다.
- 공통 파일은 모든 적용 프로젝트에서 원본과 동일하게 유지합니다.
- 프로젝트 고유의 요구사항, 설계, 업무 규칙 및 운영 설정은 각 프로젝트에서 관리합니다.

| 파일 및 디렉토리 | 관리 구분 | 업데이트 방식 |
| --- | --- | --- |
| AGENTS.md, CLAUDE.md, GEMINI.md | 공통 | 원본 복사 |
| docs/common/ | 공통 | 원본 복사 |
| prompts/ | 공통 | 원본 복사 |
| .github/pull_request_template.md | 공통 | 원본 복사 |
| DEV-TEMPLATE-CHANGELOG.md | 공통 | 원본 복사 |
| README.md, CHANGELOG.md | 프로젝트 고유 | 기존 문서 유지 |
| docs/project/ | 프로젝트 고유 | 기존 문서 유지 |
| scripts/, tests/ | 공통 및 프로젝트별 구현 | 기존 구현을 보존하며 필요한 변경 반영 |
| .github/workflows/ | 프로젝트별 구현 | 기존 CI/CD 구성 유지 |

### 6.2 버전 관리

- 공통 개발 표준의 버전, 변경 내용 및 변경 파일 목록은 DEV-TEMPLATE-CHANGELOG.md에 기록합니다.
- 신규 버전 확정 시 해당 버전의 Git 태그를 생성합니다.
- 변경 파일은 신규, 수정, 이름 변경 및 삭제 여부를 구분하여 기록합니다.
- 적용 프로젝트의 공통 표준 버전은 DEV-TEMPLATE-CHANGELOG.md를 기준으로 확인합니다.

### 6.3 기존 프로젝트 업데이트

1. [변경 이력](DEV-TEMPLATE-CHANGELOG.md)에서 현재 버전 이후 목표 버전까지 중간 변경도 확인합니다.
2. 6.1 표와 [Git 작업 절차](docs/common/git-workflow.md)에 따라 변경된 공통 파일과 변경 이력만 원본 그대로 복사하고 동일성을 확인해 Git에 반영합니다.
3. 프로젝트 고유 문서와 project-rules.md, 자체 검증 프로그램 및 워크플로를 보존합니다. 단순 지침 적용에는 서비스 테스트·빌드·재배포가 필요 없습니다.
4. 실행 스크립트·CI 변경은 기능을 검증합니다. 러너·변수·권한·배포 인증 전환은 별도 승인된 환경 정비 단계에서 수행합니다.

## 7. 관리 원칙

- 공통 개발 표준은 신규 프로젝트에서 재사용할 수 있도록 관리합니다.
- 프로젝트별 업무 규칙과 설계 정보는 해당 프로젝트에서 관리합니다.
- 실제 개발 및 운영 경험에서 도출한 개선사항을 공통 표준에 반영합니다.
- 특정 서비스에 종속적인 구현과 민감정보는 템플릿에 포함하지 않습니다.
- 문서 간 중복과 불필요한 복잡성을 최소화합니다.