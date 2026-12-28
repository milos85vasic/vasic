#!/usr/bin/env python3
"""Build the AI Engineer CV (English, static 3-page PDF).  Reuses build.py's helpers and the career engine's
miloscv.cls + HR/ATS gate read-only; writes assets/milosvasic.ru/static/cv/Milos_Vasic_CV_AI_Engineer_EN.pdf.
Facts: _content/career/profile.yaml (verified record), the approved chronology of the Android CV (build.py),
and the architecture diagrams captured from the candidate's own product pages."""
from __future__ import annotations

import argparse
import sys
import time
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import build as B  # noqa: E402
from build import HERE, NAME, EMAIL, SITE1, SITE2, t, link, section, compile_pdf  # noqa: E402

TITLE = "AI Engineer: LLM Infrastructure and Autonomous Agents"
OUT_NAME = "Milos_Vasic_CV_AI_Engineer_EN.pdf"

SUMMARY = [
    "AI engineer who builds AI-development systems end to end: multi-provider LLM infrastructure, autonomous agents, "
    "memory and RAG layers, and the QA and governance that keep them honest. 16+ years of professional engineering "
    "(since 2009) in mobile SDKs, real-time hardware integration and distributed Go backends now converge on one focus: "
    "making autonomous AI development trustworthy at scale.",
    "Architect of fleets, not monoliths: product applications built on dozens of small, decoupled, independently tested "
    "modules, each inheriting a shared engineering constitution and verified by an anti-bluff, evidence-gated QA "
    "discipline. A feature is done only when a real user can use it and captured evidence proves it.",
]
METRICS = ("140+ repositories under one constitution  |  43 LLM providers behind one interface  |  "
           "33 evidence-backed products  |  16+ years")

SKILLS = [
    ("AI and LLM systems", "multi-provider LLM abstraction (43 providers), MCP tool integration, RAG, vector databases "
     "and embeddings, agent orchestration (headless CLI agents, graph workflows, multi-round debate and consensus), "
     "planning (HiPlan, MCTS, Tree-of-Thoughts), LLMOps, benchmarking (SWE-bench, HumanEval, MMLU), LLM verification, "
     "guardrails, computer vision and LLM vision, local inference (llama.cpp, Ollama)"),
    ("Backend", "Go (Gin), gRPC and Protobuf, HTTP/3 (QUIC), WebSockets, REST, distributed systems including TLA+ "
     "specifications, high-throughput concurrent services; Python, Java and Kotlin (Spring Boot)"),
    ("Data", "PostgreSQL, SQLite, SQLCipher, Redis, Neo4j, ClickHouse, Apache Kafka, MinIO, S3, GCS, Azure Blob"),
    ("Infrastructure", "Docker and Compose, Kubernetes and Helm, Prometheus, Grafana, OpenTelemetry, QEMU, Libvirt, "
     "CI/CD with GitHub Actions, Gradle and Make"),
    ("Quality and governance", "anti-bluff evidence-gated QA, mutation-tested gates, go test -race, visual "
     "regression, ADB device testing, SonarQube, Semgrep, gosec, Trivy, Snyk, Gitleaks; constitution-as-submodule "
     "inheritance across a 140+ repository fleet"),
    ("Also", "Android (Kotlin, Java, AOSP 15), Kotlin Multiplatform, Flutter, React Native, iOS (Swift), TypeScript, "
     "React, Angular, Electron, Tauri. Claude, GitHub Copilot, DeepSeek, Qwen. Serbian (native), English (fluent), "
     "Russian (basic)"),
]

