# 개발 가이드

1. 요청 링크, 목적, 완료 기준, 담당자, 변경할 저장소·환경, 예상 소요 시간과 의존성을 기록합니다. 운영 접근·외부 연동처럼 별도 확인이 필요한 범위와 일정 변경을 공유합니다.
2. [AGENTS.md](../../AGENTS.md)에서 작업 관련 문서만 골라 읽습니다. 기존 구현과 공통 모듈을 재사용합니다. 주요 아키텍처 또는 스택 변경은 영향, 대안, 호환성과 운영 비용을 정리하여 사전 승인을 받습니다.
3. 작업 브랜치에서 필요한 범위만 변경합니다. 코드 변경과 관련 요구사항·설계·API·DB 문서 현행화를 동일 PR에 포함합니다.
4. [테스트](testing-guide.md)에 따라 검증하고 독립 검수에 넘깁니다. [Git 절차](git-workflow.md)로 병합하며 배포가 있으면 [CI/CD 절차](cicd.md)를 적용합니다.

완료 기준은 수락 기준별 검증, 현재 PR head의 CI·독립 검수, 관련 문서 갱신, 배포 및 원복 영향 기록입니다. 실행 결과와 미검증 범위는 PR에 각각 명시합니다.

## 에이전트 지침을 읽는 위치

공통 지침과 작업별 참조는 루트 [AGENTS.md](../../AGENTS.md)에서 관리합니다. 저장소 루트에서 시작하고 도구에 지침이 로드됐는지 확인합니다. 로드되지 않았다면 공통 파일을 직접 읽도록 요청합니다.

| 도구 | 프로젝트 지침 |
| --- | --- |
| Codex | 루트 `AGENTS.md`를 읽습니다. 같은 위치의 `AGENTS.override.md`가 우선합니다. [Codex 공식 안내](https://learn.chatgpt.com/docs/agent-configuration/agents-md) |
| Claude Code | 루트 `CLAUDE.md`가 `@AGENTS.md`를 가져옵니다. v2.1.277 이상은 프로젝트용 Claude 지침이 없을 때 직접 로드할 수도 있습니다. [Claude Code 공식 안내](https://code.claude.com/docs/en/memory#agentsmd) |
| Cursor | 루트 `AGENTS.md`를 읽습니다. [Cursor Rules](https://cursor.com/docs/context/rules), [Cursor 지원 답변](https://forum.cursor.com/t/one-time-guided-setup-during-onboarding/163495/6) |
| Gemini CLI | 루트 `GEMINI.md`가 `@./AGENTS.md`를 가져옵니다. [Gemini CLI 공식 안내](https://geminicli.com/docs/cli/gemini-md/) |
| Google Antigravity | 워크스페이스에서 저장소 루트까지 `AGENTS.md`를 읽습니다. [Antigravity 공식 안내](https://antigravity.google/docs/rules/) |
