# CI/CD 가이드

| 구분 | 확인 내용 |
| --- | --- |
| 템플릿 CI 자동 검사 | 기본값은 `ubuntu-latest`입니다. 읽기 전용 토큰으로 필수 파일, 로컬 문서 링크, 공백·충돌 표식, 검증기의 성공·실패를 검사합니다. 배포나 운영 시크릿을 사용하지 않습니다. |
| 서비스 CI 자동 검사 | 스택에 맞춘 설치·린트·빌드·단위·통합·회귀와 필요한 브라우저 테스트를 추가합니다. |
| 사람의 판단 | 수락 기준과 독립 검수, 승인 범위, 운영 대상·복구 조건 및 미검증 위험을 확인합니다. |

외부 액션을 사용할 때는 검토한 SHA로 고정합니다. 사설망·대형 빌드 등 전용 환경이 필요한 경우 self-hosted runner의 운영 담당, 접근 범위, 정비와 용량을 정합니다. 낮은 신뢰의 PR 작업과 게시 권한이 있는 작업을 격리합니다. 기존 러너를 연결하려면 자원 경합과 권한을 먼저 확인합니다.

## dev-template 전용 HP WSL 러너

비공개 `Jin2ouS/dev-template`에서 저장소 Actions 변수 `TEMPLATE_CI_RUNNER=dev-template-hp-linux-x64`를 승인 후 설정하면, 사용자에 의한 `main` push와 같은 저장소의 사용자 PR이 이 전용 라벨을 사용합니다. 조건에 맞지 않으면 이벤트 실행이 허용된 경우 `ubuntu-latest`를 사용합니다. 파생 저장소도 호스팅 러너가 기본입니다. 기능 브랜치는 PR 이벤트로 검사하고 기본 브랜치 반영은 push 이벤트로 확인합니다.

등록 전 저장소가 비공개이고 private fork의 PR 워크플로 실행이 꺼져 있는지 확인합니다. 이 설정을 유지해야 fork가 워크플로 자체를 바꾸어 라벨을 직접 요청하는 것도 차단됩니다. 저장소에 코드를 올릴 권한은 신뢰된 담당자로 관리합니다. 현장 담당자가 HP의 기존 업무와 공존 여부를 확인한 뒤, 별도 승인 후 전용 Linux x64 WSL 환경의 격리된 등록 폴더와 저권한 계정에서 한 작업만 실행합니다. 호스트 서비스의 파일·SSH 자격 증명·Docker 소켓·운영 네트워크 접근을 격리합니다.

GitHub는 self-hosted 실행 시간에 요금을 부과하지 않습니다. 등록 후에도 Actions가 계정 수준에서 시작을 차단하면 전용 러너를 회수하고, 같은 SHA에서 두 로컬 검증 명령을 실행한 증거를 PR에 남깁니다. GitHub CI 결과는 미검증으로 기록합니다. [GitHub Actions 요금](https://docs.github.com/en/actions/concepts/billing-and-usage) · [비공개 fork 워크플로 설정](https://docs.github.com/en/repositories/managing-your-repositorys-settings-and-features/enabling-features-for-your-repository/managing-github-actions-settings-for-a-repository#configuring-the-fork-policy-for-a-private-repository)

## 게시와 배포

병합 SHA와 검증 결과를 대조해 산출물을 빌드합니다. 컨테이너는 레지스트리 다이제스트, 파일은 체크섬·불변 버전을 기록합니다. 서비스의 기존 배포 승인에 따라 대상, 이전 버전, 백업·원복 기준을 확인하고 검증한 식별자로 반영합니다. 실행 버전과 헬스·핵심 흐름을 확인하고 실패 시 [운영 절차](operations.md)를 따릅니다.
