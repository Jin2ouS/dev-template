# MnTfree Dev-Template 변경 이력

## v2.2

- 공통 표준과 검증 결과를 재사용하고 개발 도구를 전환하는 절차를 정리합니다. 지침의 중복 절 번호를 바로잡고 프롬프트와 PR 양식은 실행·결과 중심으로 줄입니다.
- 공통 변수와 기존 배포 경로를 보존하고 WSL 도구 공유, 목적별 인증 경계, Squash 병합과 이미지별 증적 재사용, GHCR 저장소 필드 검증을 구체화합니다.
- CD 단계별 장애 판단, VM 자원·재기동 복구, SQLite 접근·정상 백업 보존, 금융 기능과 검증의 경계를 담당 가이드에 모읍니다.

### 수정 파일

- 공통 지침·양식: `AGENTS.md`, `.github/pull_request_template.md`, `DEV-TEMPLATE-CHANGELOG.md`
- `docs/common/`: `cicd.md`, `automatic-cd.md`, `runner-environment.md`, `security.md`, `operations.md`, `testing-guide.md`, `git-workflow.md`
- `prompts/`: `new-project.md`, `feature-request.md`, `bug-fix.md`, `automatic-cd.md`
- 템플릿 전용: `README.md` (적용 프로젝트의 README는 유지)

## v2.1

### 개발환경 및 자동 CD

- 개발환경 반복 구성과 배포 단계별 확인 누락을 줄이기 위해 저장소별 Cloud 재사용, PC 관리 역할 및 기능 중심 검증 기준을 추가합니다.
- [자동 CD 가이드](docs/common/automatic-cd.md)와 [작업 프롬프트](prompts/automatic-cd.md)를 추가하고 필수 경로와 링크 검증에 포함합니다.
- CI와 운영 권한을 분리하기 위해 동일 러너 선택 원칙을 서비스 CI 선택과 Hosted CD 기본 정책으로 변경합니다. 공개 저장소·비신뢰 fork는 Hosted에서만 검증합니다.
- 계정별 과금 차이를 반영해 고정 예산 예시와 일률적인 전환 순서 대신 실제 사용량과 승인 예산으로 판단합니다. 추가 비용 승인 조건은 유지합니다.
- 검증 이미지 재사용·Artifact 실패 복구, 인증별 최소 권한, 운영 사전 조사, SQLite 온라인 백업, Spot VM 복구와 금융 워커 안전 조건을 구체화합니다.
- 작업 프롬프트와 PR 양식에 실제 배포·운영 기능 확인 및 미검증 항목을 구분합니다.

기존 서비스의 승인 상태와 안전한 수동 경로를 보존하기 위해 공통 Repository Variables와
호환 절차를 추가합니다. 후보·제품 승격과 운영 전환을 분리하고 Artifact 없이도 동일 실행 시도의
공식 로그로 게시를 확인하도록 CLI 호환성과 API 페이지 누락 검증을 보완합니다.

### v2.0 이후 반영사항

- dev-template 자체 CI를 GitHub Hosted Runner(`ubuntu-latest`)로 전환하고 기존 필수 체크 및 Docker 격리·정리 검증을 유지합니다. `tests/test-runner.sh`와 `tests/test-runner-regressions.sh`로 확인합니다.

- 신규 자체 러너 이름을 `<project>-runner-<device>`, 장비별 라벨을
  `<project>-ci-<device>`로 정의합니다. Repository Variable은
  `CI_RUNNER`이며 `hosted`, `n100`, `hp`를 지원합니다.
  정상 동작하는 기존 등록 이름은 보존합니다.

- 공통 러너 스크립트 `scripts/runner-preflight.sh`, `scripts/runner-setup.sh`,
  `scripts/runner-cleanup.sh`를 추가합니다. 프로젝트별 고정 버전과 기존
  인증 경로를 유지하며 필요한 스크립트와 러너 가이드를 함께 적용합니다.
- `docs/common/runner-environment.md`에 호출 계약과 실행별 Compose 자원
  소유 기준을 추가합니다. 템플릿의 CI와 스모크 테스트는 개별 서비스
  워크플로에 맞춰 별도로 적용합니다.

