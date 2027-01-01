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

**Ingeniero AI — LLM, agentes autónomos y la gobernanza que los hace confiables.**

- Correo: milos85vasic@gmail.com
- Web: https://milosvasic.ru · https://digital.vasic.dev
- GitHub: vasic-digital · HelixDevelopment · Server-Factory

---

## Resumen

Ingeniero AI/software que construye sistemas de desarrollo AI de principio a fin —desde infraestructura LLM multi-proveedor y agentes autónomos hasta las capas de control de calidad y gobernanza que garantizan su fiabilidad. No entrego demostraciones; entrego plataformas. Más de 15 años de experiencia profesional en ingeniería (desde 2009) en SDKs móviles, integración de hardware en tiempo real y backends distribuidos, que ahora convergen en un único objetivo: hacer que el desarrollo AI autónomo sea confiable a escala.

Diseño flotas, no monolitos —grandes aplicaciones de producto compuestas por docenas de módulos pequeños, desacoplados y probados de forma independiente, cada uno heredando un Constitution de ingeniería compartido y verificado mediante una disciplina de control de calidad basada en evidencia y con compuertas anti-engaño. Lenguaje principal: Go, con Kotlin/KMP, TypeScript/React, Python, Swift y Shell. Principio rector, aplicado de forma mecánica y no solo enunciado: una funcionalidad está terminada solo cuando un usuario real puede utilizarla y existe evidencia capturada que lo demuestra.

**Lo que aporto:** la capacidad de llevar una capacidad AI desde una idea de investigación hasta un sistema gobernado, autoverificable y listo para producción —enrutamiento LLM que prueba que cada modelo funciona antes de confiar en él, agentes que debaten y alcanzan consenso en lugar de adivinar, capas de memoria y RAG que no pierden contexto, y un ecosistema completo diseñado para que "las pruebas están en verde" nunca signifique en silencio "la funcionalidad está rota".

## Competencias clave

- **Sistemas AI / LLM:** abstracción de infraestructura LLM multi-proveedor (40+ proveedores), integración de herramientas MCP, RAG, bases de datos vector y embeddings, orquestación de agentes (agentes CLI sin interfaz, flujos de trabajo en grafo, debates/consensos en múltiples rondas), planificación (HiPlan/MCTS/Árbol-de-Pensamientos), LLMOps, evaluación comparativa (SWE-bench/HumanEval/MMLU), verificación LLM, barreras de protección LLM defensivas, visión por computadora + visión LLM.
- **Ingeniería de backend:** Go (Gin), gRPC + Protobuf, HTTP/3 (QUIC), WebSockets, sistemas distribuidos (incl. especificaciones formales TLA+), servicios REST de alto rendimiento y trabajadores concurrentes.
- **Datos:** PostgreSQL, SQLite, SQLCipher (cifrado en reposo), Redis, Neo4j, ClickHouse, almacenamiento de objetos (MinIO/S3/GCS/Azure).
- **Frontend / multiplataforma:** TypeScript/React (Tailwind, Redux Toolkit, i18next), Angular, Electron, React Native, Kotlin Multiplatform, Android/Android TV (Kotlin), iOS (Swift), Tauri/Rust.
- **Infraestructura / DevOps:** Docker y Compose, Kubernetes + Helm, Prometheus + Grafana, OpenTelemetry, QEMU/Libvirt/Parallels; CI/CD mediante GitHub Actions, Gradle, Make.
- **Control de calidad / ingeniería de calidad:** control de calidad basado en evidencia y compuertas anti-engaño (HelixQA), arneses de desafío con compuertas de mutación, `go test -race`, pruebas de regresión visual, pruebas en dispositivos ADB, SonarQube, escaneo de seguridad (semgrep/gosec/trivy/snyk/gitleaks/nancy).
- **Gobernanza de ingeniería:** Constitution como submódulo; compuertas de herencia y propagación; disciplina de documentación y cobertura en una flota de más de 140 repositorios.

## Proyectos seleccionados

