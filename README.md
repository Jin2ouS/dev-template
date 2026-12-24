# MnTfree AI Development Template v2.1

MnTfree 개인 및 소규모 서비스 개발을 위한 공통 개발 표준과
AI 기반 개발 환경을 제공하는 GitHub Template Repository입니다.

신규 프로젝트의 초기 구성과 기존 프로젝트의 개발 표준화를 지원하며,
개발 생산성, 일관성, 품질 및 유지보수성 향상을 목적으로 합니다.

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

프로젝트 루트에서 작업을 시작하고 공통 지침의 로딩 여부를 확인합니다.
도구 및 버전에 따라 자동 로딩되지 않으면 AGENTS.md를 직접 읽도록 요청합니다.

AI는 작업 범위에 따라 필요한 문서와 프롬프트를 선택적으로 참조합니다.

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

Codex Cloud 개발 → PR → 공식 CI → main 병합 → 검증 이미지 GHCR 게시 →
GitHub Hosted CD → 운영 VM 배포 → 운영 상태 확인

1. 저장소별 [Cloud 환경](docs/common/runner-environment.md)을 Install Script와 Start Skill로
   구성하고 새 작업에서 재사용을 확인합니다. 로컬 자원과 VM 최초 설정에는 Codex PC를 활용합니다.
2. 서비스 CI는 Hosted를 기본으로 하고 신뢰된 작업에 한해 승인된 자체 러너를 선택합니다.
   이 템플릿 자체는 공개 저장소로서 Hosted CI만 사용합니다.
3. [자동 CD 프롬프트](prompts/automatic-cd.md)와 [구축·운영 가이드](docs/common/automatic-cd.md)를
   함께 적용합니다. 읽기 전용 점검과 승인 후 활성화하고 다음 기능 변경에서 실제 배포를 확인합니다.

서비스에 적용할 때 [공통 변수 표](docs/common/cicd.md)에 따라 `CI_RUNNER`와
`CD_ENABLED`(신규 기본값 `false`)를 구분합니다. 기존 변수와 수동 경로는 호환성을
확인한 뒤 단계적으로 전환합니다. 후보 게시만으로 제품 게시나 운영 배포가 완료되지는 않습니다.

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

1. 현재 프로젝트에 적용된 공통 개발 표준 버전을 확인합니다.
2. DEV-TEMPLATE-CHANGELOG.md에서 대상 버전까지의 변경 파일을 확인합니다.
3. 변경된 공통 파일만 원본 그대로 복사합니다.
4. 프로젝트별 구현 및 특화 지침을 보존합니다.
5. 원본과 적용 파일의 동일성을 확인합니다.
6. DEV-TEMPLATE-CHANGELOG.md를 복사하고 Git에 반영합니다.

- 공통 파일을 임의로 수정, 요약 또는 재작성하지 않습니다.
- 단순 공통 지침 업데이트는 서비스 테스트, 빌드 및 재배포를 수행하지 않습니다.
- 프로젝트 자체 검증 프로그램이나 CI/CD 구현은 일괄 덮어쓰지 않습니다.
- 러너 환경 및 GitHub Variables·권한·배포 인증의 실제 전환은 공통 표준 개정 이후 승인된 환경 정비 단계에서 수행합니다.
- 실행 스크립트나 CI 변경은 기능 검증을 수행하되 문서 전용 변경으로 운영 배포를 실행하지 않습니다.
- 기존 프로젝트의 project-rules.md는 덮어쓰지 않습니다.
- 여러 버전을 건너뛰어 업데이트할 경우 중간 버전의 변경 파일을 포함합니다.
- 프로젝트 고유의 README.md 및 CHANGELOG.md는 유지합니다.

## 7. 관리 원칙

- 공통 개발 표준은 신규 프로젝트에서 재사용할 수 있도록 관리합니다.
- 프로젝트별 업무 규칙과 설계 정보는 해당 프로젝트에서 관리합니다.
- 실제 개발 및 운영 경험에서 도출한 개선사항을 공통 표준에 반영합니다.
- 특정 서비스에 종속적인 구현과 민감정보는 템플릿에 포함하지 않습니다.
- 문서 간 중복과 불필요한 복잡성을 최소화합니다.