# 기술 스택

소규모 서비스에서 필요한 구성만 선택합니다. 기존 데이터·연동과의 호환성, 유지보수·복구 난이도, 팀의 운영 경험과 월 비용을 비교하고 [설계](../project/architecture.md)에 근거를 남깁니다. 기본 권장안은 StockMT 검토와 [기존 프로젝트 분석](project-analysis.md)을 반영했습니다.

| 목적 | 기본 권장과 적용 조건 |
| --- | --- |
| 대시보드·웹 | React, TypeScript, Vite. 정적 배포가 가능하면 별도 웹 런타임을 줄입니다. |
| HTTP API | Python, FastAPI. 서버에서 입력·권한을 검사하고 요청·응답 타입을 명시합니다. |
| 배치·감시 | Python 워커. 긴 작업이나 주기 작업을 분리하고 재시도·중복 방지 기준을 둡니다. |
| 단일 VM 데이터 | SQLite WAL, SQLAlchemy, Alembic. 로컬 영구 디스크와 짧은 쓰기 트랜잭션을 전제로 하며 다중 호스트·높은 쓰기 동시성은 별도 DB를 평가합니다. |
| 로그인 | Keycloak OIDC와 Google 연동. 내부 사용자 식별자 연결과 권한 검사를 서버에서 처리합니다. |
| 소규모 인프라 | GCP 단일 VM, Docker Compose, Nginx. 필요한 실행 단위와 공개 진입점을 최소화합니다. |
| CI/CD | GitHub Actions. 일반 검증은 호스팅 러너로 시작할 수 있고 전용 환경·네트워크가 필요할 때 격리 self-hosted runner를 검토합니다. |

TypeScript는 타입 검사, ESLint, 관련 테스트와 Vite 빌드를 선택합니다. Python은 Ruff, 타입 검사기와 pytest 등을 적용 범위에 맞춰 선택합니다. 런타임과 패키지 관리자 버전을 기록하고 lockfile로 설치를 재현합니다. DB 이행은 Alembic revision으로 관리하며 의존성 업데이트는 호환성·지원 기간을 확인해 PR로 반영합니다.
