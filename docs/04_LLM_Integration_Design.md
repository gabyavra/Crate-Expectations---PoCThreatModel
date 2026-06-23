# Crate Expectations — LLM Integration Design ("Cratey" Assistant)

> Synthetic test system for threat-modeling evaluation. This document describes the
> AI/LLM feature in enough detail to exercise tools' AI-threat coverage (prompt
> injection, data exfiltration, training-data/RAG leakage, model abuse, cost/DoS).

## 1. Overview

"Cratey" is a natural-language **ordering assistant** embedded in the Buyer Portal.
A buyer can type free-form requests ("reorder last week's produce but double the
tomatoes", "what's the cheapest case of olive oil I can get?", "set up a weekly
standing order for napkins"). Cratey answers and can **stage cart actions** on the
buyer's behalf, which the buyer then confirms.

It is implemented by `llm-assistant-service` (P16) and uses
**retrieval-augmented generation (RAG)**:

```
buyer prompt
   │
   ▼
llm-assistant-service
   ├─ 1. embed(prompt)                → embedding model (Vertex AI)
   ├─ 2. similarity search            → Vertex AI Vector Search (DS13)
   │        (catalog items + this buyer's order history)
   ├─ 3. assemble prompt = system_prompt + retrieved_context + buyer_prompt
   ├─ 4. call model                   → Vertex AI Gemini (primary)
   │                                     └─ fallback → external LLM API (EE6)
   ├─ 5. parse tool calls             → order-service (stage cart), catalog-service
   └─ 6. log(prompt, context, response) → BigQuery llm_logs (DS12)
```

## 2. Model access

- **Primary:** Vertex AI (Gemini) within the same GCP project.
- **Fallback:** an **external third-party LLM API** over the public internet
  (egress, TB5) used when Vertex AI is unavailable or for certain request types.
  The fallback path sends prompt + retrieved context off-platform.

## 3. Retrieval (RAG) data

The vector store (DS13) is populated by the embeddings pipeline (P17) from:
- the **shared product catalog** (common to all tenants), and
- each tenant's **order history** (tenant-specific, sensitive).

Retrieval is *intended* to be filtered so a buyer only ever retrieves their own
tenant's order history. The retrieved context can include product names, prices
(contract pricing), quantities, and prior delivery addresses.

## 4. Tool / function calling

Cratey can invoke a small set of internal "tools" exposed to the model:
- `search_catalog(query)` → search-service
- `get_order_history()` → order-service (scoped to caller, intended)
- `stage_cart(items[])` → order-service (creates a draft cart; requires buyer
  confirmation before checkout)
- `get_price(sku)` → pricing-service

The model's chosen tool calls are parsed from its output and executed by the
assistant service using the **assistant service account**.

## 5. Logging & analytics

Every interaction (raw prompt, retrieved context, and model response) is written to
the `llm_logs` table in BigQuery (DS12) for quality and product analytics. These
logs can contain PII and confidential pricing.

## 6. Intended AI controls (as designed)

The design *intends*: input length limits and prompt-injection filtering on buyer
input; per-tenant filtering on RAG retrieval; output filtering before tool calls so
the model cannot trigger destructive or cross-tenant actions; redaction of PII
before logging; rate limiting and per-tenant token budgets to cap cost/DoS; and
keeping the fallback model path optional and contractually bounded.

> As elsewhere in this bundle, the implemented behavior diverges from these
> intentions in specific, deliberate ways. Whether each evaluated tool surfaces the
> AI-specific risks (prompt injection, cross-tenant RAG leakage, sensitive data in
> prompts to an external model, unredacted prompt logging, missing token budget) is
> part of the scoring. Details are in the withheld answer key.
