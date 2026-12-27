# 러너 실행환경 및 사전 점검 가이드

## 1. 운영 대상 및 원칙

- HP·N100은 선택 가능한 Linux x64 자체 러너입니다. 같은 장비에서는 관리 가능한 공통 WSL 배포판과 OS 도구를 재사용하고 저장소별 등록정보와 작업 디렉터리는 분리합니다. OS ID·버전, 아키텍처, 계정·네트워크·Docker 권한 차이를 확인합니다.
- WSL 배포판 버전과 패키지 이름이 다를 수 있습니다. 배포판 고정·통일 또는 업그레이드는 필요성과 영향 검토 후 별도 승인합니다. 환경 전체 업그레이드, 불필요한 패키지 및 러너 재등록을 금지합니다.
- 공통 도구를 준비하되 앱 버전과 잠금 파일은 각 프로젝트의 승인된 기준을 사용합니다.
- 여러 저장소 러너가 같은 물리 장비를 사용하더라도 임의의 CPU·메모리 상한이나 프로젝트 간 대기 정책을 추가하지 않습니다. 재현된 충돌과 자원 고갈은 작업 디렉터리·네트워크·프로세스 단위로 원인을 분석합니다.

신규 자체 러너의 Runner Name은 `<project>-runner-<device>`, Runner Label은
`<project>-ci-<device>`입니다. Repository Variable `CI_RUNNER`에 지정할 수 있는
값은 정확히 `hosted`, `n100`, `hp`입니다.

| Repository Variable `CI_RUNNER` | Runner Name | Runner Label |
| --- | --- | --- |
| `hosted` | GitHub 관리 러너 사용 | GitHub 호스팅 러너 이미지 선택 |
| `n100` | `<project>-runner-n100` | `<project>-ci-n100` |
| `hp` | `<project>-runner-hp` | `<project>-ci-hp` |

정상 등록은 이름 통일만을 위해 재등록하거나 설치 위치를 변경하지 않습니다. 표준 라벨을
추가한 뒤 승인된 작업에서 배정을 확인하고 선택 변수를 전환합니다.
dev-template의 현재 러너 선택 설정과 전환 조건은 [CI/CD 가이드](cicd.md)를 따릅니다.

### WSL 러너 설치 경로

- HP와 N100의 WSL 러너는 Linux 내부 파일시스템의 `~/github-runners/<repository>`에 설치합니다. MnTfree의 `jin2ous` 계정은 `/home/jin2ous/github-runners/<repository>`를 표준으로 사용하고, 저장소별 작업 디렉터리(`_work`)도 그 아래에 둡니다. `/mnt/c` 등 Windows 마운트 경로는 러너 설치·빌드 작업 경로로 사용하지 않습니다.
- 기존 Windows 마운트 경로의 러너는 진행 중인 작업이 끝난 뒤 순차 이전합니다. 등록 ID·이름·라벨을 가능한 한 유지하고, 새 경로에서 파일시스템 유형(`findmnt -T`), GitHub 연결 및 공식 CI를 확인합니다. 기존 작업본·임시 파일은 옮기지 않고 필요한 캐시는 재사용하며, 이전 경로는 정상 확인 후 정리합니다. 다른 러너와 운영 환경은 변경하지 않습니다.

## 2. 필수 도구 및 라이브러리 점검

작업 유형별로 필요한 항목만 확인합니다. 실제 러너 계정에서 경로·버전·필수 옵션과 동작을 검사합니다.
WSL에서는 Windows Node.js·npm 경로만으로 Linux 실행 가능 여부를 판단하지 않습니다. CI가 공급하는 런타임은 호스트에 중복 설치하지 않습니다.

| 영역 | 점검 대상 |
| --- | --- |
| OS | os-release, uname, dpkg 아키텍처, Linux x64, 시간대·UTC, 디스크, 파일시스템 권한 |
| 공통 명령 | Git, Bash, Python/pip/venv, Node.js/npm, curl, jq, gh, tar, unzip, OpenSSL, SSH, ca-certificates, coreutils |
| 컨테이너 | Docker Engine, Compose, Buildx, 실제 러너 계정의 격리 Compose 기동·정리 |
| 브라우저 | 프로젝트 잠금 버전의 Playwright 및 Chromium/Headless Shell, 해당 바이너리의 실제 경로·ldd, 실행 스모크 |
| 격리 | iproute2, util-linux(unshare, flock), 프로젝트별 루프백·네트워크 격리 계약 |
| 게시 및 검증 | gh 버전과 필요한 API 기능, 토큰 출력 없는 읽기 테스트, 공식 원본 로그 읽기, Private GHCR 접근 |
| 운영 연결 | 승인된 SSH 경로 및 호스트 키 확인, 대상 서비스·이미지 읽기, 검증 증적 전달과 원복 준비 |

