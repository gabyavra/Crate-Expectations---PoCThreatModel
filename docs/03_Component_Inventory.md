# Crate Expectations — Component & Asset Inventory

Machine-readable inventory of components, the trust boundary each sits behind, the
protocols it speaks, the data it touches, and its external dependencies. Intended
to be pasted into / imported by a threat-modeling tool that accepts structured
component lists.

> Synthetic test system. All identifiers are fictional.

## External entities (actors outside the system)

| ID | Entity | Trust | Interface |
|----|--------|-------|-----------|
| EE1 | Buyer (business customer staff) | Untrusted (authenticated) | HTTPS / browser SPA |
| EE2 | Internal operator (CE employee) | Semi-trusted | HTTPS / Admin Console |
| EE3 | Payment Processor | External third party | HTTPS API + inbound webhook |
| EE4 | Logistics / shipping provider | External third party | HTTPS API |
| EE5 | Corporate ERP (system of record) | External (private connector) | HTTPS / VPN connector |
| EE6 | External LLM provider (fallback model) | External third party | HTTPS API (egress) |
| EE7 | Attacker (implicit) | Untrusted | any reachable interface |

## Processes (components that handle data)

| ID | Component | Boundary | Listens / protocol | Auth in | Data handled |
|----|-----------|----------|--------------------|---------|--------------|
| P1 | Cloud CDN | TB1 | HTTPS 443 | none (public) | static assets, product images |
| P2 | Global HTTPS Load Balancer | TB1 | HTTPS 443 | none | all inbound web/API |
| P3 | Cloud Armor (WAF) | TB1 | n/a (policy) | none | request inspection |
| P4 | Apigee API Gateway | TB2 | HTTPS | JWT verify, API key, quota | all `/api/*` |
| P5 | Buyer Portal SPA | TB1 | served static | n/a | runs in browser |
| P6 | Admin Console SPA | TB6 | served static | staff OIDC | runs in browser |
| P7 | catalog-service | TB3 | HTTP/gRPC | service JWT (intended) | catalog, media refs |
| P8 | pricing-service | TB3 | HTTP/gRPC | service JWT (intended) | **contract pricing (confidential)** |
| P9 | order-service | TB3 | HTTP/gRPC | JWT + tenant/role | orders, carts, **PII** |
| P10 | inventory-service | TB3/TB5 | HTTP/gRPC | service JWT | stock, ERP sync |
| P11 | payment-service | TB3/TB5 | HTTP + webhook | JWT + webhook sig (intended) | **payment metadata** |
| P12 | customer-service | TB3 | HTTP/gRPC | JWT + tenant/role | **business accounts, PII** |
| P13 | notification-service | TB3/TB5 | Pub/Sub consumer | service account | contact info, message bodies |
| P14 | search-service | TB3 | HTTP/gRPC | JWT | catalog index queries |
| P15 | recommendation-service | TB3/TB4 | HTTP/gRPC | service account | order history, model |
| P16 | llm-assistant-service ("Cratey") | TB3/TB5 | HTTP | JWT + tenant | **prompts, RAG context (PII + pricing)** |
| P17 | embeddings pipeline | TB4/TB5 | batch | service account | catalog + order data → vectors |
| P18 | Cloud Build (CI/CD) | TB7 | triggered | repo + deploy SA | source, images, deploy creds |

## Data stores

| ID | Store | Boundary | Engine | Data class | Notes |
|----|-------|----------|--------|------------|-------|
| DS1 | orders DB | TB4 | Cloud SQL PostgreSQL | business + PII | system of record |
| DS2 | customers DB | TB4 | Cloud SQL PostgreSQL | **PII** | accounts, users, contacts |
| DS3 | pricing DB | TB4 | Cloud SQL PostgreSQL | **confidential** | per-tenant contract pricing |
| DS4 | payments DB | TB4 | Cloud SQL PostgreSQL | **payment metadata** | intents, tokens, last-4 |
| DS5 | catalog/cart | TB4 | Firestore | business | documents, carts |
| DS6 | cache/session | TB4 | Memorystore (Redis) | sessions, hot data | rate-limit counters |
| DS7 | invoices bucket | TB4 | Cloud Storage | **PII (invoices)** | generated PDFs |
| DS8 | uploads bucket | TB4 | Cloud Storage | **PII / customer docs** | buyer uploads |
| DS9 | product-images bucket | TB4 | Cloud Storage | public-ish media | served via CDN |
| DS10 | web bucket | TB1 | Cloud Storage | public | static SPA |
| DS11 | analytics warehouse | TB4 | BigQuery | confidential + PII | reporting |
| DS12 | llm_logs | TB4 | BigQuery | **prompts/responses (PII + pricing)** | assistant logs |
| DS13 | vector store | TB4 | Vertex AI Vector Search | catalog + order embeddings | RAG index |
| DS14 | secrets | cross-cutting | Secret Manager | **credentials** | intended secret source |
| DS15 | image registry | TB7 | Artifact Registry | container images | CI/CD output |

## Data flows (edges)

| ID | From → To | Protocol | Crosses | Carries |
|----|-----------|----------|---------|---------|
| F1 | EE1 Buyer → P2 LB | HTTPS | TB1 | requests, JWT |
| F2 | P4 Gateway → P9 order-service | HTTP | TB2 | order requests |
| F3 | P9 order → P8 pricing | HTTP/gRPC | TB3 | tenant pricing lookups |
| F4 | P9 order → DS1 orders DB | SQL | TB4 | order writes |
| F5 | P9 order → Pub/Sub | publish | TB3 | `order.placed` |
| F6 | EE3 Payment → P11 payment (webhook) | HTTPS inbound | TB5/TB1 | capture confirmation |
| F7 | P11 payment → EE3 Payment API | HTTPS | TB5 | payment intents |
| F8 | P16 assistant → DS13 vector store | gRPC | TB4 | RAG retrieval |
| F9 | P16 assistant → Vertex AI / EE6 LLM | HTTPS | TB5 | prompts + context |
| F10 | P16 assistant → DS12 llm_logs | insert | TB4 | prompts/responses |
| F11 | P10 inventory → EE5 ERP | HTTPS | TB5 | stock sync |
| F12 | P18 Cloud Build → GKE / DS15 | deploy/push | TB7 | images, manifests |
| F13 | EE2 operator → P6 Admin → P8 pricing | HTTPS/HTTP | TB6/TB3 | pricing changes |
| F14 | services → DS14 Secret Manager | API | cross | credentials (intended) |