### Gobernanza y control de calidad
- **HelixConstitution** — un manual de ingeniería universal distribuido como submódulo de Git e heredado en más de 140 repositorios: leyes de ingeniería desplegadas y versionadas exactamente como el código. Un solo *bump* del submódulo actualiza las reglas para toda la flota, y los mecanismos de propagación revisan literalmente cada repositorio consumidor en busca de la cláusula requerida —cada comprobación emparejada con una meta-prueba de mutación que demuestra que el mecanismo en sí no es un engaño—. Convierte las "mejores prácticas que la gente espera seguir" en leyes anti-engaño heredadas, auditables y aplicadas de forma mecánica.
- **HelixQA** — orquestación de control de calidad anti-engaño (Go) basada en una regla inquebrantable: el estándar no es "las pruebas pasan", sino "los usuarios pueden usar la función". Ejecuta bancos de pruebas escritas YAML *y* sesiones de control de calidad autónomas LLM y de visión que abren la aplicación real, verifican cada función documentada, buscan errores no documentados en Android/Android TV/Web/Escritorio y se niegan a otorgar un APROBADO sin evidencia en tiempo de ejecución capturada —capturas de pantalla, *logcat*, vídeo, trazas de pila— más tickets listos para corrección AI.

### Desarrollo AI e infraestructura LLM
- **HelixAgent** — servicio LLM de nivel productivo (Go/Gin) que se niega a confiar en un solo modelo: distribuye un *prompt* entre múltiples proveedores, ejecuta debates estructurados en varias rondas (Propuesta → Crítica → Revisión → Síntesis) y enruta según puntuaciones de verificación en vivo con *fallback* gradual —todo detrás de una API API compatible con OpenAI, con capa de datos de alta disponibilidad, observabilidad y salvaguardas—. *Go, Gin, PostgreSQL, Redis, Prometheus/Grafana/OpenTelemetry, MCP, Neo4j/ClickHouse/Kafka.*
- **HelixCode** — plataforma de desarrollo AI distribuida que divide el trabajo en tareas inteligentes y conscientes de dependencias en una flota de *workers* gestionada por SSH, luego realiza *checkpoints* y *rollbacks* para que nada se pierda si una tarea se interrumpe; selección de modelos basada en hardware y ciclo de vida completo de planificación/construcción/prueba/refactorización detrás de REST/CLI/TUI/MCP. *Go, Gin, PostgreSQL, Redis, SSH, MCP, llama.cpp/Ollama.*
- **HelixLLM** — un único binario, seis modos de despliegue: inferencia compatible con OpenAI y Anthropic sobre HTTP/3 que escala desde un portátil hasta un clúster multi-host, con inferencia local *llama.cpp* (CUDA/Metal/ROCm) y una cadena de *fallback* en la nube de autodescubrimiento y puntuación por verificación que siempre degrada a un modelo local garantizado. *Go, HTTP/3 QUIC, gRPC/SSE/Kafka, llama.cpp.*
- **LLMProvider / LLMOrchestrator / LLMsVerifier** — la columna vertebral de la infraestructura LLM: una única interfaz sobre 43 proveedores con *circuit breakers*, monitoreo de salud, reintentos con *backoff* aleatorio y descubrimiento de modelos honesto (sin *fallbacks* codificados); un plano de control *thread-safe* que genera y dirige agentes CLI sin interfaz gráfica (OpenCode, Claude Code, Gemini, Junie, Qwen Code) mediante un protocolo híbrido de tuberías y archivos; y una fuente de verdad de verificación cuyo *gate* obligatorio "¿Ves mi código?" garantiza que solo los modelos probados como funcionales se marquen como utilizables o se exporten.
- **HelixMemory / HelixSpecifier** — un motor unificado de memoria cognitiva que fusiona cuatro *backends* de primera categoría (Mem0, Cognee, Letta, Graphiti) bajo una única interfaz con búsqueda paralela y reordenamiento entre fuentes; y un motor de fusión para desarrollo basado en especificaciones que ajusta su propio protocolo a la escala del trabajo y respalda las especificaciones con debates multiagente.
- **HelixTrack** — una alternativa JIRA + Confluence de código abierto (buque insignia de la línea Helix-Track): microservicios Go con una API API unificada y enrutada por acciones sobre HTTP/3, cifrado SQLCipher en reposo y clientes nativos para Web/Escritorio/Android/iOS.

