# MnTfree 공통 에이전트 지침 v1.0

- 요청 링크, 목표, 완료 기준, 변경 범위, 예상 소요 시간과 의존성을 먼저 기록합니다. 주요 아키텍처·스택 변경은 사전 승인을 받습니다.
- 기존 코드와 공통 모듈을 재사용하고 필요한 범위만 수정합니다. 코드와 관련 요구사항·설계를 같은 PR에서 갱신합니다.
- 작업 브랜치에서 구현하고 검증 결과와 미검증 범위를 PR에 남깁니다. 실패 원인을 분석해 개발·테스트에서 최대 세 차례 수정 후 재검증합니다. 테스트를 완화하거나 비활성화하지 않으며 재현된 결함은 회귀 테스트에 반영합니다.
- 구현·독립 검수·병합·배포를 구분합니다. 기본 검증은 `bash scripts/validate.sh`와 `bash tests/test-validate.sh`입니다.
- 웹 변경은 로그인 후 PC·모바일에서 검수합니다. 운영과 격리 증거를 구분하고 실제 시크릿, 계좌, 내부 운영 경로를 Git·PR·로그에 남기지 않습니다. 주문 검증은 승인된 격리 환경에서 실주문 전송을 차단한 상태로 수행합니다.

| 작업 | 먼저 읽을 문서 |
| --- | --- |
| 접수·구현·완료 판정 | [개발 가이드](docs/common/development-guide.md), [요구사항](docs/project/requirements.md) |
| 기술 선정·설계 | [기술 스택](docs/common/tech-stack.md), [아키텍처](docs/common/architecture-guide.md), [프로젝트 설계](docs/project/architecture.md) |
| API·DB·인증 변경 | [API](docs/project/api.md), [DB](docs/project/database.md), [보안](docs/common/security.md) |
| 기능 추가·버그 수정 | [기능 프롬프트](prompts/feature-request.md), [버그 프롬프트](prompts/bug-fix.md), [테스트](docs/common/testing-guide.md) |
| PR·배포·운영 | [Git](docs/common/git-workflow.md), [CI/CD](docs/common/cicd.md), [운영](docs/common/operations.md) |