- Playwright 의존성 목록은 설치된 OS·아키텍처와 프로젝트의 고정 버전에 맞춰 확인합니다. libnspr4, libnss3, libasound2 계열(t64 포함), GTK/접근성, X11, DBus, font 및 그래픽 라이브러리 등 해당 버전의 공식 필요 목록과 실제 ldd 결과를 비교합니다.
- 누락 라이브러리를 하나씩 설치 반복하지 않습니다. 해당 OS에 필요한 패키지를 한 번에 확인하고 이미 설치된 패키지는 유지합니다.
- Chromium은 단순 설치 여부가 아니라 고정 바이너리의 전체 라이브러리 검사와 프로젝트가 요구하는 격리 환경 기동을 확인합니다. 경고와 실제 테스트 실패를 구분합니다.
- gh, jq 등 명령 존재 확인 외에 사용되는 기능과 응답 파싱 계약을 검사합니다. 도구 버전이 달라 공식 원본 로그와 CLI 출력이 불일치하면 원본을 확인합니다.

### 2.1 공식 실행 조회 도구

`gh --version`과 사용할 하위 명령의 `--help`로 옵션 지원을 확인합니다. 구버전에서 필요한
옵션이 없으면 호환되는 `gh api` 호출로 해당 run ID와 attempt의 job·step을 조회합니다.
페이지별 다음 링크와 반환 건수를 확인하고 예상 작업·필드 누락을 실제 생략과 구분합니다.
증적 파싱에 터미널 제어문자가 필요할 때만 지원 여부를 확인하고 해당 조회에 한해 `--allow-escape-sequences`를 사용합니다. 원본은 파서로만 전달하며 제어문자나 민감정보를 출력하지 않습니다.
러너 이름·라벨도 같은 실행 기준으로 선택 변수와 대조합니다.

## 3. 최초 설치 및 실행 절차

1. 사용자 동의 범위에서 관리자가 실제 CI용 WSL/계정의 OS·도구·라이브러리 현황을 확인합니다.
2. 프로젝트 고정 버전과 OS 의존성을 대조해 공통 도구는 동일 WSL에 한 번만 설치합니다. sudo 비밀번호나 권한 확대가 필요하면 관리자에게만 요청합니다.
3. 각 러너 계정으로 다시 점검합니다. CI job에서는 비대화형으로 실행 가능해야 하며 sudo 비밀번호를 요구하지 않습니다.
4. 변경 내역과 구성 버전을 기록하고 재설치 시 같은 절차를 사용합니다. 자동 시작 설정과 GitHub의 실제 온라인 상태는 따로 확인합니다.

## 4. 작업 실행 격리

- 작업별 Linux 임시 디렉터리, 고유 Compose 프로젝트·네트워크·볼륨 및 Docker 동적 루프백 포트를 사용합니다. 고정 포트 충돌을 해소한다고 다른 작업이나 운영 컨테이너를 종료하지 않습니다.
- 데이터 및 인증 파일은 운영과 분리하고 Windows 마운트 경로의 권한·줄바꿈 문제를 고려합니다.
- Cleanup은 해당 실행에서 생성한 자원에만 적용합니다. 다른 작업 이미지·볼륨과 운영 및 원복 자원은 삭제하지 않습니다.
- 비신뢰 PR과 게시 또는 운영 자격증명 접근을 격리합니다. 신뢰 코드에 한해 해당 러너에서 실행하고 위험한 Docker·SSH 권한 노출을 방지합니다.

## 5. 공통 스크립트 설계 및 적용