# (role, employer, location, period, bullet, tech)
EXPERIENCE = [
    ("Android AOSP Engineer (contract)", "Svord Industries", "Kazakhstan, remote", "2025 - Present",
     "Android 15 (AOSP) base operating-system project: full OS customisation, system apps and services, VPN and "
     "security integration, provisioning and OTA delivery with HelixOTA (A/B images, AVB, staged rollouts).",
     "AOSP 15, Kotlin, Java, Go"),
    ("Software Engineer (contract, part-time)", "Increment Loop", "Belgrade, Serbia", "09/2023 - Present",
     "Engineering the Yuno Android application in Kotlin.", "Android, Kotlin"),
    ("Founder, AI platforms", "Vasic Digital and HelixDevelopment", "Belgrade, Serbia", "Open source",
     "Design and build of the Helix family of LLM, agent, memory and QA platforms and the shared constitution that "
     "governs 140+ repositories (see Selected AI projects).",
     "Go, Gin, PostgreSQL, Redis, MCP, llama.cpp, Kotlin, TypeScript"),
    ("Mobile Developer (React Native)", "Gelato", "Oslo, Norway (remote)", "07/2022 - 07/2023",
     "Mobile development in React Native.", "React Native, TypeScript"),
    ("SDK Developer, Staff Software Engineer", "Harness", "Belgrade, Serbia", "05/2021 - 07/2022",
     "Lead developer of the Feature Flag SDK family across Android, iOS, Flutter, React Native and server runtimes "
     "(customers and partners included AWS, Google and banks); shared evaluation engine, release engineering over "
     "seven languages and four package ecosystems.",
     "Kotlin, Java, Swift, TypeScript, Go, Ruby"),
    ("Lead Android Developer", "Enreach (formerly Summa)", "Belgrade, Serbia", "02/2020 - 05/2021",
     "Led Android development at the European cloud-telephony and unified-communications software group.",
     "Android, Kotlin, Java"),
    ("Head of Mobile Development (contract, part-time)", "TN-TECH", "Novi Sad, Serbia", "03/2017 - Present",
     "Secure messaging, mail and suite clients for Globex Data (Canada, Switzerland) and the BusRide mobile client.",
     "Android, Java, Kotlin, C++, Qt"),
    ("Software Engineer", "Leica Geosystems", "Heerbrugg, Switzerland", "05/2019 - 01/2020",
     "Android and iOS apps for 3D laser scanners: real-time hardware communication, data processing and "
     "synchronisation; partner Autodesk.", "Android, iOS, Kotlin, Swift, C++"),
    ("Android SDK Developer", "Bosch", "Belgrade, Serbia", "04/2016 - 01/2018",
     "Connected Vehicles SDK: real-time Bluetooth communication with the OBD2 bus, high-performance data processing "
     "and persistence.", "Android, Java"),
    ("Android Team Lead", "Deploy Inc.", "Belgrade, Serbia", "09/2014 - 04/2016", "Led the Android team.",
     "Android, Java"),
    ("Senior Software Engineer", "youngculture AG", "Belgrade, Serbia (for youngculture AG, Zurich)",
     "03/2013 - 07/2014",
     "Swisscom TV and Feller KNX/zeptrion Android clients; contributed to the first mobile Android app for mobile EEG "
     "(mBrainTrain).", "Android, Java"),
    ("Senior Developer, Android and Web", "Tehnicom Solutions", "Belgrade, Serbia", "11/2010 - 03/2013",
     "Lead developer on client projects in Serbia and the United Kingdom.", "Android, Java, Web"),
]

