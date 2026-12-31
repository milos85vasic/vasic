---
doc: cv
title: Curriculum Vitae — Miloš Vasić
role: AI Engineer / Software Engineer
contact:
  email: milos85vasic@gmail.com
  site: https://milosvasic.ru
  company: https://digital.vasic.dev
  github_orgs:
    - https://github.com/vasic-digital
    - https://github.com/HelixDevelopment
    - https://github.com/Server-Factory
sources:
  - _analysis/content-briefs/*.md
  - _analysis/content-briefs/_TECH-STACK.md
note: Skills and projects are evidence-based (repository READMEs + analysis). Experience and Education are sourced verbatim from the candidate's own verified record at milosvasic.ru/README.md — real employers, roles, and dates; nothing fabricated (Constitution §11.4.6).
---

# Miloš Vasić

**AI 엔지니어 — LLM 인프라, 자율 에이전트, 그리고 이를 신뢰할 수 있게 만드는 거버넌스**

- 이메일: milos85vasic@gmail.com
- 웹: https://milosvasic.ru · https://digital.vasic.dev
- GitHub: vasic-digital · HelixDevelopment · Server-Factory

---

## 요약

AI/소프트웨어 엔지니어로, 멀티 프로바이더 LLM 인프라와 자율 에이전트부터 이를 검증하고 신뢰성을 확보하는 QA 및 거버넌스 레이어까지 엔드 투 엔드로 구축합니다. 저는 데모를 배포하지 않습니다. 플랫폼을 배포합니다. 15년 이상의 전문 엔지니어링 경력(2009년부터)을 바탕으로 모바일 SDK, 실시간 하드웨어 통합, 분산 백엔드 등 다양한 분야를 아우르며 한 가지 목표에 집중하고 있습니다. 바로 대규모 자율 AI 개발의 신뢰성을 확보하는 것입니다.

저는 모놀리식 시스템이 아닌 '함대’를 설계합니다. 수십 개의 작은 독립 모듈로 구성된 대규모 제품 애플리케이션으로, 각 모듈은 공유된 엔지니어링 Constitution을 계승하며, 허위 없이 증거 기반으로 검증되는 엄격한 QA 프로세스를 거칩니다. 주요 언어는 Go이며, Kotlin/KMP, TypeScript/React, Python, Swift, Shell 등을 사용합니다. 기계적으로 강제되는 핵심 원칙은 단 하나입니다. '실제 사용자가 사용할 수 있고, 이를 증명할 증거가 확보되었을 때만 기능이 완료되었다고 간주한다.’

**제 강점:** 연구 아이디어로 시작된 AI 역량을 거버넌스가 적용되고, 자가 검증되며, 프로덕션 수준의 시스템으로 발전시키는 능력입니다. 각 모델이 실제로 작동한다는 증거를 확보하기 전까지는 신뢰하지 않는 LLM 라우팅, 추측 대신 토론과 합의를 통해 결론을 도출하는 에이전트, 맥락을 잃지 않는 메모리와 RAG 레이어, 그리고 '테스트가 통과했다’는 말이 결코 '기능이 작동하지 않는다’는 의미가 되지 않도록 설계된 전체 생태계입니다.

## 핵심 역량

- **AI / LLM 시스템:** 멀티 프로바이더 LLM 추상화(40개 이상 프로바이더), MCP 도구 통합, RAG, vector 데이터베이스 및 embeddings, 에이전트 오케스트레이션(헤드리스 CLI 에이전트, 그래프 워크플로우, 다중 라운드 토론/합의), 플래닝(HiPlan/MCTS/Tree-of-Thoughts), LLMOps, 벤치마킹(SWE-bench/HumanEval/MMLU), LLM 검증, 방어적 LLM 가드레일, 컴퓨터 비전 + LLM 비전.
- **백엔드 엔지니어링:** Go(Gin), gRPC + Protobuf, HTTP/3(QUIC), WebSocket, 분산 시스템(TLA+ 형식 명세 포함), 고처리량 REST 서비스 및 동시성 워커.
- **데이터:** PostgreSQL, SQLite, SQLCipher(저장 데이터 암호화), Redis, Neo4j, ClickHouse, 객체 스토리지(MinIO/S3/GCS/Azure).
- **프론트엔드 / 크로스 플랫폼:** TypeScript/React(Tailwind, Redux Toolkit, i18next), Angular, Electron, React Native, Kotlin Multiplatform, Android/Android TV(Kotlin), iOS(Swift), Tauri/Rust.
- **인프라 / DevOps:** Docker & Compose, Kubernetes + Helm, Prometheus + Grafana, OpenTelemetry, QEMU/Libvirt/Parallels; CI/CD via GitHub Actions, Gradle, Make.
- **QA / 품질 엔지니어링:** 허위 없는 증거 기반 QA(HelixQA), 변이 게이트가 적용된 챌린지 하네스, `go test -race`, 시각적 회귀 테스트, ADB 디바이스 테스트, SonarQube, 보안 스캐닝(semgrep/gosec/trivy/snyk/gitleaks/nancy).
- **엔지니어링 거버넌스:** Constitution-as-submodule; 상속 및 전파 게이트; 140개 이상의 레포지토리에서 적용되는 문서화/커버리지 규율.

## 주요 프로젝트

### 거버넌스 및 품질 보증
- **HelixConstitution** — Git 서브모듈로 배포되어 140개 이상의 저장소에 상속되는 범용 엔지니어링 규칙집: 엔지니어링 법규가 코드처럼 배포되고 버전 고정됩니다. 하나의 서브모듈 업데이트로 전체 시스템의 규칙이 한 번에 업그레이드되며, 전파 게이트는 모든 종속 저장소를 대상으로 필수 조항을 문자 그대로 검색합니다. 각 게이트는 게이트 자체가 허점이 아님을 증명하는 변형 메타 테스트와 짝을 이룹니다. 이는 "사람들이 따르기 원하는 모범 사례"를 상속 가능하고, 감사 가능하며, 기계적으로 강제되는 반블러핑 법규로 전환합니다.
- **HelixQA** — 한 가지 타협 없는 원칙에 기반한 반블러핑 품질 보증 오케스트레이션(Go): 기준은 "테스트 통과"가 아니라 "사용자가 기능을 실제로 사용할 수 있느냐"입니다. 서면 YAML 테스트 뱅크와 완전 자동화된 LLM 및 비전 기반 QA 세션을 실행하여 실제 앱을 열고, 문서화된 모든 기능을 검증하며, Android/Android TV/Web/데스크톱 전반에 걸쳐 문서화되지 않은 버그를 탐지합니다. 또한 런타임 증거(스크린샷, 로그캣, 영상, 스택 트레이스)와 AI 수정 준비 완료 티켓이 확보되지 않으면 PASS 점수를 부여하지 않습니다.

### AI 개발 및 LLM 인프라
- **HelixAgent** — 단일 모델을 신뢰하지 않는 프로덕션급 LLM 앙상블 서비스(Go/Gin): 여러 제공업체에 프롬프트를 분산하고, 구조화된 다중 라운드 토론(제안 → 비판 → 검토 → 종합)을 진행하며, 실시간 검증 점수를 기반으로 라우팅하고 우아한 폴백을 제공합니다. 모든 기능은 고가용성 데이터 레이어, 관측 가능성, 안전장치를 갖춘 OpenAI 호환 API 뒤에서 운영됩니다. *Go, Gin, PostgreSQL, Redis, Prometheus/Grafana/OpenTelemetry, MCP, Neo4j/ClickHouse/Kafka.*
- **HelixCode** — SSH로 관리되는 워커 클러스터에서 작업을 지능적이고 의존성 인식형 태스크로 분할하는 분산 AI 개발 플랫폼: 작업이 중단되더라도 체크포인트와 롤백을 통해 데이터 손실이 발생하지 않습니다. 하드웨어 인식 모델 선택과 REST/CLI/TUI/MCP 기반의 전체 계획/빌드/테스트/리팩터링 라이프사이클을 지원합니다. *Go, Gin, PostgreSQL, Redis, SSH, MCP, llama.cpp/Ollama.*
- **HelixLLM** — 하나의 바이너리, 여섯 가지 배포 모드: OpenAI 및 Anthropic 호환 추론을 지원하는 HTTP/3 기반으로 노트북부터 다중 호스트 클러스터까지 확장 가능하며, 로컬 llama.cpp 추론(CUDA/Metal/ROCm)과 자동 검색 및 검증 점수 기반 클라우드 폴백 체인을 제공합니다. 항상 로컬 모델로 안전하게 폴백됩니다. *Go, HTTP/3 QUIC, gRPC/SSE/Kafka, llama.cpp.*
- **LLMProvider / LLMOrchestrator / LLMsVerifier** — LLM 인프라의 중추: 43개 제공업체를 아우르는 단일 인터페이스에 서킷 브레이커, 상태 모니터링, 지터 백오프 재시도, 정직한(하드코딩된 폴백 없는) 모델 검색 기능을 탑재했습니다. 하이브리드 파이프+파일 프로토콜을 통해 헤드리스 CLI 에이전트(OpenCode, Claude Code, Gemini, Junie, Qwen Code)를 생성하고 제어하는 스레드 안전 제어 플레인입니다. 또한 "내 코드를 보시나요?"라는 필수 게이트를 통과한 모델만 사용 가능 또는 내보내기 가능한 것으로 표시하는 검증 진실 공급원입니다.
- **HelixMemory / HelixSpecifier** — 네 가지 최상급 백엔드(Mem0, Cognee, Letta, Graphiti)를 단일 인터페이스로 통합한 통합 인지 메모리 엔진으로, 병렬 검색과 교차 소스 재랭킹을 지원합니다. 또한 작업 규모에 맞게 자체 의례를 조정하고 다중 에이전트 토론으로 사양을 뒷받침하는 사양 주도 개발 퓨전 엔진입니다.
- **HelixTrack** — 자유 세계의 JIRA + Confluence 대체 솔루션(Helix-Track 라인의 플래그십): HTTP/3 기반의 통합 액션 라우팅 API를 갖춘 Go 마이크로서비스로, 저장 시 암호화(SQLCipher)와 네이티브 Web/데스크톱/Android/iOS 클라이언트를 지원합니다.

### 제품급 도구 (vasic-digital utils)
- **Catalogizer** — 멀티 프로토콜, 암호화, 자가 호스팅 가능한 미디어 컬렉션 관리 시스템 (Go/Gin + React). 불안정한 네트워크 스토리지에도 견고하며, 21개의 재사용 가능한 서브모듈로 구축됨.
- **Courses-Creator** — 마크다운-투-비디오 AI 강의 파이프라인(TTS 포함) 및 데스크톱/모바일/웹 플레이어 지원.
- **VisionEngine** — 컴퓨터 비전 + 멀티 프로바이더 LLM 비전 UI 인식 및 내비게이션 그래프 통합.
- **DocProcessor** · **Docs Chain** · **Herald** · **task_bridge** · **Vasic Digital 재사용 모듈 스위트** — QA 기능 매핑, 콘텐츠 해시 기반 문서/DB 동기화, 자연어 알림, 작업/보드 동기화, `digital.vasic.*` 표준 라이브러리 세트.

### 인프라 자동화 (Server Factory)
- **Mail Server Factory** — 선언형 JSON 기반으로 12개 연결 유형 및 25개 Linux 배포판에 걸쳐 완전 프로비저닝된 도커화 메일 서버 구축. 439개 테스트 통과 및 SonarQube 게이트 클린 상태 보고.
- **Server Factory 코어 프레임워크**, **Qemu-Utils**, **Parallels-Utils** — 공유 프로비저닝 엔진 및 VM 이미지 툴링.

## 언어 및 도구 (간략 목록)

Go · Kotlin · Kotlin Multiplatform · TypeScript · JavaScript · Python · Swift · Java · Rust · Shell · PL/pgSQL · TLA+ · Gin · gRPC · HTTP/3 · React · Angular · Electron · React Native · PostgreSQL · SQLite · SQLCipher · Redis · Neo4j · ClickHouse · Docker · Kubernetes · Prometheus · Grafana · OpenTelemetry · QEMU · GitHub Actions · Gradle · Make

## 경력

*2009년부터 소프트웨어 엔지니어로서 기획, 개발, 팀 리딩, 배포에 이르는 전체 개발 생명주기를 수행해 왔습니다. 연대기는 지원자의 검증된 기록에 따라 역순으로 기술되었습니다.*

- **안드로이드 AOSP 엔지니어 (계약직) — 스보드 인더스트리**카자흐스탄, 원격 근무 · 2025년 - 현재. Android 15(AOSP) 기반 운영체제 프로젝트: 시스템 이미지 및 빌드 구성부터 권한 있는 시스템 앱과 서비스에 이르기까지 OS 전체 커스터마이징. VPN 및 보안 통합, 디바이스 프로비저닝, HelixOTA를 통한 무선(OTA) 시스템 업데이트 제공(A/B update_engine 이미지, AVB/dm-verity, 단계적 롤아웃). *기술: AOSP 15, Android platform, Kotlin, Java, Go, SELinux, VPN, OTA, ADB.*
- **소프트웨어 엔지니어(계약직, 파트타임) — Increment Loop** (incrementloop.com), 세르비아 베오그라드 · 2023년 9월 – 현재. 유노(Yuno) 애플리케이션 개발. *기술: 안드로이드, Kotlin.*
- **모바일 개발자 (React Native) — 젤라또**, 오슬로, 노르웨이 (원격) · 2022.07 – 2023.07. React Native 모바일 개발. *기술: React Native, TypeScript.*
- **SDK 개발자, 스태프 소프트웨어 엔지니어 — Harness** (harness.io), 세르비아 베오그라드 · 2021.05 – 2022.07. 주요 모바일 플랫폼 전반과 그 외 환경에서 기능 플래그 SDK 제품군의 리드 개발자; 고객 및 파트너사로 AWS, Google 및 은행권 포함. 공통 평가 엔진과 플랫폼별 관용적 API를 갖춘 SDK들을 출시; 7개 언어와 4개 패키지 생태계에 걸친 릴리스 엔지니어링 총괄. *기술: 안드로이드, iOS, Flutter, React Native, TypeScript, JavaScript, 자바, Kotlin, Swift, Go, Ruby.*
- **리드 안드로이드 개발자 — Enreach (구 Summa)**베오그라드, 세르비아 · 2020.02 – 2021.05. 유럽의 클라우드 텔레포니 및 통합 커뮤니케이션 소프트웨어 그룹인 Enreach에서 안드로이드 개발을 주도함. *기술: Android, Kotlin, Java.*
- **모바일 개발 총괄 (계약직, 파트타임) — TN-TECH** (tn-tech.co.rs), 노비사드, 세르비아 · 2017년 3월 – 현재. 글로벡스 데이터(캐나다, 스위스)를 위한 보안 메시징, 메일 및 스위트 클라이언트(세큐어: 세큐어메신저, 세큐어메일, 세큐어스위트) 및 버스라이드 플랫폼의 모바일 클라이언트 개발. *기술: Android, Java, Kotlin, C++, Qt.*
- **소프트웨어 엔지니어 — Leica Geosystems** (leica-geosystems.com), 헤어브루크, 스위스 · 2019.05 – 2020.01. Leica 3D 레이저 스캐너용 Android 및 iOS 앱: Bluetooth 및 Wi-Fi를 통한 실시간 하드웨어 통신, 데이터 처리 및 동기화; 파트너: Autodesk. 기존 태블릿 애플리케이션에 스마트폰 지원 추가; 결함 수정 및 코드베이스 최적화. *기술: Android, iOS, Java, Kotlin, Swift, C++.*
- **안드로이드 SDK 개발자 — Bosch** (bosch.rs), 베오그라드, 세르비아 · 2016.04 – 2018.01. 커넥티드 비히클 SDK: OBD2 버스와의 실시간 Bluetooth 통신 및 고성능 데이터 처리·영속성 구현. *기술: 안드로이드, 자바.*
- **안드로이드 팀 리드 — Deploy Inc.**, 베오그라드, 세르비아 · 2014년 9월 – 2016년 4월. 안드로이드 팀을 이끌었습니다. *기술: 안드로이드, 자바.*
- **시니어 소프트웨어 엔지니어, 모바일 팀 — youngculture AG**베오그라드, 세르비아 (youngculture AG, 취리히 소속) · 2013.03 – 2014.07. Swisscom TV 안드로이드 클라이언트 (2013.03–11), 프로젝트 리더로부터 '대체 불가능한 팀원'이라는 평가를 받음. Feller KNX 및 zeptrion (2013.12–2014.06, Sophisticode AG와 협업): 두 iOS 앱을 안드로이드로 포팅, 기한 내 완료. 또한 모바일 EEG 시스템을 위한 최초의 모바일 안드로이드 앱 개발에 기여 (mBrainTrain Smarting, 2013). *기술: Android, Java, MVC.*
- **시니어 개발자, 안드로이드 및 웹 — 테크니콤 솔루션즈**베오그라드, 세르비아 · 2010년 11월 – 2013년 3월. 세르비아 및 영국 주요 클라이언트 프로젝트의 리드 개발자: 세르비아 미디어용 안드로이드 앱 및 웹 프로젝트 개발. *기술: Android, Java, Web.*
- **창업자, 자영업자 — 레드 엘프**, 베오그라드, 세르비아 · 2020년 4월 ~ 현재. 오픈소스 안드로이드 및 모바일 툴링 (Android-Toolkit 등). *기술: Kotlin, 안드로이드.*
- **오픈소스 / 자체 조직**— HelixTrack, Server Factory (Mail Server Factory, Parallels-Utils, Qemu-Utils), 그리고 Vasic Digital (Android-Toolkit, Network-Binder)는 위 'Selected projects' 섹션에 자세히 설명되어 있습니다.

## 출판물

- **『Fundamental Kotlin』** — 개인 출판, 최신 개정판 2022년 9월 출간(『Fundamental Kotlin』 3판). 또한 Packt 출판사(영국)를 통해 집필.

## 학력

- **현대 정보기술학 석사(M.Sc)** — 세르비아 베오그라드 Singidunum 대학교 · 2014년.
- **정보컴퓨팅학 학사(B.Sc)** — 세르비아 베오그라드 Singidunum 대학교 · 2008년.

