# Coach Albert — AI Benchmarks & Telemetry

> **Command to run benchmarks:**  
> `flutter test --reporter expanded test/features/coach/benchmark/coach_ai_benchmark_test.dart`

---

## 1. Offline Golden-Dataset Benchmarks

Evaluated against [golden_eval_dataset.json](file:///Users/ramosi/Documents/Development/albert/albert/test/features/coach/benchmark/golden_eval_dataset.json) (92 bilingual English & Brazilian Portuguese test queries covering FAQ matching, personal/medical cache-bypass safety, RAG retrieval, and small-talk noise suppression).

### A. Intent Matcher (`IntentMatcher` + `coach_intents.json` v2)

| Metric | Measured Result | Regression Gate | Why It Matters |
| --- | --- | --- | --- |
| **False-Positive Cache Rate** | **0.0%** (`0 / 24`) | `== 0.0%` (hard gate) | Personal, injury, medical, numeric, or ambiguous queries **never** receive a generic cached answer |
| **Positive FAQ Recall** | **100.0%** (`40 / 40`) | `>= 90.0%` | Repeatable EN/PT fitness & nutrition FAQs resolve to the cache layer |
| **Exact Intent + Slot Match** | **100.0%** (`40 / 40`) | `>= 85.0%` | Parameters (`exercise`, `level`, `goal`, `timing`, `aspect`, `myth`) resolve cleanly |
| **Latency (Avg / P95)** | **66.8 µs / 118.0 µs** | `P95 < 2000 µs` | Sub-millisecond on-device classification with zero network calls |

### B. On-Device RAG (`KnowledgeRetriever` + `coach_kb.json` v1)

| Metric | Measured Result | Regression Gate | Why It Matters |
| --- | --- | --- | --- |
| **Hit@1 Accuracy** | **95.5%** (`21 / 22`) | — | Top-ranked card matches the coach-verified answer card |
| **Hit@3 Recall** | **100.0%** (`22 / 22`) | `>= 90.0%` | Target card appears in the injected top-3 `[Knowledge]` block |
| **MRR@3** | **0.977** | `>= 0.800` | High ranking precision across exercises, joint swaps, sports, and nutrition |
| **Small-Talk Noise Rate** | **0.0%** (`0 / 6`) | `== 0.0%` | Greetings and casual replies (`"hi"`, `"obrigado"`) inject **0** KB tokens |
| **Latency (Avg / P95)** | **116.2 µs / 464.0 µs** | `P95 < 3000 µs` | Under 0.5 ms per query, 100% offline |
| **`[Knowledge]` Token Footprint** | **125 avg / 187 max** est. tokens | `max < 260` | Keeps RAG grounding compact on `gemini-3.5-flash-lite` |

### C. Canonical Prompt Token Budget

| Component | Measured Result | Regression Gate |
| --- | --- | --- |
| **Canonical FAQ Prompt** | **33 avg / 80 max** est. tokens | `max < 120` |

---

## 2. Live Runtime Telemetry (In-App)

Runtime metrics are persisted locally in Hive (`coachCacheStats` inside [coach_cache_local_datasource.dart](file:///Users/ramosi/Documents/Development/albert/albert/lib/features/coach/data/datasources/coach_cache_local_datasource.dart)) and wired to `GenerateContentResponse.usageMetadata` in [coach_remote_datasource.dart](file:///Users/ramosi/Documents/Development/albert/albert/lib/features/coach/data/datasources/coach_remote_datasource.dart):

- **Zero-Token Rate:** `(cacheHits + staticAnswers) / totalQueries`
- **Gemini Calls & Real Token Counts:** Exact `promptTokenCount` (input) and `candidatesTokenCount` (output) reported by Firebase AI Logic
- **Estimated Tokens Saved:** `~420` tokens credited per FAQ cache hit or static answer
- **Unmatched Query Log:** Top 100 normalized unmatched queries (`coachUnmatched`) to guide future additions to `coach_intents.json` and `coach_kb.json`

> **Viewing in the app:** When signed in with a `dev` / unlimited account, tap the **velocimeter icon** (`Icons.speed_rounded`) in the Coach Albert header to inspect the live **AI TELEMETRY (DEV)** breakdown.
