# MnTfree 기술 스택 및 아키텍처 표준

## 1. 기술 선정 원칙

- 개인 및 소규모 서비스의 개발 생산성, 유지보수성 및 운영 비용을 우선합니다.
- 기존에 검증된 기술과 개발 자산을 재사용하고 필요한 구성만 적용합니다.
- 주요 기술 변경 시 호환성, 전환 비용 및 운영 영향을 검토합니다.
- 기술 전환은 별도 승인된 작업으로 수행하고 기존 UI, 기능, 데이터,
  API 계약과 운영 상태의 변경 전후 동등성을 확인합니다. 공통 지침
  업데이트 자체로 프레임워크나 DB를 일괄 전환하지 않습니다.

## 2. 기본 권장 기술 스택

| 영역 | 권장 기술 | 적용 기준 |
| --- | --- | --- |
| 개발언어 | Python, TypeScript | 주력 개발 언어 |
| Frontend | React + TypeScript + Vite | 웹 서비스 및 대시보드 |
| Backend | Python + FastAPI | REST API |
| Worker / Batch | Python | 예약, 감시, 수집, 자동화 |
| Database | SQLite (WAL) | 단일 VM 기반 소규모 서비스 |
| ORM / Migration | SQLAlchemy + Alembic | 관계형 DB 및 스키마 관리 |
| Authentication | 자체 ID/PW | 기본 인증 |
| Social Login | Keycloak + Google (OIDC) | 선택적 계정 연동 |
| Infrastructure | GCP Compute Engine | 기존 단일 VM 우선 |
| Container | Docker Compose | 컨테이너 운영 |
| Image Registry | Private GHCR | 검증된 컨테이너 이미지 보관·배포 |
| Reverse Proxy | Nginx | HTTPS 및 라우팅 |
| CI/CD | GitHub Actions | 빌드, 테스트, 배포 |
| Runner | GitHub-hosted / Self-hosted | 비용 및 실행 환경 고려 |
| Monitoring | Google Cloud Monitoring | 서비스 및 Worker 감시 |
| Python 품질관리 | Ruff, 타입 검사, pytest | 정적 검사 및 테스트 |
| Frontend 품질관리 | ESLint, 타입 검사, Vite Build | 코드 및 빌드 검증 |
| E2E 테스트 | Playwright | 브라우저 동작 검증 |

프로젝트 특성에 따라 필요한 기술만 선택합니다.
단순 정적 페이지는 HTML/CSS/JavaScript,
MCP 및 AI Agent 서비스는 Python 기반 구성을 우선 검토합니다.

## 3. 아키텍처 설계 원칙

### 애플리케이션

- Frontend, API, Worker의 책임을 구분하고 공통 로직을 재사용합니다.
- PC 및 모바일 반응형 UI를 기본으로 구성합니다.
- 정적 빌드가 가능한 경우 별도 웹 실행 환경을 최소화합니다.
- Worker는 작업 특성과 장애 격리 필요성에 따라 분리합니다.
- Worker 재시작 시 중복 처리를 방지하고 마지막 실행 시각,
  처리 상태 및 오류 정보를 관리합니다.
- 정지·재기동·안전 모드 전후 사용자 설정, 활성 상태, 처리 체크포인트와
  평가 상태가 보존되고 재개 시 중복 부작용이 발생하지 않도록 합니다.

### 데이터베이스

- SQLite WAL을 우선 검토하고 쓰기 트랜잭션을 짧게 유지합니다.
- 컨테이너 재생성 및 배포 시 영구 데이터가 보존되도록 구성합니다.
- 스키마 변경은 버전 관리되는 마이그레이션으로 수행합니다.
- 다중 호스트, 높은 쓰기 동시성 및 고가용성이 필요한 경우
  PostgreSQL 등 별도 DBMS를 검토합니다.

### 외부 연동 및 인증

- 외부 API는 별도 모듈로 관리하고 호출 제한, Timeout,
  재시도 및 중복 처리 방지 정책을 정의합니다.
- 서비스 자체 회원가입 및 ID/PW 인증을 기본으로 합니다.
- Keycloak을 통한 Google 계정 연동은 선택적으로 지원합니다.
- Google 계정만을 이용한 신규 회원가입은 기본적으로 차단합니다.
- 사용자 및 접근 권한은 각 서비스에서 관리합니다.
- 입력 검증과 접근 권한 검사는 서버에서 수행합니다.

### 인프라

- 기존 GCP 단일 VM과 Docker Compose 환경을 우선 활용합니다.
- 장애 격리와 자원 효율성을 고려하여 컨테이너 수를 최소화합니다.
- 서비스 네트워크, 영구 저장 영역 및 운영 환경을 분리합니다.
- 신규 인프라 도입 시 기존 자원과 추가 운영 비용을 검토합니다.

## 4. 버전 및 설계 관리

- 안정성과 지원 기간을 고려하여 버전을 선정합니다.
- 의존성 잠금 파일을 활용하여 동일한 설치 환경을 재현합니다.
- 실제 적용 기술, 버전 및 주요 설계 결정 근거는
  [프로젝트 아키텍처](../project/architecture.md)에 기록합니다.

## 5. 개발 및 전달 환경

일반 개발·검증은 저장소별 Codex Cloud를 우선 사용하고 로컬 자원·자체 러너·VM 관리는 Codex PC,
필요시 GCP Cloud Shell을 활용합니다. 실제 프로젝트의 런타임과 잠금 파일을 기준으로 개발 도구 간
동일한 명령을 유지합니다. 기존 애플리케이션 스택을 유지하면서 GitHub Actions CI, Private GHCR의
검증 이미지와 [Hosted 자동 CD](automatic-cd.md)를 연결합니다.