### Herramientas de nivel profesional (utilidades vasic-digitales)
- **Catalogizer** — gestión de colecciones multimedia con soporte multiprotocolo, cifrado y autoalojamiento (Go/Gin + React), resistente a almacenamiento en red inestable, construida sobre 21 submódulos reutilizables.
- **Courses-Creator** — tubería de cursos AI de Markdown a vídeo con TTS y reproductores para escritorio, móvil y web.
- **VisionEngine** — percepción de interfaz con visión por computadora y LLM-vision de múltiples proveedores, junto con grafos de navegación.
- **DocProcessor** · **Docs Chain** · **Herald** · **task_bridge** · **Vasic Digital Suite de Módulos Reutilizables** — mapeo de características para control de calidad, sincronización de documentos/bases de datos con hash de contenido, notificaciones en lenguaje natural, sincronización de tareas/tableros y la flota de la biblioteca estándar `digital.vasic.*`.

### Automatización de infraestructura (Server Factory)
- **Mail Server Factory** — JSON declarativo → servidores de correo completamente aprovisionados y dockerizados para 12 tipos de conexión y 25 distribuciones Linux; reporta 439 pruebas superadas y una puerta SonarQube limpia.
- **Server Factory Marco Central**, **Qemu-Utils**, **Parallels-Utils** — el motor de aprovisionamiento compartido y las herramientas para imágenes de máquinas virtuales.

## Lenguajes y herramientas (lista rápida)

Go · Kotlin · Kotlin Multiplatform · TypeScript · JavaScript · Python · Swift · Java · Rust · Shell · PL/pgSQL · TLA+ · Gin · gRPC · HTTP/3 · React · Angular · Electron · React Native · PostgreSQL · SQLite · SQLCipher · Redis · Neo4j · ClickHouse · Docker · Kubernetes · Prometheus · Grafana · OpenTelemetry · QEMU · GitHub Actions · Gradle · Make

## Experiencia

*Ingeniero de software desde 2009, en todo el ciclo de vida del desarrollo — planificación, desarrollo, liderazgo de equipos y despliegue. Cronología según el historial verificado del candidato, en orden inverso.*

