# MnTfree 기술 스택 및 아키텍처 표준

## 1. 기술 선정 원칙

- 개인 및 소규모 서비스의 개발 생산성, 유지보수성,
  운영 안정성과 비용 효율성을 우선합니다.
- 기존 프로젝트에서 검증된 기술과 개발 자산을 우선 활용합니다.
- 프로젝트의 목적과 규모에 맞는 기술만 선택합니다.
- 불필요한 프레임워크, 라이브러리, 인프라 및 컨테이너 추가를 최소화합니다.
- 기존 프로젝트의 기술 스택은 명확한 전환 사유가 없으면 유지합니다.
- 주요 기술 변경 시 대안, 호환성, 전환 비용 및 운영 영향을 검토합니다.

## 2. 기본 권장 기술 스택

| 영역 | 권장 기술 | 적용 기준 |
| --- | --- | --- |
| Programming Language | Python, TypeScript | 주력 개발 언어 |
| Frontend | React + TypeScript | 대화형 웹 서비스 |
| Frontend Build | Vite | React 기반 빌드 |
| Backend API | Python + FastAPI | REST API 서비스 |
| Worker / Batch | Python | 예약, 감시, 수집, 자동화 |
| Database | SQLite (WAL) | 단일 VM 기반 소규모 서비스 |
| ORM | SQLAlchemy | Python 관계형 DB 연동 |
| DB Migration | Alembic | DB 스키마 변경 관리 |
| Authentication | Keycloak + Google (OIDC) | 통합 인증 필요 시 |
| Reverse Proxy | Nginx | HTTPS 및 서비스 라우팅 |
| Container | Docker Compose | 컨테이너 기반 서비스 운영 |
| Infrastructure | GCP Compute Engine | 단일 VM 기반 운영 |
| Source Control | GitHub | 소스 및 문서 버전 관리 |
| CI/CD | GitHub Actions | 빌드, 테스트 및 배포 자동화 |
| Runner | GitHub-hosted / Self-hosted | 비용 및 실행 환경에 따라 선택 |
| Monitoring | Google Cloud Monitoring | 서비스 및 Worker 상태 감시 |

## 3. 프로젝트 유형별 권장 구성

| 프로젝트 유형 | 권장 구성 |
| --- | --- |
| 일반 웹 서비스 | React + TypeScript + Vite + FastAPI |
| 대시보드 및 관리 화면 | React + TypeScript + FastAPI |
| API 전용 서비스 | Python + FastAPI |
| 배치 및 자동화 | Python |
| 백그라운드 Worker | Python |
| 단순 정적 웹페이지 | HTML + CSS + JavaScript |
| MCP 서버 | Python 기반 MCP SDK 우선 검토 |
| AI Agent 서비스 | Python 중심으로 요구사항에 따라 구성 |

인증, 데이터베이스, Worker 등은 프로젝트의 요구사항에 따라
선택적으로 적용합니다.

## 4. 아키텍처 설계 원칙

### 4.1 Frontend

- 화면 표시, 사용자 입력 및 사용자 상호작용을 담당합니다.
- PC 및 모바일 환경을 고려한 반응형 UI를 구성합니다.
- 로딩, 빈 데이터, 오류 및 재시도 상태를 고려합니다.
- 공통 UI 컴포넌트와 API 호출 모듈을 재사용합니다.
- 정적 빌드 결과물을 활용할 수 있으면 별도 웹 실행 환경을 최소화합니다.

### 4.2 Backend API

- 업무 로직, 데이터 처리, 인증 및 권한 검증을 담당합니다.
- API 요청 및 응답 구조와 데이터 타입을 명확히 정의합니다.
- API, 업무 로직, 데이터 접근 및 외부 연동의 책임을 구분합니다.
- 입력 검증과 접근 권한 검사는 서버에서 수행합니다.
- 오류 응답 및 예외 처리 방식을 일관되게 유지합니다.

### 4.3 Worker 및 Batch

- 예약 작업, 장시간 처리, 데이터 수집 및 지속적인 감시를 담당합니다.
- 작업 특성과 장애 격리 필요성에 따라 API와 실행 단위를 분리합니다.
- 작업 중복 실행과 재시작에 따른 중복 처리를 방지합니다.
- 실행 ID, 마지막 실행 시각, 처리 상태 및 오류 정보를 관리합니다.
- 프로세스 기동 여부와 실제 업무 처리 상태를 구분하여 감시합니다.

### 4.4 공통 모듈

