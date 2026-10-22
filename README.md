# PsicoSíntese

Flutter prototype of the system proposed in *"Sistema Inteligente para Análise e
Sumarização de Laudos Psicológicos utilizando Processamento de Linguagem Natural"*
(Medrado, Silva & Silva – Universidade Cruzeiro do Sul).

A new report can start from one of the psychologist's **laudo templates**
(*Modelos de laudo*), kept on the device and editable in the app, or the text
can be pasted. The app then:

1. **Pre-processes** it (normalization, cleaning).
2. **Anonymizes** personal data with RegEx + rule-based NER (LGPD).
3. **Extracts structured data**: sections, dates/timeline, age, number of
   sessions, and psychological test results (NEUPSILIN, TEADI, WISC-IV, BAI…).
4. **Summarizes** it and identifies symptoms and themes, using a **Gemma** model
   that runs **on the device** with [flutter_edge_ai](https://pub.dev/packages/flutter_edge_ai)
   (LiteRT-LM engine), with an offline fallback based on classical NLP
   (TF-IDF extractive summary + clinical lexicon).
5. Shows everything in a **dashboard**.

The UI is in Brazilian Portuguese. All results are labeled as decision support
that must be validated by a psychologist (CFP, 2024).

## Processing flow

```
Laudo ─► Pré-processamento ─► Anonimização ─► Extração estruturada ─► Análise e sumarização ─► Dashboard
         TextPreprocessor     Anonymizer      DocumentSegmenter        GemmaSemanticAnalyzer
                              (RegEx + NER)   StructuredExtractor      └► LocalSemanticAnalyzer (fallback)
```

Anonymization runs **before** segmentation and analysis, so no later stage, and
no language model, ever sees identifiable data. The original text is discarded
after anonymization, and analyzed reports are kept in memory only.

## Project structure

```
lib/
├── main.dart, app.dart        Entry point, providers and MaterialApp
├── models/                    Plain data classes (reports, entities, results)
├── nlp/                       The pipeline – pure Dart, no Flutter imports
│   ├── analysis_pipeline.dart   Runs the four stages in order
│   ├── preprocessing/           Cleaning, sections and sentences
│   ├── anonymization/           RegEx patterns, name recognizer (NER), placeholders
│   ├── extraction/              Dates, age, sessions, psychological tests
│   ├── semantic/                Gemma analyzer, TF-IDF summarizer, clinical lexicon
│   └── common/                  Shared regex helpers and stopwords
├── services/                  On-device Gemma (flutter_edge_ai), settings storage
├── controllers/               App state (ChangeNotifier + provider)
├── data/                      Default laudo templates and fictional sample reports
└── ui/                        Screens (dashboard, new report, details, settings) and widgets
```

Default templates live in `data/default_templates.dart`. Their headings match the
ones `DocumentSegmenter` recognizes, so filled-in templates split into sections;
`{data}` is replaced by today's date. Templates are saved with
`shared_preferences` (they hold structure, not patient data).

To recognize more tests, symptoms or themes, extend
`nlp/extraction/psych_test_catalog.dart` or `nlp/semantic/clinical_lexicon.dart`.

## Running

```bash
flutter pub get
flutter run            # pick a device: windows, chrome, android...
flutter test           # unit tests for every pipeline stage + widget tests
```

The app works without Gemma: until the model is downloaded, or if it fails,
the local analysis is used (and a failure is explained on the report).

### On-device Gemma

Open **Configurações** and tap **Baixar modelo**. The app downloads
**Gemma 4 E2B** (`.litertlm`, 2.6 GB; 2.0 GB web build) once from
[litert-community on Hugging Face](https://huggingface.co/litert-community/gemma-4-E2B-it-litert-lm);
no token is needed. From then on, reports are summarized entirely on the device.

The model and its runtime settings live in one place,
[on_device_gemma.dart](lib/services/on_device_gemma.dart):

- Context window of 4096 tokens, answers up to 1024 tokens. Reports too long for
  that window go to the local analysis instead of being silently truncated.
- Greedy decoding, so the same report always gets the same summary.
- Full-precision activations on the GPU, because half precision can copy
  digits wrongly (dates, test scores).

Platform requirements (from the flutter_edge_ai docs; already applied in this
project unless noted):

| Platform | Requirement |
|---|---|
| Android | `minSdk 30` (Android 11+), `arm64-v8a` devices only — x86 emulators cannot load the model |
| iOS | iOS 15+. **To do in Xcode:** add *Extended Virtual Addressing*, *Increased Memory Limit* and *Increased Debugging Memory Limit* capabilities, or the app is killed for memory |
| macOS | Apple Silicon only. Entitlements are set; **to do on a Mac:** add the LiteRT-LM `post_install` block to `macos/Podfile` ([instructions](https://pub.dev/packages/flutter_edge_ai#macos)) |
| Windows | x64. Nothing to add; native libraries are bundled at build time |
| Linux | x64/arm64; GPU needs a vendor Vulkan driver |
| Web | Scripts in `web/index.html` and helper files in `web/` (preview engine, WebGPU) |

## Scope and limitations

- The paper describes a Python/Docker backend. This prototype runs the whole
  pipeline, Gemma included, inside the Flutter app, so data never leaves the
  device. The `TextGenerator` and `SemanticAnalyzer` interfaces let a
  server-based model replace it later.
- Not implemented yet: user authentication, encrypted storage, and importing
  PDF/DOCX files (text is pasted).
- Rule-based anonymization depends on known patterns, and NER can miss names in
  informal or ambiguous text. Review the anonymized text before sharing it.
- Language models can hallucinate. The prompt asks Gemma to use only the text,
  but results must always be validated by a professional.
