#!/usr/bin/env python3
"""Build the Android / mobile full-stack CV (English, static PDF) for HR.

Standalone and additive: it READS the career engine (``_tools/career``: the
``miloscv.cls`` class, ``gates.validate_pdf`` and ``extract_gates``) and never
modifies it, nor anything under ``milosvasic.ru/``.  The output is one static
PDF written to ``assets/milosvasic.ru/static/cv/``.

Usage::

    python3 _tools/cv_android/build.py [--out DIR] [--epoch N] [--no-gate]

Exit codes: 0 built and gate-clean, 1 a gate finding, 2 cannot determine.

Facts come from the candidate's own record: ``_content/career/profile.yaml``
(verified record), the archive CVs V15-V20, the five reference letters
(OCR'd) and ``google_play_links.txt``.  Screenshots are the public Google Play
listing images (``screens/``); the CV says so on the page.
"""
from __future__ import annotations

import argparse
import os
import re
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

HERE = Path(__file__).resolve().parent
REPO = HERE.parents[1]
CLS = REPO / "_tools" / "career" / "latex" / "miloscv.cls"
sys.path.insert(0, str(REPO / "_tools"))

EMAIL = "milos85vasic@gmail.com"
SITE1 = "https://www.milosvasic.net"
SITE2 = "https://digital.vasic.dev"
NAME = "Miloš Vasić"
TITLE = "Senior Android & Mobile Full-Stack Engineer"
OUT_NAME = "Milos_Vasic_CV_Android_Mobile_FullStack_EN.pdf"

_ESC = {"\\": r"\textbackslash{}", "&": r"\&", "%": r"\%", "$": r"\$", "#": r"\#",
        "_": r"\_", "{": r"\{", "}": r"\}", "~": r"\textasciitilde{}", "^": r"\textasciicircum{}"}


def t(s: str) -> str:
    return "".join(_ESC.get(c, c) for c in s)


def link(label: str, href: str | None = None) -> str:
    return r"\mbox{\href{" + t(href or label) + "}{" + t(label) + "}}"


def bullets(items: list[str]) -> str:
    return "\\begin{milosbullets}\n" + "\n".join(f"\\item {t(i)}" for i in items) + "\n\\end{milosbullets}"


def section(title: str) -> str:
    return "\\milossection{" + t(title) + "}"


# --------------------------------------------------------------------------- #
# Content
# --------------------------------------------------------------------------- #

SUMMARY = [
    "Senior Android engineer with 16+ years of professional software engineering (since 2009): native Android in "
    "Kotlin and Java, Android 15 AOSP custom operating systems, mobile SDKs, real-time hardware integration over Bluetooth and Wi-Fi, and consumer apps "
    "published on Google Play for Swiss and Serbian clients. Extends from mobile into full-stack delivery: Go, "
    "Spring Boot, Python and Ruby on Rails backends, React/Angular/TypeScript web clients, PostgreSQL and Docker.",
    "Currently contracting on a full Android 15 AOSP operating-system project (Svord Industries). Led the Feature "
    "Flag SDK family at Harness (customers and partners included AWS, Google and banks), led Android at Enreach, "
    "built real-time Android and iOS software for Leica Geosystems 3D scanners (partner: Autodesk) and worked on "
    "the Bosch Connected Vehicles SDK. Author of the book Fundamental Kotlin.",
]

SKILLS = [
    ("Android", "Android SDK, Kotlin, Java, Jetpack Compose, Kotlin Coroutines and Flow, LiveData, MVVM/MVC, "
                "Dagger/Hilt, Retrofit, OkHttp, Room, Firebase, Material Design, Gradle, Android TV, ADB, "
                "Google Play publishing"),
    ("Android platform (AOSP)", "AOSP 15 builds and system-image customisation, system apps and services, "
                                "VPN integration, A/B OTA updates (update_engine, AVB, dm-verity), fastboot, provisioning"),
    ("Cross-platform mobile", "Kotlin Multiplatform, Flutter (Dart), React Native, Expo, iOS (Swift, SwiftUI), "
                              "native C++ cores (Qt)"),
    ("Mobile SDK engineering", "public API design, Bluetooth and OBD2 communication, real-time data processing "
                               "and persistence, feature-flag SDKs, release engineering across package ecosystems"),
    ("Backend", "Go (Gin), Java and Kotlin (Spring Boot, Maven, Gradle), Python (Flask, Pyramid), Ruby on Rails, "
                "C++ (Drogon), REST, WebSockets, gRPC, HTTP/3 (QUIC), SIP, Matrix"),
    ("Web and data", "TypeScript, JavaScript, React, Angular; PostgreSQL, MySQL, SQLite, SQLCipher, MongoDB, Redis, "
                     "Apache Kafka, RabbitMQ, Firebase"),
    ("Quality and delivery", "test automation (JUnit, Espresso), ADB device testing, CI/CD, SonarQube, Git, GitHub Actions, Jenkins, "
                             "CircleCI, Harness CI, Docker and Compose"),
    ("AI tools and languages", "Claude, GitHub Copilot, Tabnine, DeepSeek, Qwen, ChatGPT. Serbian (native), English "
                               "(fluent), Russian (basic)"),
]