- **Ingeniero Android AOSP (contrato) — Svord Industries**, Kazajistán, remoto · 2025 - Presente. Proyecto de sistema operativo base Android 15 (AOSP): personalización completa del SO, desde la imagen del sistema y la configuración de compilación hasta aplicaciones y servicios de sistema privilegiados. Integración de VPN y seguridad, aprovisionamiento de dispositivos y actualizaciones del sistema over-the-air entregadas con HelixOTA (imágenes update_engine A/B, AVB / dm-verity, despliegues escalonados). *Tecnologías: AOSP 15, plataforma Android, Kotlin, Java, Go, SELinux, VPN, OTA, ADB.*
- **Ingeniero de software (contrato, tiempo parcial) — Increment Loop** (incrementloop.com), Belgrado, Serbia · 09/2023 – Presente. La aplicación Yuno. *Tecnologías: Android, Kotlin.*
- **Desarrollador móvil (React Native) — Gelato**, Oslo, Noruega (remoto) · 07/2022 – 07/2023. Desarrollo móvil en React Native. *Tecnologías: React Native, TypeScript.*
- **SDK Desarrollador, Ingeniero de Software Staff — Harness** (harness.io), Belgrado, Serbia · 05/2021 – 07/2022. Desarrollador principal de la familia Feature Flag SDK para todas las principales plataformas móviles y más allá; clientes y socios incluyeron AWS, Google y bancos. Entregó SDKs con un motor de evaluación compartido e APIs idiomáticas por plataforma; dirigió la ingeniería de lanzamientos en siete lenguajes y cuatro ecosistemas de paquetes. *Tecnologías: Android, iOS, Flutter, React Native, TypeScript, JavaScript, Java, Kotlin, Swift, Go, Ruby.*
- **Desarrollador Android Principal — Enreach (formerly Summa)**, Belgrado, Serbia · 02/2020 – 05/2021. Lideré el desarrollo de Android en Enreach, el grupo europeo de software de telefonía en la nube y comunicaciones unificadas. *Tecnologías: Android, Kotlin, Java.*
- **Jefe de Desarrollo Móvil (contrato, tiempo parcial) — TN-TECH** (tn-tech.co.rs), Novi Sad, Serbia · 03/2017 – Presente. Clientes seguros de mensajería, correo y suite (Sekur: SekurMessenger, SekurMail, SekurSuite) para Globex Data (Canadá, Suiza) y el cliente móvil de la plataforma BusRide. *Tecnologías: Android, Java, Kotlin, C++, Qt.*
- **Ingeniero de software — Leica Geosystems** (leica-geosystems.com), Heerbrugg, Suiza · 05/2019 – 01/2020. Aplicaciones para Android e iOS para escáneres láser 3D Leica: comunicación de hardware en tiempo real mediante Bluetooth y Wi-Fi, procesamiento y sincronización de datos; socio: Autodesk. Se añadió soporte para smartphones a la aplicación de tablet existente; se corrigieron defectos y se optimizó la base de código. *Tecnologías: Android, iOS, Java, Kotlin, Swift, C++.*
- **Android SDK Desarrollador — Bosch** (bosch.rs), Belgrado, Serbia · 04/2016 – 01/2018. Connected Vehicles SDK: comunicación Bluetooth en tiempo real con el bus OBD2 y procesamiento y persistencia de datos de alto rendimiento. *Tecnologías: Android, Java.*
- **Líder de equipo Android — Deploy Inc.**, Belgrado, Serbia · 09/2014 – 04/2016. Lideré el equipo de Android. *Tecnologías: Android, Java.*
- **Ingeniero de Software Senior, equipo móvil — youngculture AG**Belgrado, Serbia (para youngculture AG, Zúrich) · 03/2013 – 07/2014. Cliente Android Swisscom TV (03-11/2013), descrito por el responsable del proyecto como un miembro insustituible del equipo. Feller KNX y zeptrion (12/2013-06/2014, con Sophisticode AG): porté ambas aplicaciones de iOS a Android, cumpliendo los plazos. También contribuí a la primera aplicación móvil Android para sistemas EEG móviles (mBrainTrain Smarting, 2013). *Tecnologías: Android, Java, MVC.*
- **Desarrollador Senior, Android y Web — Tehnicom Solutions**, Belgrado, Serbia · 11/2010 – 03/2013. Desarrollador principal en proyectos clave para clientes en Serbia y el Reino Unido: aplicaciones Android para medios de comunicación serbios y proyectos web. *Tecnologías: Android, Java, Web.*
- **Fundador, autónomo — Red Elf**, Belgrado, Serbia · 04/2020 – Presente. Herramientas de código abierto para Android y móvil (Android-Toolkit y otras). *Tecnologías: Kotlin, Android.*
- **Código abierto / organizaciones propias**— HelixTrack, Server Factory (Mail Server Factory, Parallels-Utils, Qemu-Utils) y Vasic Digital (Android-Toolkit, Network-Binder), detallados en Proyectos seleccionados arriba.

## Publicaciones

- **Fundamentos de Kotlin** — autor autopublicado; última edición revisada en septiembre de 2022 (*Fundamentos de Kotlin*, 3.ª edición). También autor para Packt Publishing (Reino Unido).

## Formación académica

- **Máster en Tecnologías de la Información Contemporáneas** — Universidad Singidunum, Belgrado, Serbia · 2014.
- **Grado en Informática y Computación** — Universidad Singidunum, Belgrado, Serbia · 2008.

