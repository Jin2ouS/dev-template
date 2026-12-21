# CI/CD 가이드

| 구분 | 확인 내용 |
| --- | --- |
| 템플릿 CI 자동 검사 | 기본값은 `ubuntu-latest`입니다. 읽기 전용 토큰으로 필수 파일, 로컬 문서 링크, 공백·충돌 표식, 검증기의 성공·실패를 검사합니다. 배포나 운영 시크릿을 사용하지 않습니다. |
| 서비스 CI 자동 검사 | [테스트 가이드](testing-guide.md)에 따라 변경 범위와 위험도에 필요한 검사만 실행합니다. |
| 사람의 판단 | 수락 기준과 독립 검수, 승인 범위, 운영 대상·복구 조건 및 미검증 위험을 확인합니다. |

외부 액션을 사용할 때는 검토한 SHA로 고정합니다. 사설망·대형 빌드 등 전용 환경이 필요한 경우 self-hosted runner의 운영 담당, 접근 범위, 정비와 용량을 정합니다. 낮은 신뢰의 PR 작업과 게시 권한이 있는 작업을 격리합니다. 기존 러너를 연결하려면 자원 경합과 권한을 먼저 확인합니다.

## 서비스 CI 실행 기준

- 문서 변경은 문서 검증만 수행하고, 무관한 빌드와 테스트는 생략합니다.
- PR에서 변경 범위에 필요한 검증을 수행합니다.
- main 반영 시 검증된 소스 및 산출물을 재사용하고, 동일 검증과 빌드를 반복하지 않습니다.
- 검증 대상과 달라진 부분은 추가 검증합니다.
- CI 대기 및 실패 시 원인을 확인하고 진행 가능한 작업을 계속 수행합니다.
- 필수 CI 미완료를 통과로 처리하지 않습니다.

## 러너 운영 원칙

- GitHub Hosted Runner를 기본으로 사용합니다.
- 무료 사용량 소진 시 N100 Self-hosted Runner를 우선 사용합니다.
- N100은 상시 운영하며, 자원 경합이나 작업 지연 시 HP 데스크톱 러너를 추가 가동합니다.
- HP 데스크톱은 필요할 때만 운영합니다.
- 무료 사용량이 정상화되면 일반 CI는 GitHub Hosted Runner로 복귀합니다.
- 러너 대기 발생 시 가동 상태, 라벨 및 자원 경합을 확인합니다.
- 게시·배포 등 전용 환경이 필요한 작업은 지정된 러너를 사용합니다.

## dev-template 전용 HP WSL 러너

비공개 `Jin2ouS/dev-template`에서 저장소 Actions 변수 `TEMPLATE_CI_RUNNER=dev-template-hp-linux-x64`를 승인 후 설정하면, 사용자에 의한 `main` push와 같은 저장소의 사용자 PR이 이 전용 라벨을 사용합니다. 조건에 맞지 않으면 이벤트 실행이 허용된 경우 `ubuntu-latest`를 사용합니다. 파생 저장소도 호스팅 러너가 기본입니다. 기능 브랜치는 PR 이벤트로 검사하고 기본 브랜치 반영은 push 이벤트로 확인합니다.

등록 전 저장소가 비공개이고 private fork의 PR 워크플로 실행이 꺼져 있는지 확인합니다. 이 설정을 유지해야 fork가 워크플로 자체를 바꾸어 라벨을 직접 요청하는 것도 차단됩니다. 저장소에 코드를 올릴 권한은 신뢰된 담당자로 관리합니다. 현장 담당자가 HP의 기존 업무와 공존 여부를 확인한 뒤, 별도 승인 후 전용 Linux x64 WSL 환경의 격리된 등록 폴더와 저권한 계정에서 한 작업만 실행합니다. 호스트 서비스의 파일·SSH 자격 증명·Docker 소켓·운영 네트워크 접근을 격리합니다.

GitHub는 self-hosted 실행 시간에 요금을 부과하지 않습니다. 등록 후에도 Actions가 계정 수준에서 시작을 차단하면 전용 러너를 회수하고, 같은 SHA에서 두 로컬 검증 명령을 실행한 증거를 PR에 남깁니다. GitHub CI 결과는 미검증으로 기록합니다. [GitHub Actions 요금](https://docs.github.com/en/actions/concepts/billing-and-usage) · [비공개 fork 워크플로 설정](https://docs.github.com/en/repositories/managing-your-repositorys-settings-and-features/enabling-features-for-your-repository/managing-github-actions-settings-for-a-repository#configuring-the-fork-policy-for-a-private-repository)

## 게시와 배포

병합 SHA와 검증 결과를 대조하고 동일 소스에서 검증한 산출물을 재사용합니다. 검증된 산출물이 없거나 변경된 경우 필요한 검증 및 빌드를 수행합니다.

컨테이너는 레지스트리 다이제스트, 파일은 체크섬·불변 버전을 기록합니다.

승인된 범위에서 대상, 이전 버전, 백업·원복 기준을 확인하고 필수 검증 통과 후 신속하게 배포합니다.

실행 버전, Health Check, 핵심 기능 활성화 및 사용자 확인 경로를 확인하고 실패 시 [운영 절차](operations.md)를 따릅니다.
