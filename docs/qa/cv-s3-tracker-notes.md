# CV fine-tuning slice S3: tracker notes (to register by the operator)

Slice S3 of VSC-537 / Roadmap-Item VSC-436: `_tools/cv_android/build.py` and `build_ai.py` take role, employer,
place and period from `_content/career/profile.yaml` through `_tools/cv_android/positions.py`. Each script keeps
only its own prose (summary, bullets, tech) in `POSITIONS`, keyed by profile id.

Items to register:

1. **Content change, decided.** The AI Engineer CV printed the youngculture role as
   `Senior Software Engineer`; the profile says `Senior Software Engineer, mobile team` (the Android CV already
   used that). Deriving from the profile makes the AI CV say the longer title. The operator decided on 2026-12-28:
   "Profile's longer title", so the longer title stays. Tracked as VSC-577 until the published PDF shows it.
   No other printed value changed (all other 23 rows of both scripts equal the old tuples).
2. **Rebuild of the two published PDFs** (`downloads/Milos_Vasic_CV_Android_Mobile_FullStack_EN.pdf`,
   `downloads/Milos_Vasic_CV_AI_Engineer_EN.pdf`, site repo) is NOT part of this slice: the site submodule is not
   modified here. The AI PDF needs a rebuild to show item 1; the Android PDF text is unchanged.
3. **Prose still duplicated.** The two scripts' summaries and bullets differ from profile.yaml and from `cv/en.yaml`
   (own wording, shorter). Converging them is the operator decision already open in the plan (section 10).
4. **Founder row.** `Founder, AI platforms` (Open source) is not a profile job; it stays a complete literal row
   (`None` id) in `build_ai.py`.
