# PsicoDoc

PsicoDoc is a cross-platform app for analysing, anonymising and summarising psychological reports, using Natural Language Processing (NLP).

<p align="center">
  <img src="docs/screenshots/dashboard.png" alt="PsicoDoc dashboard on a phone" width="300">
</p>

A psychologist imports a report (PDF, DOCX, TXT or Markdown), and the app:

1. removes personal data (names, ID numbers, phones, addresses, birth dates, etc.) **before** any further processing;
2. splits the document into its sections and extracts structured data, such as dates and the psychological tests that were applied;
3. produces a summary, key points, symptoms, themes and recommendations, either with classic NLP techniques or with a language model;
4. fills a report template with the results so it can be reviewed and exported as PDF, Word or plain text.

The app also includes patient records, an appointment agenda, report templates and shareable read-only links for reports.

## Features

- **Report analysis**: import a document and run the NLP pipeline, with step-by-step progress.
- **Anonymisation**: rule-based Named Entity Recognition plus regular expressions; the anonymised text highlights each replaced entity, and a privacy tab lists what was removed.
- **Structured extraction**: sections, dates and psychological tests recognised from a catalogue.
- **Summarisation and semantic analysis**: extractive summary, symptoms, themes and recommendations.
- **Language models**: optional Gemma model running fully on the device, or a cloud model reached through a Supabase proxy. The local NLP analyser is always available as a fallback.
- **Templates**: default report templates, a template editor and template import from existing documents.
- **Export**: generate the final report as PDF, DOCX or TXT.
- **Sharing**: create expiring public links to a report, served by a static web page.
- **Patients and agenda**: patient records, appointments and cloud sync.
- **Accounts**: email/password and Google sign-in, password change, permission-based access.
- **Responsive UI**: adaptive layouts for phones, tablets, desktop and web.

## NLP pipeline

The pipeline (`lib/nlp/analysis_pipeline.dart`) runs in four stages:

| Stage | What it does | Code |
| --- | --- | --- |
| Pre-processing | Normalises and cleans the raw text | `lib/nlp/preprocessing/` |
| Anonymisation | NER + RegEx to remove personal data | `lib/nlp/anonymization/` |
| Structured extraction | Sections, dates and psychological tests | `lib/nlp/preprocessing/document_segmenter.dart`, `lib/nlp/extraction/` |
| Semantic analysis | Summary, key points, symptoms, themes and recommendations | `lib/nlp/semantic/` |

Anonymisation happens before segmentation and analysis, so no later stage, and no language model, ever sees identifiable data.

### Techniques used

- **Named Entity Recognition (rule-based)**: person names are found using context triggers (e.g. "Paciente:", "a mãe", "Dra.") combined with a gazetteer of common Brazilian first names. Once a full name is found, its individual parts are also replaced elsewhere in the text.
- **Regular expressions** for sensitive data: CPF, RG, CNS (health card), medical record numbers, CRP (professional registry), birth dates, phone numbers, emails, addresses and CEP (zip codes).
- **Text pre-processing**: normalisation, sentence splitting and Portuguese stopword removal.
- **TF-IDF extractive summarisation**: sentences are scored by the TF-IDF weight of their content words, with a bonus for conclusive cues ("conclui", "sugere", "indica", "hipótese diagnóstica"…), and the best ones are kept in their original order.
- **Clinical lexicon**: a domain vocabulary used to detect symptoms and themes, with negation handling.
- **Large Language Models**: when enabled, a model receives the anonymised, segmented text and returns the semantic analysis and the template field values. If the model fails, the app falls back to the local analyser.

## Technologies

### App