# (name, url, text)
PROJECTS = [
    ("HelixAgent", "https://github.com/HelixDevelopment/HelixAgent",
     "Ensemble LLM service that trusts no single model: fans a prompt across providers, runs multi-round debate "
     "(Proposal, Critique, Review, Synthesis), routes by live verification scores behind an OpenAI-compatible API. "
     "Go, Gin, PostgreSQL, Redis, OpenTelemetry, Neo4j, ClickHouse, Kafka."),
    ("HelixLLM", "https://github.com/HelixDevelopment/HelixLLM",
     "One binary, six deployment modes: OpenAI- and Anthropic-compatible inference over HTTP/3, local llama.cpp "
     "(CUDA, Metal, ROCm) and a verification-scored cloud fallback chain that always degrades to a local model."),
    ("HelixCode", "https://github.com/HelixDevelopment/HelixCode",
     "Distributed AI development platform: dependency-aware tasks over an SSH worker fleet, checkpoint and rollback, "
     "hardware-aware model selection; REST, CLI, TUI and MCP."),
    ("LLMProvider, LLMOrchestrator, LLMsVerifier", "https://github.com/vasic-digital/LLMProvider",
     "The LLM spine: one interface over 43 providers with circuit breakers and honest model discovery; a control "
     "plane driving headless CLI agents (OpenCode, Claude Code, Gemini, Qwen Code); and a verifier whose "
     "``Do you see my code?'' gate marks only proven models usable."),
    ("HelixMemory and HelixSpecifier", "https://github.com/HelixDevelopment/HelixMemory",
     "Cognitive memory fusing Mem0, Cognee, Letta and Graphiti behind one interface with cross-source re-ranking; "
     "spec-driven development scaled to the size of the work and backed by multi-agent debate."),
    ("HelixQA", "https://github.com/HelixDevelopment/HelixQA",
     "Anti-bluff QA in Go: YAML test banks and autonomous LLM-and-vision sessions drive real Android, Android TV, "
     "Web and Desktop apps and refuse to PASS without captured evidence (screenshots, logcat, video)."),
    ("HelixConstitution", "https://github.com/HelixDevelopment/HelixConstitution",
     "Engineering rulebook shipped as a Git submodule and inherited by 140+ repositories; propagation gates are "
     "each paired with a mutation test proving the gate is not a sham."),
    ("VisionEngine", "https://github.com/vasic-digital/VisionEngine",
     "Computer vision plus multi-provider LLM-vision UI perception with navigation graphs."),
    ("HelixOTA", "https://github.com/HelixDevelopment/ota",
     "Zero-brick over-the-air updates: Go control plane, Kotlin/KMP device agent, A/B update_engine with AVB, staged "
     "rollouts; first target Android 15."),
]