## v2.0 (2026-12-23)

### 주요 변경사항

- v1.5의 개발 원칙과 공통 기술 스택을 유지하고 기술 전환 시 UI·기능·API·데이터·운영 상태의 동등성 확인을 강화합니다.
- AI 작업의 사전 점검, 승인 범위 내 자율 수행, 기존 권한 재사용 및 반복 승인 방지 기준을 구체화합니다.
- 변경 위험도별 필수 CI, 검증 결과와 이미지 재사용, 영향받은 컨테이너만 빌드하는 기준을 강화합니다.
- GitHub Free 우선 및 추가 과금 별도 승인 원칙, Hosted/N100/HP 러너 선택과 Variables·라벨의 공통 기준을 정의합니다.
- 필수 도구·라이브러리, 브라우저 기동, 실행 격리 및 자원 정리 등 자체 러너 환경 표준을 신설합니다.
- Private GHCR의 최초 게시·권한 확인, 고정 이미지 다이제스트, Artifact 최소화 및 신뢰 가능한 증적 복구·전달 기준을 보완합니다.
- CI/CD의 단계별 최소 권한, 기존 인증 경로 우선 활용, 임시 자격 폐기 및 승인 통제를 명확화합니다.
- 배포·원복 시 기존 데이터, 워커 활성 상태와 처리·평가 상태를 보존하고 외부 부작용을 차단합니다.
- 원복 대상 검증 완료 후 워커 기동, 변경 이미지의 승인·증적 대조 및 압축 증적의 안전한 처리 기준을 추가합니다.
- 데이터 재수집 실패 시 기존 유효값 보존, 거래일 경계 확인, 설정·인증 공급 안정성 및 실제 운영 사후 검증을 강화합니다.
- 표준 프롬프트와 PR 양식을 보완하고 러너 환경 가이드를 필수 문서 검증 및 회귀 테스트에 포함합니다.

### 변경 파일

| 파일 | 변경 유형 | 기존 프로젝트 적용 방식 |
| --- | --- | --- |
| AGENTS.md | 수정 | 원본 덮어쓰기 |
| docs/common/tech-stack.md | 수정 | 원본 덮어쓰기 |
| docs/common/cicd.md | 수정 | 원본 덮어쓰기 |
| docs/common/runner-environment.md | 신규 | 원본 복사 |
| docs/common/security.md | 수정 | 원본 덮어쓰기 |
| docs/common/operations.md | 수정 | 원본 덮어쓰기 |
| docs/common/testing-guide.md | 수정 | 원본 덮어쓰기 |
| docs/common/git-workflow.md | 수정 | 원본 덮어쓰기 |
| docs/common/ui-ux-guide.md | 수정 | 원본 덮어쓰기 |
| prompts/new-project.md | 수정 | 원본 덮어쓰기 |
| prompts/feature-request.md | 수정 | 원본 덮어쓰기 |
| prompts/bug-fix.md | 수정 | 원본 덮어쓰기 |
| .github/pull_request_template.md | 수정 | 원본 덮어쓰기 |
| scripts/validate_docs.py | 수정 | 기존 프로젝트 검증 구현 보존 및 필요한 변경 반영 |
| tests/test_validate.py | 수정 | 기존 프로젝트 테스트 보존 및 필요한 변경 반영 |
| README.md | 수정 | 프로젝트 고유 문서 유지 |
| DEV-TEMPLATE-CHANGELOG.md | 수정 | 원본 복사 |

총 17개 파일(신규 1개, 수정 16개)을 개정합니다.

GitHub 설정, 러너 환경 정비, 공통 실행 스크립트 구현 및 프로젝트별 CI/CD 전환은 별도 승인된 적용 단계에서 수행합니다. 문서 개정과 실제 운영 환경 변경을 구분하고 기존 프로젝트의 기능, 데이터 및 특화 지침을 보존합니다.

## v1.5 (2026-12-22)

### 주요 변경사항