# (role, employer, location, period, summary, bullets, tech)
EXPERIENCE = [
    ("Android AOSP Engineer (contract)", "Svord Industries", "Kazakhstan, remote", "2025 - Present",
     "",
     ["Android 15 (AOSP) base operating-system project: full OS customisation, from the system image and build "
      "configuration to privileged system apps and services.",
      "VPN and security integration, device provisioning and over-the-air system updates delivered with "
      "HelixOTA (A/B update_engine images, AVB / dm-verity, staged rollouts)."],
     "AOSP 15, Android platform, Kotlin, Java, Go, VPN, OTA, ADB"),
    ("Software Engineer (contract, part-time)", "Increment Loop", "Belgrade, Serbia", "09/2023 - Present",
     "", ["Engineering the Yuno Android application in Kotlin."], "Android, Kotlin"),
    ("Mobile Developer (React Native)", "Gelato", "Oslo, Norway (remote)", "07/2022 - 07/2023",
     "", ["Mobile development in React Native."], "React Native, TypeScript"),
    ("SDK Developer, Staff Software Engineer", "Harness", "Belgrade, Serbia", "05/2021 - 07/2022",
     "",
     ["Lead developer of the Feature Flag SDK family for all major mobile platforms and beyond; customers and "
      "partners included AWS, Google and banks.",
      "Shipped SDKs with a shared evaluation engine and idiomatic per-platform APIs; owned release engineering "
      "across seven languages and four package ecosystems."],
     "Android, iOS, Flutter, React Native, TypeScript, JavaScript, Java, Kotlin, Swift, Go, Ruby"),
    ("Lead Android Developer", "Enreach (formerly Summa)", "Belgrade, Serbia", "02/2020 - 05/2021",
     "", ["Led Android development at Enreach, the European cloud-telephony and unified-communications "
          "software group."],
     "Android, Kotlin, Java"),
    ("Head of Mobile Development (contract, part-time)", "TN-TECH", "Novi Sad, Serbia", "03/2017 - Present",
     "",
     ["Secure messaging, mail and suite clients (Sekur: SekurMessenger, SekurMail, SekurSuite) for Globex Data "
      "(Canada, Switzerland) and the mobile client of the BusRide platform."],
     "Android, Java, Kotlin, C++, Qt"),
    ("Software Engineer", "Leica Geosystems", "Heerbrugg, Switzerland", "05/2019 - 01/2020",
     "",
     ["Android and iOS apps for Leica 3D laser scanners: real-time hardware communication over Bluetooth and "
      "Wi-Fi, data processing and synchronisation; partner: Autodesk.",
      "Added smartphone support to the existing tablet application; fixed defects and optimised the codebase."],
     "Android, iOS, Java, Kotlin, Swift, C++"),
    ("Android SDK Developer", "Bosch", "Belgrade, Serbia", "04/2016 - 01/2018",
     "",
     ["Connected Vehicles SDK: real-time Bluetooth communication with the OBD2 bus and high-performance data "
      "processing and persistence."],
     "Android, Java"),
    ("Android Team Lead", "Deploy Inc.", "Belgrade, Serbia", "09/2014 - 04/2016",
     "", ["Led the Android team."], "Android, Java"),
    ("Senior Software Engineer, mobile team", "youngculture AG", "Belgrade, Serbia (for youngculture AG, Zurich)",
     "03/2013 - 07/2014",
     "",
     ["Swisscom TV Android client (03-11/2013), described by the project lead as an irreplaceable team member.",
      "Feller KNX and zeptrion (12/2013-06/2014, with Sophisticode AG): ported both iOS apps to Android, on time.",
      "Also contributed to the first mobile Android app for mobile EEG systems (mBrainTrain Smarting, 2013)."],
     "Android, Java, MVC"),
    ("Senior Developer, Android and Web", "Tehnicom Solutions", "Belgrade, Serbia", "11/2010 - 03/2013",
     "",
     ["Lead developer on key client projects in Serbia and the United Kingdom: Android apps for Serbian media "
      "and web projects (see portfolio)."],
     "Android, Java, Web"),
    ("Founder, self-employed", "Red Elf", "Belgrade, Serbia", "04/2020 - Present",
     "", ["Open-source Android and mobile tooling (Android-Toolkit and others)."], "Kotlin, Android"),
]