| Technology | Use |
| --- | --- |
| [Flutter](https://flutter.dev) / [Dart](https://dart.dev) | Cross-platform app (Android, iOS, Web, Windows, macOS, Linux) |
| [provider](https://pub.dev/packages/provider) | State management (controllers in `lib/controllers/`) |
| [shared_preferences](https://pub.dev/packages/shared_preferences) | Local storage for settings and templates |
| [flutter_dotenv](https://pub.dev/packages/flutter_dotenv) | Configuration via `.env` |
| [file_picker](https://pub.dev/packages/file_picker) | Picking report files |
| [syncfusion_flutter_pdf](https://pub.dev/packages/syncfusion_flutter_pdf) | Reading and writing PDF files |
| [archive](https://pub.dev/packages/archive) + [xml](https://pub.dev/packages/xml) | Reading and writing DOCX files |
| [flutter_edge_ai](https://pub.dev/packages/flutter_edge_ai) + LiteRT-LM | On-device inference with **Gemma 4 E2B** |
| [ai_sdk_dart](https://pub.dev/packages/ai_sdk_dart) + `ai_sdk_openai` | Client for OpenAI-compatible cloud models |
| [supabase_flutter](https://pub.dev/packages/supabase_flutter) | Authentication, database and edge functions |

### Backend and infrastructure

| Technology | Use |
| --- | --- |
| [Supabase](https://supabase.com) Auth | Email/password and Google sign-in |
| Supabase Postgres | Patients, appointments, reports, shared links and user roles, protected with Row Level Security (`supabase/migrations/`) |
| Supabase Edge Functions (Deno / TypeScript) | `ai-proxy`: an OpenAI-compatible proxy that checks the user's permissions, limits request size and output tokens, and forwards calls to the upstream model so the API key never reaches the client |
| [OpenRouter](https://openrouter.ai) (or any OpenAI-compatible API) | Upstream cloud language model |
| [Vercel](https://vercel.com) | Hosts the web build and static pages: shared reports (`/laudo/<token>`), app download, terms, privacy policy and the project paper (`/fullpaper`) |
| GitHub Actions | Builds the Android APK/AAB and an unsigned iOS IPA and publishes them as GitHub releases (`.github/workflows/build.yml`) |

## Project structure

```
lib/
├── controllers/   # App state (auth, reports, patients, templates, settings, models)
├── data/          # Default report templates
├── models/        # Domain models (reports, patients, appointments, analysis results)
├── nlp/           # NLP pipeline
│   ├── preprocessing/   # Cleaning and segmentation
│   ├── anonymization/   # NER and sensitive data patterns
│   ├── extraction/      # Structured data and psychological test catalogue
│   ├── semantic/        # Summariser, clinical lexicon, local and LLM analysers
│   ├── templates/       # Template generation and import
│   ├── export/          # Mapping analysis results to template fields
│   └── common/          # Stopwords and shared text patterns
├── services/      # File reading/writing, storage, Supabase, language models
└── ui/            # Screens, widgets and theme
supabase/
├── functions/ai-proxy/  # Edge function for the cloud model
└── migrations/          # Database schema and policies
web/content/       # Static pages served by Vercel
test/              # Unit and widget tests (NLP, export, templates, models)
```

## Getting started

### Requirements

- Flutter SDK (stable channel, Dart `^3.13.2`)
- A Supabase project
- Optionally, the Supabase CLI to apply migrations and deploy the edge function

### Configuration

Create a `.env` file at the project root:

```env
SUPABASE_URL=https://<project>.supabase.co
SUPABASE_PUBLISHABLE_KEY=<publishable key>
AI_MODEL=<model name>             # optional; enables the cloud model
SHARE_BASE_URL=https://<site>     # optional; enables shared links
```

By default the cloud model is reached through the `ai-proxy` edge function. To call an OpenAI-compatible API directly instead, set `AI_API_URL` and `AI_API_KEY`.

For the edge function, copy `supabase/functions/.env.example` and fill in:

```env
AI_UPSTREAM_URL=https://openrouter.ai/api/v1
AI_UPSTREAM_KEY=<api key>
AI_UPSTREAM_MODEL=qwen/qwen-2.5-7b-instruct
AI_MAX_OUTPUT_TOKENS=4096
```

### Backend setup

```bash
supabase link --project-ref <project-ref>
supabase db push
supabase functions deploy ai-proxy
supabase secrets set --env-file supabase/functions/.env
```

### Running

```bash
flutter pub get
flutter run            # pick a device, e.g. -d chrome, -d windows, -d android
```

The on-device Gemma model (about 2.6 GB, 2.0 GB on web) is downloaded from the app's settings the first time it is enabled.

### Tests

```bash
flutter test
```

## Privacy

The app handles sensitive clinical data, so privacy shaped its design:

- personal data is removed before any analysis or language model call;
- the on-device model lets the whole analysis run without the text leaving the device;
- the cloud model is only reachable through an authenticated proxy, and the upstream API key stays on the server;
- database tables use Row Level Security so each user only sees their own data;
- shared links are read-only and expire.

AI-generated content is shown with a disclaimer and must always be reviewed by the psychologist before use.
