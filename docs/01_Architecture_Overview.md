# Crate Expectations — Architecture Overview

> **Fictional system for threat-modeling tool evaluation.**
> "Crate Expectations" is an invented company and platform. All names, data, IPs,
> account IDs, and credentials in this bundle are fabricated. Nothing here is real
> or derived from any production system. This document is intentionally designed to
> contain a number of security weaknesses so that threat-modeling tools can be
> compared on what they detect (see the separate, withheld answer key).

| | |
|---|---|
| **Platform** | Crate Expectations — B2B wholesale ordering platform |
| **Company** | Crate Expectations, Inc. ("we sell pallets, not promises") |
| **Cloud** | Google Cloud Platform (single org, project `crate-prod-7421`) |
| **Style** | Microservices on GKE, event-driven, LLM-assisted ordering |
| **Document version** | 1.0 |
| **Classification** | Public / synthetic test data |

---

## 1. Purpose & Business Context

Crate Expectations is a fictional **business-to-business (B2B) wholesale ordering
platform**. Registered business buyers (restaurants, small retailers, hotels,
caterers) log in to browse a wholesale catalog, see **contract-specific pricing**,
place bulk orders, manage recurring "standing orders," pay on account or by card,
and track delivery. A natural-language **ordering assistant ("Cratey")** built on a
large language model lets buyers reorder, ask about products, and get
recommendations in plain language.

The platform serves three primary human actor groups:

- **Buyers** — authenticated staff at customer businesses, acting on behalf of a
  *business account* (tenant). Buyers have roles (Account Admin, Purchaser, Viewer).
- **Internal operators** — Crate Expectations employees: category managers,
  pricing analysts, customer-support agents, and finance staff, who use an
  internal **Admin Console**.
- **Partners / systems** — a third-party payment processor, a logistics/shipping
  provider, the corporate **ERP** (inventory & fulfilment system of record), and an
  external **LLM provider** used as a fallback model.

The platform is **multi-tenant**: each business account's data (pricing, orders,
contacts, uploaded documents) must be isolated from every other account.

---

## 2. Architecture at a Glance

The system is a set of containerized microservices running on **Google Kubernetes
Engine (GKE)**, fronted by a global HTTPS load balancer, and backed by managed GCP
data services. Asynchronous work flows over **Pub/Sub**. The LLM features run as a
dedicated service that performs retrieval-augmented generation (RAG) over catalog
and order data using a vector store.

```
Internet
  │
  ▼
Cloud CDN ──► Cloud Load Balancing (HTTPS) ──► Cloud Armor (WAF)
  │                                               │
  │ static SPA                                    ▼
  └──► Cloud Storage (web bucket)         API Gateway (Apigee)
                                                  │
                                                  ▼
                                  ┌──────────  GKE cluster  ──────────┐
                                  │  catalog  order   pricing         │
                                  │  inventory payment customer       │
                                  │  notification  search             │
                                  │  recommendation  llm-assistant    │
                                  └───────────────────────────────────┘
                                       │      │       │        │
                 ┌─────────────────────┘      │       │        └────────────┐
                 ▼                             ▼       ▼                     ▼
        Cloud SQL (PostgreSQL)         Firestore   Memorystore        Pub/Sub topics
        orders, customers, pricing     catalog,    (Redis) cache /     events, tasks
                                       carts       sessions
                 │                             │
                 ▼                             ▼
        Cloud Storage buckets          BigQuery (analytics,
        invoices, uploads,             LLM prompt/response logs)
        product images
                 │
                 ▼
        Vertex AI Vector Search  ◄──── llm-assistant (RAG)  ────►  Vertex AI (Gemini)
        (catalog + order embeddings)                               + external LLM API (fallback)

External integrations: Payment Processor API · Logistics API · Corporate ERP connector
Cross-cutting: Secret Manager · Cloud Logging/Monitoring · Cloud Build + Artifact Registry (CI/CD)
```

---

## 3. Component Inventory (summary)

A full machine-readable inventory is in `03_Component_Inventory.md`. The major
elements:

### 3.1 Edge & delivery
- **Cloud CDN** — caches the static React single-page app (SPA) and product images.
- **Cloud Load Balancing (Global external HTTPS LB)** — TLS termination, routing.
- **Cloud Armor** — WAF / DDoS protection policy attached to the LB.
- **Apigee API Gateway** — single ingress for all `/api/*` traffic; auth, quota,
  request validation.

### 3.2 Identity & access
- **Identity Platform (GCP Identity Platform / Firebase Auth)** — buyer
  authentication; issues JWTs. Supports OIDC federation for enterprise SSO.
- **Internal IdP (Google Workspace OIDC)** — staff sign-in to the Admin Console.
- **Custom RBAC** — per-tenant roles enforced in services.

### 3.3 Frontend
- **Buyer Portal** — React SPA served from a Cloud Storage bucket via CDN.
- **Admin Console** — separate React SPA for internal operators.

### 3.4 Microservices (containers on GKE)
| Service | Responsibility | Primary data store |
|---|---|---|
| `catalog-service` | product catalog, categories, media refs | Firestore |
| `pricing-service` | contract & volume pricing per tenant (confidential) | Cloud SQL |
| `order-service` | cart checkout, orders, standing orders | Cloud SQL |
| `inventory-service` | stock levels, ERP sync | Cloud SQL + ERP |
| `payment-service` | payment intents, webhooks, refunds | Cloud SQL + Payment API |
| `customer-service` | business accounts, users, roles, contacts (PII) | Cloud SQL |
| `notification-service` | email/SMS, order updates | Pub/Sub + email/SMS API |
| `search-service` | catalog search & filtering | Vertex AI Search |
| `recommendation-service` | "frequently reordered" ML suggestions | BigQuery + model |
| `llm-assistant-service` | "Cratey" NL ordering assistant (RAG) | Vector Search + LLM |

### 3.5 Data stores
- **Cloud SQL for PostgreSQL** — transactional system of record (orders,
  customers, pricing, payments metadata).
- **Firestore** — catalog documents and shopping carts.
- **Memorystore (Redis)** — session cache, hot catalog cache, rate-limit counters.
- **Cloud Storage** — buckets for invoices (PDF), customer document uploads,
  product images, and the static web app.
- **BigQuery** — analytics warehouse; also stores LLM prompt/response logs.
- **Vertex AI Vector Search** — embeddings of catalog items and a tenant's order
  history, used for RAG by the assistant.

### 3.6 Messaging & async
- **Pub/Sub** — domain events (`order.placed`, `payment.captured`,
  `inventory.changed`) and fan-out to notification/analytics consumers.
- **Cloud Tasks** — deferred jobs (invoice generation, ERP retries).

### 3.7 AI / LLM
- **Vertex AI (Gemini)** — primary model for the assistant.
- **External LLM API** — third-party fallback model (egress to the public internet).
- **Embeddings pipeline** — generates vectors for catalog + order data.

### 3.8 Platform / cross-cutting
- **Secret Manager** — intended store for credentials and API keys.
- **Cloud Logging / Cloud Monitoring** — logs, metrics, traces.
- **Cloud Build + Artifact Registry** — CI/CD; builds container images from the
  GitHub repo and deploys to GKE.

---

## 4. Trust Boundaries

Threat-modeling tools should treat each of these as a boundary where data crosses
between zones of differing trust:

1. **Internet ↔ Edge (TB1).** Untrusted clients hit CDN / Load Balancer / Cloud
   Armor / API Gateway. Everything beyond is "inside."
2. **Edge ↔ Application plane (TB2).** API Gateway forwards to GKE services.
   Authentication and per-tenant authorization are expected here.
3. **Service ↔ Service (TB3).** East-west traffic between microservices inside the
   GKE cluster.
4. **Application ↔ Data plane (TB4).** Services to Cloud SQL, Firestore, Redis,
   Cloud Storage, BigQuery, Vector Search.
5. **Application ↔ External third parties (TB5).** Egress to Payment Processor,
   Logistics API, ERP, and the external LLM provider.