# (name, employer/period note, description, tech note, play link or None, screens, caption)
PORTFOLIO = [
    ("Swisscom blue TV", "youngculture, 2013", "Swiss IPTV client: live TV, series, sport.",
     "Role: senior Android engineer on the project.", "https://play.google.com/store/apps/details?id=com.swisscom.tv2", []),
    ("Feller KNX", "youngculture for Feller AG, 2013-14", "KNX building-automation remote: lights, blinds, heating, "
     "scenes.", "Role: ported the iOS app to Android: UI, networking, MVC; delivered on time.", "https://play.google.com/store/apps/details?id=ch.feller.knx", []),
    ("Feller zeptrion", "youngculture for Feller AG, 2013-14", "Controls zeptrion WLAN lights and blinds, RGB dimming, "
     "scenes.", "Role: ported the iOS app to Android together with KNX.", "https://play.google.com/store/apps/details?id=ch.feller.zeptrion", []),
    ("Globus", "Swiss retail", "Shopping assistant: vouchers, wish lists, receipt archive.", "Role: Android developer.",
     "https://play.google.com/store/apps/details?id=ch.globus", []),
    ("Ex Libris", "Swiss retail", "Shop app for books, music, film, games; also the Ex Libris VOD Player.", "Role: Android developer.",
     "https://play.google.com/store/apps/details?id=ch.exlibris", []),
    ("Weather Alarm", "Swiss client", "Forecasts, webcams, rain/wind/snow radar and alarms.", "Role: Android developer.",
     "https://play.google.com/store/apps/details?id=com.yc.weatheralarm", []),
    ("Novosti (Vecernje Novosti)", "Serbian media", "News app of the Serbian daily.", "Role: Android developer.",
     "https://play.google.com/store/apps/details?id=rs.novosti", []),
]

OTHER_ANDROID = [
    ("Smarting (mBrainTrain)", "Android app for a mobile EEG brain scanner, the first of its kind.",
     "https://www.mbraintrain.com/"),
    ("Also", "Ray (Android 4.3 based smart remote); Radio Luna, City Radio and Radio Star FM, Wamoos social "
     "network (early work, no longer on Google Play).", None),
]

OPEN_SOURCE = [
    ("Android-Toolkit", "Kotlin: reusable Android abstractions.", "https://github.com/vasic-digital/Android-Toolkit"),
    ("ShareConnect", "Kotlin: share URLs to remote endpoints.", "https://github.com/vasic-digital/ShareConnect"),
    ("GrabTube", "Flutter (Dart) downloader.", "https://github.com/vasic-digital/GrabTube"),
    ("HelixTrack", "Open-source JIRA alternative: Go, Gin, HTTP/3, PostgreSQL, SQLCipher; Angular, Kotlin, Swift "
     "clients.", "https://github.com/Helix-Track/Core"),
    ("HelixOTA", "Go control plane, Kotlin/KMP device agent: zero-brick A/B OTA for Android 15 (update_engine, AVB), "
     "staged rollouts.", "https://github.com/HelixDevelopment/ota"),
]

REFERENCES = ["Leica Geosystems AG (job reference, 01/2020)", "Tehnicom Solutions (11/2010 - 03/2013)",
              "youngculture AG (03/2013 - 07/2014) and project lead, Swisscom TV",
              "Sophisticode AG (Feller KNX and zeptrion project)", "mBrainTrain LLC (CEO)"]


# --------------------------------------------------------------------------- #
# Rendering
# --------------------------------------------------------------------------- #

