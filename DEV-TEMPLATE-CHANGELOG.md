# MnTfree Dev-Template 변경 이력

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