- API, Worker, Batch에서 공유하는 로직과 데이터 모델을 관리합니다.
- 인증, 설정, 로깅, DB 접근 및 외부 API 연동 코드를 재사용합니다.
- 실제 재사용 필요성을 고려하여 공통화 범위를 결정합니다.

### 4.5 Database

- 단일 VM 및 소규모 서비스에서는 SQLite WAL을 우선 검토합니다.
- 영구 데이터는 컨테이너 재생성 및 배포 시에도 보존되도록 구성합니다.
- 쓰기 트랜잭션을 짧게 유지하고 동시 접근 및 잠금 문제를 고려합니다.
- 스키마 변경은 버전이 관리되는 마이그레이션으로 수행합니다.
- 데이터 보존 기간, 무결성, 백업 및 복구 방법을 정의합니다.
- 다중 호스트, 높은 쓰기 동시성, 고가용성이 필요한 경우
  PostgreSQL 등 별도 DBMS 도입을 검토합니다.

### 4.6 외부 시스템 연동

- 외부 API 및 서비스 연동은 별도 모듈 또는 어댑터로 관리합니다.
- Timeout, 호출 제한, 오류 처리 및 재시도 정책을 정의합니다.
- 재시도가 안전한 작업과 중복 처리가 발생할 수 있는 작업을 구분합니다.
- 외부 시스템 장애 및 응답 지연에 따른 영향을 최소화합니다.

### 4.7 인증 및 권한 관리

- 통합 인증이 필요한 서비스는 Keycloak 기반 OIDC를 우선 검토합니다.
- Google 로그인은 사용자 편의성을 위한 외부 인증 수단으로 활용합니다.
- 기존 계정과 외부 인증 계정의 연결 및 사용자 식별 기준을 정의합니다.
- 서비스별 사용자 관리와 접근 권한 정책을 적용합니다.
- 상세 기준은 [보안 가이드](security.md)를 따릅니다.

### 4.8 인프라 및 배포

- 기존 GCP 단일 VM 환경을 우선 활용합니다.
- Docker Compose를 기반으로 서비스 실행 환경을 관리합니다.
- 컨테이너 수는 장애 격리, 자원 사용량 및 관리 효율성을 고려하여 최소화합니다.
- Nginx를 통해 HTTPS 및 외부 서비스 진입점을 관리합니다.
- 컨테이너 네트워크와 영구 저장 영역을 명확히 구분합니다.
- 개발, 테스트 및 운영 환경의 설정과 데이터를 분리합니다.
- 신규 인프라 도입 시 기존 VM의 자원과 추가 운영 비용을 검토합니다.

## 5. 개발 품질 및 도구

| 영역 | 권장 도구 및 검증 |
| --- | --- |
| Python | Ruff, 타입 검사, pytest |
| TypeScript | TypeScript 타입 검사, ESLint |
| React | 컴포넌트 테스트, Vite 빌드 |
| Web E2E | Playwright |
| Database | 마이그레이션 및 데이터 무결성 검증 |
| Container | Docker Build 및 Compose 설정 검증 |
| CI/CD | GitHub Actions 기반 자동 검증 |

프로젝트의 기술 구성과 변경 범위에 따라 필요한 검증을 선택합니다.

## 6. 버전 및 의존성 관리

- 사용 중인 런타임, 프레임워크 및 패키지 관리자 버전을 기록합니다.
- 안정성과 지원 기간이 확보된 버전을 우선 사용합니다.
- 의존성 잠금 파일(Lockfile) 등을 통해 동일한 설치 환경을 재현합니다.
- 신규 라이브러리 도입 시 기존 기능과의 중복 및 유지관리 가능성을 검토합니다.
- 주요 버전 업데이트는 호환성과 기존 기능 영향을 검증한 후 반영합니다.

## 7. 프로젝트별 설계 기록

각 프로젝트는 실제 적용한 기술과 설계 내용을 다음 문서에 기록합니다.

| 문서 | 기록 내용 |
| --- | --- |
| [architecture.md](../project/architecture.md) | 실제 기술 스택, 시스템 구성 및 설계 결정 근거 |
| [database.md](../project/database.md) | DB 구조, 저장 정책 및 마이그레이션 |
| [api.md](../project/api.md) | API 계약 및 외부 시스템 연동 |

## 8. 관련 공통 표준

- [보안 및 인증](security.md)
- [테스트 및 품질관리](testing-guide.md)
- [CI/CD](cicd.md)
- [운영 및 장애 대응](operations.md)
