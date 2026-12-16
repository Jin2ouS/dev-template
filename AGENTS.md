# MnTfree 공통 에이전트 지침 v1.0

## 1. 공통 작업 원칙

- 요청 링크, 목표, 완료 기준, 변경 범위, 예상 소요 시간과 의존성을 먼저 기록합니다.
- 기존 코드와 공통 모듈을 우선 재사용하고 필요한 범위만 수정합니다.
- 불필요한 기능 추가, 의존성 증가 및 과도한 리팩토링을 지양합니다.
- 주요 아키텍처 및 기술 스택 변경은 사전 승인을 받습니다.
- 코드와 관련 요구사항 및 설계 문서는 동일한 PR에서 갱신합니다.
- 구현, 독립 검수, 병합, 배포를 구분합니다.

## 2. 문서 참조 원칙 (Context Engineering)

- 작업 시작 시 요청 내용을 분석하여 작업 유형과 범위를 판단합니다.
- 공통 필수 문서를 먼저 확인하고 작업 유형에 해당하는 문서를 선택적으로 읽습니다.
- 여러 작업 유형에 해당하면 관련 문서를 함께 참조합니다.
- 작업 진행 중 새로운 영역의 변경이 필요하면 해당 문서를 추가로 읽은 후 작업합니다.
- 이미 확인한 문서는 변경사항이 없는 한 불필요하게 반복해서 읽지 않습니다.
- 관련 문서가 없거나 실제 구현과 불일치하면 확인 후 보고합니다.

### 2.1 공통 필수 문서

| 문서명 | 파일 경로 |
| --- | --- |
| 개발 가이드 | [docs/common/development-guide.md](docs/common/development-guide.md) |
| 프로젝트 요구사항 | [docs/project/requirements.md](docs/project/requirements.md) |

### 2.2 기술 선정 및 아키텍처 설계

| 문서명 | 파일 경로 |
| --- | --- |
| 기존 프로젝트 분석 | [docs/common/project-analysis.md](docs/common/project-analysis.md) |
| 기술 스택 | [docs/common/tech-stack.md](docs/common/tech-stack.md) |
| 아키텍처 표준 | [docs/common/architecture-guide.md](docs/common/architecture-guide.md) |
| 프로젝트 설계 | [docs/project/architecture.md](docs/project/architecture.md) |

### 2.3 API, 데이터베이스 및 보안

| 문서명 | 파일 경로 |
| --- | --- |
| API 명세 | [docs/project/api.md](docs/project/api.md) |
| 데이터베이스 설계 | [docs/project/database.md](docs/project/database.md) |
| 보안 및 인증 | [docs/common/security.md](docs/common/security.md) |

### 2.4 작업 유형별 프롬프트 (Prompt Engineering)

| 작업 유형 | 파일 경로 |
| --- | --- |
| 신규 프로젝트 | [prompts/new-project.md](prompts/new-project.md) |
| 기능 추가 | [prompts/feature-request.md](prompts/feature-request.md) |
| 버그 수정 | [prompts/bug-fix.md](prompts/bug-fix.md) |

### 2.5 테스트, 배포 및 운영

| 문서명 | 파일 경로 |
| --- | --- |
| 테스트 및 품질관리 | [docs/common/testing-guide.md](docs/common/testing-guide.md) |
| Git 작업 절차 | [docs/common/git-workflow.md](docs/common/git-workflow.md) |
| CI/CD | [docs/common/cicd.md](docs/common/cicd.md) |
| 운영 및 장애 대응 | [docs/common/operations.md](docs/common/operations.md) |

## 3. 검증 및 품질관리 (Harness Engineering)

### 3.1 기본 검증

작업 브랜치에서 구현하고 다음 기본 검증을 실행합니다.

| 검증 항목 | 실행 명령 |
| --- | --- |
| 템플릿 및 문서 검증 | `bash scripts/validate.sh` |
| 검증 프로그램 테스트 | `bash tests/test-validate.sh` |

프로젝트별 정적 검사, 빌드, 단위·통합·회귀 테스트는
기술 스택과 변경 범위에 따라 추가로 실행합니다.

### 3.2 검증 실패 처리

- 실패 원인을 분석하고 개발·테스트 환경에서 최대 3회 수정 후 재검증합니다.
- 테스트 통과를 목적으로 기존 검증 조건을 완화하거나 비활성화하지 않습니다.
- 재현된 결함은 회귀 테스트에 반영합니다.
- 해결되지 않은 오류는 원인, 시도한 조치 및 남은 문제를 보고합니다.

### 3.3 작업 완료 및 보고

- 웹 변경은 로그인 후 PC·모바일 환경에서 검수합니다.
- DB 변경은 기존 데이터 보존 및 무결성을 검증합니다.
- 실제 실행한 검증 결과와 미검증 항목 및 사유를 PR에 남깁니다.
- 운영 환경과 격리된 테스트 환경의 검증 증거를 구분합니다.

## 4. 보안 및 운영 보호

- 실제 시크릿, 인증정보, 계좌정보 및 내부 운영 경로를 Git·PR·로그에 남기지 않습니다.
- 운영 환경 및 기존 데이터에 영향을 주는 변경은 승인 범위를 준수합니다.
- 주문 검증은 승인된 격리 환경에서 실주문 전송을 차단한 상태로 수행합니다.
