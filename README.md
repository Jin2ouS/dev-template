# MnTfree AI 공통 개발 템플릿

MnTfree 신규 서비스에 공통 개발 표준, 에이전트 지침, PR 양식, 비배포 CI를 제공합니다.

## 신규 서비스 시작

1. GitHub의 **Use this template → Create a new repository**에서 소유자, 저장소 이름, 공개 범위를 확인하고 생성합니다. 기본 옵션은 템플릿의 기본 브랜치 파일을 복제합니다. 새 저장소는 자체 커밋 이력으로 시작하며, 이후 템플릿 변경은 자동 반영되지 않습니다. [GitHub 템플릿 사용 안내](https://docs.github.com/en/repositories/creating-and-managing-repositories/creating-a-repository-from-a-template)
2. 새 저장소를 클론하고 이 README에 서비스 목적, 담당자, 개발 환경, 설치·실행·테스트 명령과 운영 문서 위치를 적습니다. 루트 `AGENTS.md`는 공통 지침으로 사용하고 서비스별 지침과 충돌하지 않도록 연결합니다.
3. 앱에 맞는 스택과 환경을 선택합니다. 로컬·격리 환경에서 사용할 합성 데이터를 준비하고, 로그인·외부 연동·영구 데이터가 있으면 서비스 문서에 검증과 복구 방법을 기록합니다. 설정 예시에는 키 이름과 설명용 값만 씁니다.
4. 첫 작업 브랜치에서 앱 테스트를 추가하고 PR을 열어 [공통 개발 표준](docs/development-standard.md)에 따라 독립 검수와 CI를 진행합니다. Actions에서 해당 PR의 실행 결과를 확인합니다.

## 템플릿 CI

기본 CI는 push와 PR에서 필수 템플릿 파일 여섯 개가 비어 있지 않은지 확인하고, 해당 파일의 전체 내용에서 Git의 기본 공백 오류와 충돌 표식을 검사합니다. GitHub 호스팅 러너에서 읽기 권한으로 실행하며 배포 단계나 운영 시크릿을 사용하지 않습니다.

로컬에서는 저장소 루트의 Bash에서 아래 명령을 실행합니다. 커밋 전에는 검사할 파일을 먼저 스테이징합니다.

```bash
files=(README.md AGENTS.md docs/development-standard.md .gitignore .github/pull_request_template.md .github/workflows/ci.yml)
for file in "${files[@]}"; do
  test -s "$file" || { printf '파일이 없거나 비어 있습니다: %s\n' "$file"; exit 1; }
done
empty_tree="$(git hash-object -w -t tree --stdin </dev/null)"
git -c core.whitespace=blank-at-eol,blank-at-eof,space-before-tab diff --cached --check "$empty_tree" -- "${files[@]}"
```

서비스 팀은 사용하는 언어의 정적 검사, 단위·통합 테스트, 빌드를 추가하고 로그인·권한·DB 마이그레이션·주문처럼 해당 서비스에서 위험이 큰 경로의 회귀 테스트를 연결합니다. 기본 검사는 앱 동작을 실행하지 않습니다.
MnTfree AI development standards and project template