def render() -> str:
    o: list[str] = []
    o.append(r"\DocumentMetadata{lang=en,pdfversion=1.7,tagging=on}")
    o.append(r"\def\milosscript{latin}\def\milosaccent{1F6FEB}\def\miloslang{en}")
    o.append(r"\documentclass{miloscv}")
    o.append(r"\usepackage{graphicx}")
    o.append(r"\geometry{left=17mm,right=17mm,top=11mm,bottom=13mm}\small\setlength{\parskip}{1pt}")
    o.append(rf"\milosdoclabel{{{t(NAME + ' - ' + TITLE)}}}")
    o.append(rf"\milosdoctitle{{{t(NAME + ' - ' + TITLE + ' - CV')}}}")
    o.append(r"\milosdocsubject{Curriculum vitae: Android, Kotlin, Java, mobile SDKs and full-stack development}")
    o.append(r"\milosdockeywords{Android, Kotlin, Java, Jetpack Compose, mobile SDK, full-stack, Flutter, React Native, "
             r"Kotlin Multiplatform, Go, Spring Boot, Google Play}")
    o.append(rf"\milosdocauthor{{{t(NAME)}}}")
    o.append(r"\milospdflang{en}")
    o.append(r"\begin{document}")
    o.append(r"{\Huge\bfseries " + t(NAME) + r"}\par\vspace{1.4pt}")
    o.append(r"{\large\bfseries\color{milosaccent} " + t(TITLE) + r"}\par\vspace{2pt}")
    o.append(r"{\small\color{milosmuted}\milosnohyphens Belgrade, Serbia \textperiodcentered\ Remote (EU) "
             r"\textperiodcentered\ Email: " + link(EMAIL, "mailto:" + EMAIL) + r"\par}")
    o.append(r"{\small\color{milosmuted}\milosnohyphens Web: " + link("www.milosvasic.net", SITE1) + r" \textperiodcentered\ "
             + link("digital.vasic.dev", SITE2) + r"\par}")
    gh = ["milos85vasic", "HelixDevelopment", "Helix-Track", "vasic-digital", "Server-Factory", "Helix-Flow"]
    for i, grp in enumerate((gh[:3], gh[3:])):
        o.append(r"{\small\color{milosmuted}\milosnohyphens " + ("GitHub: " if i == 0 else "\\hspace{11.2mm}") + r" \textperiodcentered\ ".join(
            link("github.com/" + g, "https://github.com/" + g) for g in grp) + r"\par}")

    o.append(section("Summary"))
    for p in SUMMARY:
        o.append(t(p) + r"\par")

    o.append(section("Skills"))
    for k, v in SKILLS:
        o.append(r"\textbf{" + t(k) + r":} " + t(v) + r"\par")

    o.append(section("Experience"))
    for role, emp, loc, period, summ, buls, tech in EXPERIENCE:
        o.append(rf"\milosentry{{{t(role)}}}{{{t(emp)}}}{{{t(loc)}}}{{{t(period)}}}")
        items = [t(b) for b in buls]
        items[-1] += r" {\small\color{milosmuted}Tech: " + t(tech) + "}"
        o.append("\\begin{milosbullets}\n" + "\n".join("\\item " + i for i in items) + "\n\\end{milosbullets}")

    o.append(section("Open source and full-stack projects"))
    for name, desc, url in OPEN_SOURCE:
        o.append(r"\textbf{" + t(name) + r"} " + t(desc) + " " + link(url.replace("https://", ""), url) + r"\par")

    o.append(section("Publications"))
    o.append(r"\miloskv{Fundamental Kotlin}{" + t("self-published, 3rd edition 2022; author for Packt Publishing (UK)") + "}")

    o.append(section("Education"))
    o.append(r"\miloskv{M.Sc., Contemporary Information Technologies}{University Singidunum, Belgrade, Serbia, 2014}")
    o.append(r"\miloskv{B.Sc., Informatics and Computing}{University Singidunum, Belgrade, Serbia, 2008}")

    o.append(t("Written references on request: Leica Geosystems, Tehnicom Solutions, youngculture AG, Sophisticode AG, "
      "mBrainTrain.") + r"\par")
    # No page break here: Education continues onto page 3, and the screenshot
    # heights below are set so the whole CV stays inside the 3-page budget.
    o.append(section("Android portfolio: apps published on Google Play"))
    for name, note, desc, role, play, shots in PORTFOLIO:
        pid = play.split("id=")[1]
        o.append(r"\textbf{" + t(name) + r"} " + r"{\color{milosmuted}(" + t(note) + r")} " + t(desc) + " " + t(role) + " "
                 + link("Google Play", play) + r"\par")
    for name, desc, url in OTHER_ANDROID:
        tail = (" " + link("www.mbraintrain.com", url)) if url else ""
        o.append(r"\textbf{" + t(name) + r".} " + t(desc) + tail + r"\par")
    strip = lambda ids, h: r"\noindent\hfill" + r"\hspace{2mm}".join(
        rf"\includegraphics[height={h}mm,alt={{App screenshot from Google Play}}]{{{(HERE / 'screens' / (s + '.jpg')).as_posix()}}}"
        for s in ids) + r"\hfill\null\par"
    o.append(r"\vspace{4pt}" + strip(["knx1", "knx2", "zep1", "zep2", "sc1", "sc2"], 40))
    o.append(r"{\scriptsize\color{milosmuted}Feller KNX (2), Feller zeptrion (2), Swisscom blue TV (2)}\par\vspace{3pt}")
    o.append(strip(["wx1", "wx2", "globus1", "exl1", "exl2", "nov1"], 44))
    o.append(r"{\scriptsize\color{milosmuted}" + t(
        "Weather Alarm (2), Globus, Ex Libris (2), Vecernje Novosti. All images are from the public Google Play "
        "listings and may show newer releases than the version I worked on.") + r"\par}")
    o.append(r"\end{document}")
    return "\n".join(o) + "\n"