def render() -> str:
    o = [r"\DocumentMetadata{lang=en,pdfversion=1.7,tagging=on}",
         r"\def\milosscript{latin}\def\milosaccent{1F6FEB}\def\miloslang{en}",
         r"\documentclass{miloscv}", r"\usepackage{graphicx}",
         r"\geometry{left=17mm,right=17mm,top=11mm,bottom=13mm}\small\setlength{\parskip}{1pt}",
         rf"\milosdoclabel{{{t(NAME + ' - AI Engineer')}}}",
         rf"\milosdoctitle{{{t(NAME + ' - AI Engineer - CV')}}}",
         r"\milosdocsubject{Curriculum vitae: AI engineering, LLM infrastructure, autonomous agents, RAG, MCP}",
         r"\milosdockeywords{AI engineer, LLM, agents, RAG, MCP, Go, multi-agent, LLMOps, vector database}",
         rf"\milosdocauthor{{{t(NAME)}}}", r"\milospdflang{en}", r"\begin{document}",
         r"{\Huge\bfseries " + t(NAME) + r"}\par\vspace{1.4pt}",
         r"{\large\bfseries\color{milosaccent} " + t(TITLE) + r"}\par\vspace{2pt}",
         r"{\small\color{milosmuted}\milosnohyphens Belgrade, Serbia \textperiodcentered\ Remote (EU) "
         r"\textperiodcentered\ Email: " + link(EMAIL, "mailto:" + EMAIL) + r"\par}",
         r"{\small\color{milosmuted}\milosnohyphens Web: " + link("www.milosvasic.net", SITE1)
         + r" \textperiodcentered\ " + link("digital.vasic.dev", SITE2) + r"\par}"]
    gh = ["milos85vasic", "HelixDevelopment", "Helix-Track", "vasic-digital", "Server-Factory", "Helix-Flow"]
    for i, grp in enumerate((gh[:3], gh[3:])):
        o.append(r"{\small\color{milosmuted}\milosnohyphens " + ("GitHub: " if i == 0 else "\\hspace{11.2mm}")
                 + r" \textperiodcentered\ ".join(link("github.com/" + g, "https://github.com/" + g) for g in grp)
                 + r"\par}")
    o.append(section("Summary"))
    o += [t(p) + r"\par" for p in SUMMARY]
    o.append(r"{\small\bfseries\color{milosaccent}" + t(METRICS) + r"\par}")
    o.append(section("Skills"))
    o += [r"\textbf{" + t(k) + r":} " + t(v) + r"\par" for k, v in SKILLS]
    o.append(section("Experience"))
    for role, emp, loc, period, bul, tech in EXPERIENCE:
        o.append(rf"\milosentry{{{t(role)}}}{{{t(emp)}}}{{{t(loc)}}}{{{t(period)}}}")
        o.append(r"\begin{milosbullets}\item " + t(bul) + r" {\small\color{milosmuted}Tech: " + t(tech)
                 + r"}\end{milosbullets}")
    o.append(section("Selected AI projects"))
    for name, url, text in PROJECTS:
        o.append(r"\textbf{" + t(name) + r"} " + t(text) + " " + link(url.replace("https://", ""), url) + r"\par")
    o.append(section("Publications"))
    o.append(r"\miloskv{Fundamental Kotlin}{" + t("self-published, 3rd edition 2022; author for Packt Publishing (UK)")
             + "}")
    o.append(section("Education"))
    o.append(r"\miloskv{M.Sc., Contemporary Information Technologies}{University Singidunum, Belgrade, Serbia, 2014}")
    o.append(r"\miloskv{B.Sc., Informatics and Computing}{University Singidunum, Belgrade, Serbia, 2008}")
    o.append(section("Architecture of the core platforms"))
    o.append(r"{\small\color{milosmuted}" + t("Diagrams from the product pages at www.milosvasic.net/products/. "
             "Each platform is open source under the HelixDevelopment organization.") + r"\par}")
    def img(n):
        return rf"\includegraphics[width=80mm,alt={{Architecture diagram of {n}}}]{{{(HERE / 'screens_ai' / (n + '.jpg')).as_posix()}}}"
    for a, b, cap in (("helixagent", "helixllm", "HelixAgent ensemble debate flow (left); HelixLLM scored provider fallback chain (right)"),
                      ("helixcode", "helixmemory", "HelixCode layered architecture (left); HelixMemory four fused engines (right)"),
                      ("helixqa", "helixconstitution", "HelixQA autonomous QA-session loop (left); HelixConstitution inheritance and propagation (right)")):
        o.append(r"\vspace{2pt}\noindent" + img(a) + r"\hfill" + img(b) + r"\par")
        o.append(r"{\scriptsize\color{milosmuted}" + t(cap) + r"\par}")
    o.append(r"\end{document}")
    return "\n".join(o) + "\n"


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--out", default=str(B.REPO / "assets" / "milosvasic.ru" / "static" / "cv"))
    ap.add_argument("--epoch", type=int, default=int(time.time()))
    a = ap.parse_args()
    out = Path(a.out) / OUT_NAME
    compile_pdf(render(), out, a.epoch)
    print("built", out, out.stat().st_size, "bytes")
    sys.path.insert(0, str(B.REPO / "_tools"))
    from career import gates
    rc, msg = gates.validate_pdf(out, kind="cv", lang="en", phrases=[NAME, "Experience", "Education", "Skills"],
                                 contacts=[EMAIL, "www.milosvasic.net", "digital.vasic.dev"])
    print("gate rc", rc, "|", msg)
    out.with_suffix(".tex").unlink(missing_ok=True)
    return rc


if __name__ == "__main__":
    sys.exit(main())
