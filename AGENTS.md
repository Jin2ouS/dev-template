# MnTfree 공통 에이전트 지침 v1.1

## 1. 공통 개발 원칙

### 1.1 작업 시작

- 요청 목적, 변경 범위, 완료 기준 및 의존성을 파악합니다.
- 작업 규모에 따라 예상 소요 시간과 주요 영향도를 공유합니다.
- 기존 구현 및 공통 모듈의 재사용 가능성을 우선 검토합니다.
- 주요 아키텍처 및 기술 스택 변경은 대안, 호환성,
  운영 비용을 검토하고 사전 승인을 받습니다.

### 1.2 개발 및 변경 관리

- 요청 범위 내에서 필요한 변경만 수행합니다.
- 불필요한 기능 추가, 의존성 증가 및 과도한 리팩토링을 지양합니다.
- 개인 및 소규모 서비스의 운영 비용과 관리 효율을 고려합니다.
- 기존 기능의 호환성과 저장 데이터의 보존을 우선합니다.
- 작업 브랜치에서 개발하고 구현, 독립 검수, 병합, 배포를 구분합니다.
- 코드 변경에 영향을 받는 요구사항, 설계, API 및 DB 문서를
  동일한 PR에서 현행화합니다.

## 2. 문서 참조 원칙 (Context Engineering)

- 본 파일을 공통 작업 지침으로 사용합니다.
- 작업 유형과 변경 범위에 해당하는 문서만 선택적으로 참조합니다.
- 여러 작업 유형에 해당하면 관련 문서를 함께 참조합니다.
- 작업 중 변경 범위가 확대되면 해당 문서를 추가로 확인합니다.
- 이미 확인한 문서는 변경사항이 없는 한 반복해서 읽지 않습니다.
- 문서와 실제 구현이 불일치하면 원인을 확인하고 보고합니다.

### 2.1 기술 선정 및 시스템 설계

| 문서명 | 파일 경로 |
| --- | --- |
| 기술 스택 및 아키텍처 표준 | [docs/common/tech-stack.md](docs/common/tech-stack.md) |
| 프로젝트 요구사항 | [docs/project/requirements.md](docs/project/requirements.md) |
| 프로젝트 아키텍처 | [docs/project/architecture.md](docs/project/architecture.md) |

### 2.2 API, 데이터베이스 및 보안

| 문서명 | 파일 경로 |
| --- | --- |
| API 명세 | [docs/project/api.md](docs/project/api.md) |
| 데이터베이스 설계 | [docs/project/database.md](docs/project/database.md) |
| 보안 및 인증 | [docs/common/security.md](docs/common/security.md) |

### 2.3 작업 유형별 프롬프트 (Prompt Engineering)

| 작업 유형 | 파일 경로 |
| --- | --- |
| 신규 프로젝트 | [prompts/new-project.md](prompts/new-project.md) |
| 기능 추가 | [prompts/feature-request.md](prompts/feature-request.md) |
| 버그 수정 | [prompts/bug-fix.md](prompts/bug-fix.md) |

### 2.4 테스트, 배포 및 운영

| 문서명 | 파일 경로 |
| --- | --- |
| 테스트 및 품질관리 | [docs/common/testing-guide.md](docs/common/testing-guide.md) |
| Git 작업 절차 | [docs/common/git-workflow.md](docs/common/git-workflow.md) |
| CI/CD | [docs/common/cicd.md](docs/common/cicd.md) |
| 운영 및 장애 대응 | [docs/common/operations.md](docs/common/operations.md) |

## 3. 검증 및 품질관리 (Harness Engineering)

### 3.1 기본 검증

코드 및 문서 변경 후 다음 기본 검증을 실행합니다.

| 검증 항목 | 실행 명령 |
| --- | --- |
| 템플릿 및 문서 검증 | `bash scripts/validate.sh` |
| 검증 프로그램 테스트 | `bash tests/test-validate.sh` |

프로젝트별 기술 스택과 변경 범위에 따라 추가 검증을 수행합니다.

- 코드 정적 검사, 타입 검사 및 빌드
- 단위 테스트, 통합 테스트 및 회귀 테스트
- 웹 UI 변경 시 PC 및 모바일 브라우저 동작 확인
- 인증 관련 화면은 로그인 후 사용자 권한별 동작 확인
- DB 변경 시 기존 데이터 보존 및 무결성 검증

### 3.2 검증 실패 처리

- 실패 원인을 분석하고 개발·테스트 환경에서 최대 3회
  수정 및 재검증을 수행합니다.
- 테스트 통과를 목적으로 검증 조건을 완화하거나
  테스트를 삭제·비활성화하지 않습니다.
- 재현된 결함은 회귀 테스트에 반영합니다.
- 해결되지 않은 오류는 원인, 시도한 조치 및 남은 문제를 보고합니다.

### 3.3 작업 완료 기준

- 요청사항 및 수락 기준 충족 여부 확인
- 관련 코드 및 설계 문서 현행화
- 변경사항에 대한 테스트 및 CI 결과 확인
- 최신 PR 커밋 기준 독립 검수 결과 확인
- 배포 영향 및 필요시 원복 방안 확인
- 실제 검증 결과와 미검증 항목 및 사유를 구분하여 보고

## 4. 보안 및 운영 보호

- 인증정보, API Key, 토큰, 개인정보 등 민감정보를
  Git, PR 및 로그에 남기지 않습니다.
- 개발, 테스트 및 운영 환경의 데이터와 접근 권한을 구분합니다.
- 테스트 과정에서 운영 데이터 및 외부 시스템에
  의도하지 않은 영향을 주지 않도록 합니다.
- 운영 환경 변경, 데이터 삭제 및 복구가 어려운 작업은
  승인 범위를 준수합니다.
- 서비스별 추가 보안 및 운영 정책은 해당 프로젝트에서 정의합니다.