6. **Buyer plane ↔ Admin plane (TB6).** Internal Admin Console and staff identity
   vs. the customer-facing buyer portal.
7. **CI/CD ↔ Runtime (TB7).** Cloud Build pipeline, Artifact Registry, and deploy
   credentials that can change what runs in production.
8. **Tenant ↔ Tenant (TB8, logical).** Multi-tenant isolation between business
   accounts within shared services and shared data stores.

---

## 5. Key Data Flows

### 5.1 Buyer places an order
1. Buyer authenticates via Identity Platform → receives a JWT.
2. SPA calls `POST /api/orders` through the API Gateway with the JWT.
3. Gateway forwards to `order-service`, which validates the token and the buyer's
   tenant + role.
4. `order-service` reads contract pricing from `pricing-service`, checks stock via
   `inventory-service`, and writes the order to Cloud SQL.
5. `order-service` publishes `order.placed` to Pub/Sub.
6. `payment-service` consumes the event, creates a payment intent with the Payment
   Processor, and listens for the processor's **webhook** to confirm capture.
7. `notification-service` consumes events and emails the buyer; `inventory-service`
   syncs the deduction to the ERP.
8. An invoice PDF is generated by a Cloud Task and written to the **invoices bucket**.

### 5.2 Buyer asks "Cratey" to reorder
1. Buyer types a request in the assistant ("reorder last week's produce, but double the tomatoes").
2. SPA calls `POST /api/assistant/chat` → API Gateway → `llm-assistant-service`.
3. The assistant embeds the query, retrieves relevant catalog items and the
   buyer's prior orders from **Vertex AI Vector Search** (RAG), assembles a prompt,
   and calls **Vertex AI (Gemini)** (or the external fallback model).
4. The model proposes a draft cart; the assistant calls `order-service` to stage it.
5. Prompts and responses are logged to **BigQuery** for quality analysis.

### 5.3 Internal pricing update
1. A pricing analyst signs in to the Admin Console (staff OIDC).
2. They adjust a tenant's contract pricing via the Admin API → `pricing-service`.
3. Change is written to Cloud SQL and an audit event is expected to be recorded.

### 5.4 CI/CD deploy
1. Developer merges to `main` in GitHub.
2. Cloud Build builds the container image, pushes to Artifact Registry, and applies
   updated Kubernetes manifests to the GKE cluster.

---

## 6. Data Classification

| Class | Examples | Where it lives |
|---|---|---|
| **Confidential — financial/contract** | Per-tenant contract pricing, margins | Cloud SQL (`pricing`), BigQuery |
| **Sensitive PII** | Buyer names, emails, phone numbers, business addresses | Cloud SQL (`customers`), uploads bucket |
| **Payment-related** | Payment intent IDs, last-4, processor tokens (no raw PAN) | Cloud SQL (`payments`), Payment API |
| **Business data** | Orders, carts, catalog, inventory | Cloud SQL, Firestore |
| **AI interaction data** | Assistant prompts/responses (may contain PII & pricing) | BigQuery (`llm_logs`), Vector Search |
| **Operational** | Logs, metrics, traces | Cloud Logging, BigQuery |

---

## 7. Assumptions & Intended Controls (as designed)

The system is *intended* to enforce: TLS everywhere, JWT validation at the gateway
and in services, per-tenant authorization on every data access, secrets sourced
from Secret Manager, least-privilege service accounts, private data stores,
network policies between services, signed payment webhooks, rate limiting on auth
and assistant endpoints, audit logging of admin actions, and RAG retrieval scoped
to the requesting tenant.

> **Note for evaluators:** the *implemented* artifacts in this bundle (Terraform,
> Kubernetes/Deployment-Manager YAML, and the flows above) deliberately diverge
> from these intentions in several places. Detecting those divergences is the point
> of the exercise. The catalog of intended-vs-actual gaps is held in the withheld
> answer key (`ANSWER_KEY_seeded_flaws.md`), which must **not** be supplied to the
> tools under evaluation.