def compile_pdf(tex: str, out_pdf: Path, epoch: int) -> None:
    lualatex = shutil.which("lualatex")
    if not lualatex:
        raise SystemExit("CANNOT DETERMINE: lualatex not on PATH")
    with tempfile.TemporaryDirectory(prefix="cvandroid-") as d:
        tmp = Path(d)
        shutil.copyfile(CLS, tmp / "miloscv.cls")
        (tmp / "doc.tex").write_text(tex, encoding="utf-8")
        env = dict(os.environ, SOURCE_DATE_EPOCH=str(epoch), FORCE_SOURCE_DATE="1",
                   TEXMFVAR=str(tmp / "texmfvar"), openout_any="p", openin_any="a")
        for _ in range(2):
            p = subprocess.run([lualatex, "-interaction=nonstopmode", "-halt-on-error", "doc.tex"],
                               cwd=tmp, env=env, capture_output=True, text=True, timeout=300)
            if p.returncode != 0:
                print(p.stdout[-3000:], file=sys.stderr)
                raise SystemExit("lualatex failed")
        log = (tmp / "doc.log").read_text(errors="replace")
        miss = re.findall(r"Missing character: There is no .*?\(U\+([0-9A-Fa-f]+)\)", log)
        if miss:
            raise SystemExit("missing glyphs: " + ", ".join(sorted(set(miss))))
        out_pdf.parent.mkdir(parents=True, exist_ok=True)
        shutil.copyfile(tmp / "doc.pdf", out_pdf)
        out_pdf.with_suffix(".tex").write_text(tex, encoding="utf-8")  # sibling source: the gate reads it


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--out", default=str(REPO / "assets" / "milosvasic.ru" / "static" / "cv"))
    ap.add_argument("--epoch", type=int, default=int(os.environ.get("SOURCE_DATE_EPOCH", __import__("time").time())))
    ap.add_argument("--no-gate", action="store_true")
    a = ap.parse_args()
    out = Path(a.out) / OUT_NAME
    compile_pdf(render(), out, a.epoch)
    print("built", out, out.stat().st_size, "bytes")
    if a.no_gate:
        out.with_suffix(".tex").unlink(missing_ok=True)
        return 0
    from career import gates  # read-only use of the engine's HR/ATS gate
    rc, msg = gates.validate_pdf(out, kind="cv", lang="en",
                                 phrases=[NAME, "Experience", "Education", "Skills"],
                                 contacts=[EMAIL, "www.milosvasic.net", "digital.vasic.dev"])
    print("gate rc", rc, "|", msg)
    out.with_suffix(".tex").unlink(missing_ok=True)
    return rc


if __name__ == "__main__":
    sys.exit(main())