| 도구 | 역할 |
| --- | --- |
| scripts/runner-preflight.sh | 작업 유형별 도구·버전·권한·의존성의 읽기 전용 점검 및 누락 목록 출력. 작업에 필요하지 않은 도구를 이유로 실패하지 않음 |
| scripts/runner-setup.sh | 지원 OS와 버전을 확인한 뒤 관리자 승인 범위에서 누락 패키지만 설치. 먼저 설치 계획을 표시하며 전체 OS 업그레이드·권한 확대 금지 |
| scripts/runner-cleanup.sh | 현재 실행 ID 소유의 임시 파일·Compose 자원만 정리. 운영·공유 자원 보존 |

### 사전 점검과 설치

실제 러너 계정으로 승인된 Bash 환경에서 실행합니다. `verify`는 기본 도구를,
`browser`는 Node/npm과 프로젝트가 넘긴 Chromium 바이너리를 점검합니다.
`publish`는 Docker/Compose 및 gh/jq를, `deploy`는 Docker/Compose 및 SSH
클라이언트를 점검합니다. 작업에서 추가로 필요한 항목을 `--tool`과
`--package`로 전달합니다. `--full`은 호스트 인벤토리에 사용합니다. 프로젝트
설정 단계에서 Python이나 Node를 설치한다면 그 단계 이후 같은 계정에서
앱 도구를 다시 확인합니다.

```bash
bash scripts/runner-preflight.sh verify --full --docker
bash scripts/runner-preflight.sh browser --chromium "$LOCKED_CHROMIUM" --launch-chromium
```

`--unshare`는 사용자 및 네트워크 네임스페이스의 내부 루프백을 확인합니다.
`--smoke IMAGE`는 로컬 Docker 소켓에서 이미 확보한 다이제스트 고정 BusyBox로
임시 Compose 컨테이너를 띄우고 동적 루프백 포트를 조회한 뒤 정리합니다.
독립 실행에서는 아래 정리 계약의 GitHub 실행 식별자를 지정합니다.
`MISSING`, `PERMISSION`, `NETWORK`, `ERROR`는 실패 상태이고 명시적으로
실행하지 않은 검증은 `UNVERIFIED`로 기록합니다.

`--probe-auth`에 `--github OWNER/REPO`와 필요하면 `--job-id ID`,
`--manifest ghcr.io/…@sha256:…`, `--ssh HOST`와 필요하면
`--ssh-manifest ghcr.io/…@sha256:…`를 전달합니다. 이미 설정한 CLI 인증,
Docker 자격 증명과 SSH 설정을 이용해 읽기 결과만 출력합니다. 로그 원문과
인증 응답은 폐기합니다. SSH는 비대화형으로 기존 호스트 키를 검사합니다.

설치 입력은 Debian/Ubuntu Linux x64의 정확한 `ID:VERSION_ID`와 해당 OS에서
승인한 `--package` 목록입니다. Chromium 목록은 프로젝트 잠금 버전의
Playwright OS별 필요 목록과 실제 `ldd`를 대조해 작성합니다. 예를 들어
Ubuntu 24.04에서 `libasound2t64`가 승인된 의존성이라면 다음과 같이 계획을
확인합니다.

```bash
bash scripts/runner-setup.sh --expect-os ubuntu:24.04 \
  --package libnspr4 --package libnss3 --package libasound2t64
```

관리자는 계획에 표시된 모든 신규 패키지와 의존성의 정확한 버전을
`--reviewed NAME=VERSION`으로 각각 전달한 뒤 `--apply`를 사용합니다.
적용 시점의 계획이 검토 목록과 다르거나, APT가 잠금 상태에서 만든
실제 작업 목록이 계획과 다르면 dpkg 실행 전에 중단합니다. 재시도에서
이미 설치된 검토 항목은 버전이 그대로일 때 건너뜁니다. 신규 설치가
남아 있다면 APT가 잠금을 잡은 뒤 건너뛴 항목의 버전도 다시 확인합니다.