- 공통 개발 표준과 프로젝트 자체 변경 이력 분리
- 버전별 변경 파일 및 적용 방식 기록
- 원본 파일 복사 방식의 표준 업데이트 절차 수립
- 공통 지침의 동일성 유지 및 임의 수정 방지
- 단순 지침 업데이트에 대한 불필요한 테스트, 빌드 및 배포 생략
- 공통 UI/UX 설계 표준 신설
- 팝업, 입력 활성화, 선택 컴포넌트 및 숫자 표시 형식 표준화

### 변경 파일

| 파일 | 변경 유형 | 기존 프로젝트 적용 방식 |
| --- | --- | --- |
| AGENTS.md | 수정 | 원본 덮어쓰기 |
| docs/common/ui-ux-guide.md | 신규 | 원본 복사 |
| DEV-TEMPLATE-CHANGELOG.md | 이름 변경 및 수정 | 원본 복사 |
| README.md | 수정 | 프로젝트 고유 문서 유지 |
| scripts/validate.sh | 수정 | 변경 경로 반영 |
| scripts/validate_docs.py | 수정 | 변경 경로 및 필수 문서 반영 |
| tests/test_validate.py | 수정 | 변경 경로 반영 |
| docs/common/git-workflow.md | 수정 | 원본 덮어쓰기 |

기존 프로젝트의 CHANGELOG.md 및 프로젝트 특화 문서는 유지합니다.

## v1.4 (2026-12-21)

- 신속한 배포 및 사용자 피드백 중심의 개발 원칙 강화
- 변경 위험도별 필수 검증 및 배포 전후 검증 기준 분리
- 중복 테스트·빌드 최소화 및 검증된 산출물 재사용 원칙 수립
- GitHub Hosted → N100 → HP 순서의 러너 운영 정책 문서화
- 불필요한 PR 분할 및 반복 승인·검수 방지, PR 양식 간소화
- 작업 소요 시간, CI·배포 횟수, 토큰 사용량 등 개발 생산성 보고 기준 추가

### 변경 파일

- AGENTS.md
- docs/common/testing-guide.md
- docs/common/cicd.md
- docs/common/git-workflow.md
- .github/pull_request_template.md
- README.md
- CHANGELOG.md

## v1.3 (2026-12-16)

- 프로젝트 특화 지침(project-rules.md) 양식 추가
- 공통 개발 지침과 프로젝트별 업무 원칙 분리
- AI 작업 시작 시 프로젝트 특화 지침 필수 참조
- 프로젝트 특화 지침 보호 및 변경 승인 원칙 추가
- 특화 지침 필수 파일 검증 및 테스트 추가

## v1.2 (2026-12-16)

- 기존 개발 자산 재사용 및 점진적 기능 개선 원칙 강화
- 사용자 확인을 위한 조기 배포 및 피드백 중심 개발 절차 적용
- AI 자율 작업 범위, 소요 시간 및 진행 상황 관리 기준 추가
- 신규 프로젝트 및 기능 개선 프롬프트 간소화
- PR 템플릿에 사용자 확인 항목 추가

## v1.1 (2026-12-16)

### 개선
- AGENTS.md 중심의 작업 유형별 선택적 문서 참조 체계 적용
- AI 개발 도구별 사용 방법 및 프로젝트 초기화 절차 정리
- Python, TypeScript 중심의 기술 스택 및 아키텍처 표준 통합
- 자체 ID/PW 기본 인증 및 Keycloak 기반 Google 계정 연동 정책 정립
- 프로젝트 요구사항 명세 및 아키텍처 의사결정(ADR) 양식 개선
- 변경 유형별 테스트 기준 및 PR 검수 항목 정리

### 간소화
- development-guide.md를 AGENTS.md 및 README.md에 통합
- architecture-guide.md를 tech-stack.md에 통합
- project-analysis.md를 공통 템플릿에서 제외
- 특정 서비스에 종속적인 지침 제거 및 공통 검증 코드 정비

## v1.0

- 공통 AI 지침, 개발·검수·운영 표준, 신규 서비스의 기술 기준을 추가했습니다.
- 프로젝트 양식, 작업 프롬프트, PR 양식과 로컬·CI 검증을 추가했습니다.