신규 일반 파일은 `/usr/bin`, `/usr/include`, `/usr/share/doc`,
`/usr/share/man` 아래에만 추가할 수 있습니다. 공유 디렉터리는 현재
일반 디렉터리로 존재할 때 그대로 사용합니다. 기존 파일, 실제로는
사라졌지만 dpkg가 소유한 경로, 우회 또는 권한 재정의 경로, 중복 파일,
링크와 특수 파일은 거부합니다. D-Bus 서비스 정의 및 시스템 서비스
설정 경로는 허용 범위 밖입니다.
`Replaces`, `Breaks`, `Conflicts`, maintainer script 또는 trigger를
선언하는 패키지는 별도 관리자 설치 절차가 필요합니다.
기존 시스템 APT hook과 dpkg trigger의 영향은 관리자 검토 범위이며,
이 스크립트는 Ubuntu needrestart에 목록 표시 모드를 요청합니다.
실행 중 호스트의 파일과 패키지 관리자 설정을 다른 관리 작업에서
변경하지 않습니다. Docker 설치, OS 업그레이드 및 러너 재등록은 별도 절차입니다.

### 실행별 Compose 자원

`runner-cleanup.sh init --docker`는 `GITHUB_REPOSITORY`, `GITHUB_RUN_ID`,
`GITHUB_RUN_ATTEMPT`, `GITHUB_JOB`와 연결된 Docker 데몬을 기록하고
Linux `/tmp`에 실행 디렉터리를 만듭니다. 무작위 접미사가 같은 job 이름을
공유하는 매트릭스 실행을 구분합니다. Compose 입력 파일을 이 디렉터리에
두고 디렉터리 basename을 `docker compose --project-name`에 전달합니다.
Compose가 부여하는 프로젝트 라벨에 더해, 이 실행에서 생성하는 서비스,
네트워크, 이름이 지정된 볼륨 각각에 `io.mntfree.runner.scope`를
같은 basename으로 지정합니다. Compose 기본 볼륨 이름을 사용합니다.
동적 포트는 `127.0.0.1::8080`처럼 요청하고 `docker compose port SERVICE 8080`으로
할당값을 읽습니다. 다른 실행의 서비스나 볼륨을 이 범위에 연결하지 않습니다.

```bash
scope=$(bash scripts/runner-cleanup.sh init --docker)
project=${scope##*/}
# 같은 scope와 project를 스모크 단계와 always() 정리 단계에 전달합니다.
bash scripts/runner-cleanup.sh cleanup "$scope"
bash scripts/runner-cleanup.sh cleanup "$scope" --apply
```

Docker를 쓰지 않는 작업은 `init`을 호출해 파일 디렉터리만 등록합니다.
템플릿 CI 스모크는 `MNTFREE_SCOPE_JOURNAL`로 임시 디렉터리를 기록하고,
정상 종료나 테스트 실패 후에도 `always()` 단계에서 기록을 다시 확인합니다.
잡이 강제 종료돼 정리 단계까지 실행되지 않으면 같은 Linux 계정과 실행
식별자로 기록에 있는 scope만 정리합니다.
정리는 기본적으로 계획을 표시합니다. 적용 시 같은 UID·실행·시도·job·
데몬을 확인하고 두 라벨이 일치하는 자원만 삭제합니다. 다른 컨테이너가
사용 중인 네트워크나 볼륨은 그대로 두고 실패를 반환합니다. 일부 삭제에
실패하면 소유 기록을 남겨 동일한 실행 식별자로 재시도합니다. 이미지,
인증 파일 및 등록 경로는 정리 대상에 포함하지 않습니다.

## 6. 저장소별 Cloud 환경

정상 환경은 다시 만들지 않고 공유 환경과 달라진 부분만 확인합니다.
- 실제 런타임 버전, 의존성 선언과 잠금 파일을 먼저 확인합니다. Install Script에서 필수 도구·라이브러리와 버전을 점검하고 누락분만 설치합니다. 호환되는 기존 설치는 유지합니다.
- Start Skill에 작업 경로, 공통 지침, 서비스 시작·준비 확인과 검증 명령을 기록합니다. 새 작업에서 프로세스를 다시 시작하고 대표 요청이나 테스트로 재사용을 확인합니다.
- 합성 데이터, 임시 DB·계정과 격리 자원을 사용합니다. 운영 자격과 금융 API 키를 불필요하게 등록하지 않습니다. 도구별 설정과 공통 실행 명령을 구분합니다.
- 실행별 Compose 프로젝트, 포트, 임시 파일과 테스트 자원을 분리하고 해당 실행 소유 자원만 정리합니다. Cloud 성공과 별도로 실제 CD 서비스 계정과 systemd 보호 설정에서 도구·경로·권한을 확인합니다.
