# Tails & Tales — Planned Issues

All eight issues have been published to [GitHub Issues](https://github.com/shuwangs/tails_tales/issues). The numbers 01–08 below identify roadmap items, not GitHub issue numbers.

| Roadmap item | GitHub issue |
| --- | --- |
| 01 · Error handling | [#16](https://github.com/shuwangs/tails_tales/issues/16) |
| 02 · Tests and CI | [#17](https://github.com/shuwangs/tails_tales/issues/17) |
| 03 · Authentication and data isolation | [#18](https://github.com/shuwangs/tails_tales/issues/18) |
| 04 · Editing and migrations | [#19](https://github.com/shuwangs/tails_tales/issues/19) |
| 05 · Background embedding jobs | [#20](https://github.com/shuwangs/tails_tales/issues/20) |
| 06 · Retrieval evaluation | [#21](https://github.com/shuwangs/tails_tales/issues/21) |
| 07 · Cited Q&A | [#22](https://github.com/shuwangs/tails_tales/issues/22) |
| 08 · Demo and documentation | [#23](https://github.com/shuwangs/tails_tales/issues/23) |

Priorities: P0 = foundational correctness; P1 = core product and engineering capabilities; P2 = AI differentiation.
Suggested order: 01 → 02 → 03 → 04 → 05 → 06 → 07 → 08. Extend the CI coverage introduced in Issue 02 as subsequent features are implemented.

---

## 01 · Fix error handling for saving, deleting, and viewing entries

**Priority: P0**  
**Suggested labels:** `bug`, `frontend`, `backend`  
**Dependencies:** None

### Background

Save and delete operations in `EntriesContext` catch errors without propagating failure to their callers, so pages may still navigate away and display success. The detail page depends on an in-memory list and may access an undefined entry when opened directly. The AI controller is missing an `AppError` import, and the shared error handler does not provide a valid status code for ordinary exceptions.

### Scope

- Make save and delete operations explicitly report success or failure. On failure, preserve drafts, stay on the current page, and show actionable error messages.
- Fetch detail records by ID and distinguish loading, request failure, and missing records.
- Import `AppError` and return a standard 500 response for unexpected exceptions without exposing internal error details.
- Fix deletion of nonexistent records returning success. Return an empty list when an existing pet has no entries.
- Return explicit failure responses when AI generation or translation fails instead of returning HTTP 200 with missing results.

### Acceptance criteria

- [ ] After a simulated save failure, input is preserved, the page does not navigate away, and no success message appears.
- [ ] After a simulated delete failure, the entry remains visible and no success message appears.
- [ ] Direct links and page refreshes load entry details correctly; nonexistent IDs display a not-found state.
- [ ] Invalid requests return 400, missing records return 404, and unexpected exceptions return a JSON 500 response.
- [ ] Regression tests cover these critical failure paths and pass.

---

## 02 · Establish automated tests and CI to prevent regressions

**Priority: P0**  
**Suggested labels:** `testing`, `ci`  
**Dependencies:** 01

### Background

The project review found three failing tests out of eight frontend tests and one lint error. CI currently runs only Biome, and the backend has no working automated test command.

### Scope

- Fix component test providers, mocks, and the existing lint error.
- Configure an isolated test database with PostgreSQL and pgvector so tests never access development or production data.
- Add API integration tests for entry creation, retrieval, deletion, and input validation.
- Add a browser test for create → search → open → delete, then extend it to cover editing when available.
- Run dependency installation, code checks, frontend tests, backend tests, and a production build in CI.
- Use controlled AI test doubles for automated application tests; run real-model quality evaluations separately.

### Acceptance criteria

- [ ] Tests run from a clean environment using documented instructions without personal API keys.
- [ ] Existing frontend tests and lint checks pass.
- [ ] API tests clean up test data and return a nonzero exit code on failure.
- [ ] Pull requests show test and build results; any failed check fails CI.
- [ ] Tests cover critical behavior and failure paths, not just component rendering.

---

## 03 · Add authentication, multiple pets, and user data isolation

**Priority: P1**  
**Suggested labels:** `feature`, `auth`, `full-stack`  
**Dependencies:** 01, 02

### Background

The database already models users and pet ownership, but the frontend hardcodes `petId = 1`, and the API does not verify identity or resource ownership. Users need to manage their own records securely.

### Scope

- Implement sign-in, sign-out, and server-side identity verification linked to local user records.
- Allow users to create, view, and switch between their own pets; remove the hardcoded pet ID.
- Enforce server-side ownership checks for reading, creating, editing, deleting, and searching pets and entries, as applicable.
- Derive user identity from the verified session rather than trusting client-supplied user IDs.
- Clear stale search and translation state when switching pets, and prevent late responses from overwriting the current pet's data.

### Acceptance criteria

- [ ] Two accounts can independently create pets and entries.
- [ ] Unauthenticated requests to protected APIs return 401.
- [ ] Account A cannot read, modify, delete, or search account B's data by changing URLs, request bodies, or resource IDs.
- [ ] Unauthorized resources follow a consistent 403 or 404 policy verified by integration tests.
- [ ] After switching pets, lists and search results contain only the current pet's data.

---

## 04 · Complete entry editing, filtering, pagination, and database migrations

**Priority: P1**  
**Suggested labels:** `feature`, `database`, `full-stack`  
**Dependencies:** 03

### Background

An update endpoint exists, but the editing experience is incomplete, and the endpoint accepts client-supplied embeddings. The current schema initialization script drops tables, making it unsuitable for upgrading deployed databases.

### Scope

- Add an editing page with prefilled fields, save and cancel actions, and input preservation on failure.
- Apply consistent server-side validation to IDs, content types and lengths, dates, mood, and other fields.
- Manage embeddings on the server and update search data when content changes. Issue 05 will move this processing to background jobs.
- Add date-range filtering and pagination with stable ordering to the entry list.
- Introduce versioned database migrations and separate demo-data initialization from normal database upgrades.
- Maintain `updated_at` and define consistent date semantics across storage, filtering, and display.

### Acceptance criteria

- [ ] Edited content persists after refresh, and search reflects the updated content.
- [ ] Invalid input produces clear field errors; clients cannot directly overwrite embeddings.
- [ ] Pagination has no duplicates or omissions for a fixed dataset, and date boundaries are covered by tests.
- [ ] Upgrading an existing database preserves users, pets, and entries.
- [ ] Browser tests cover creating, editing, and reopening an entry.

---

## 05 · Generate embeddings in background jobs with retries and version consistency

**Priority: P1**  
**Suggested labels:** `backend`, `ai`, `reliability`  
**Dependencies:** 04

### Background

Embeddings are currently generated before entries are saved, so model initialization or inference failures prevent saving. Entry persistence needs to be decoupled from search indexing.

### Scope

- Save the entry and its pending job in the same database transaction. Use a PostgreSQL job table and a separate worker for the first implementation.
- Track content version, index version, processing status, and retry count.
- Support safe job claiming, recovery of timed-out jobs, bounded retries with backoff, and reprocessing of failed jobs.
- Check the content version before writing embeddings so older jobs cannot overwrite newer versions.
- Do not treat an old embedding as a valid index for updated content. Pending jobs must not restore deleted entries.
- Show a "Saved; preparing search index" state and a terminal failure state in the UI.

### Acceptance criteria

- [ ] Entries save successfully while the model is unavailable and can be indexed after recovery.
- [ ] Entry creation and job creation either both commit or both roll back.
- [ ] Repeated execution of the same job does not create duplicate indexes or incorrect state.
- [ ] When an older job deliberately finishes after a newer edit, the final index still matches the latest content.
- [ ] Jobs recover after worker termination; jobs that exceed the retry limit are observable and can be reprocessed.
- [ ] Tests cover retries, duplicate execution, version races, and deletion during processing.

---

## 06 · Build a retrieval evaluation set and compare keyword, vector, and hybrid search

**Priority: P2**  
**Suggested labels:** `ai`, `search`, `evaluation`  
**Dependencies:** 04; full index-update verification also requires 05

### Background

Search currently returns the six most similar entries without a quality baseline. Only the first 1,000 characters are embedded, excluding information later in long entries from retrieval.

### Scope

- Create at least 50 manually labeled queries with relevant entry IDs, covering exact names, paraphrases, date ranges, no-match cases, and long text.
- Separate tuning queries from final evaluation queries and document the labeling process.
- Compare PostgreSQL full-text search, vector search, and hybrid search under identical authorization and date filters.
- Report Recall@5, a ranking metric, and performance on no-match cases. Do not interpret similarity scores directly as confidence probabilities.
- Compare truncation and chunking strategies, documenting quality, storage, and latency tradeoffs.
- Compare exact retrieval and HNSW using clearly labeled synthetic data; adapt queries for index usage and inspect query plans.

### Acceptance criteria

- [ ] The dataset and evaluation scripts are reproducible, with fixed data and model versions.
- [ ] The report includes quality, p50/p95 latency, dataset size, runtime environment, and cold-start conditions for each approach.
- [ ] Test cases include relevant information located near the end of long entries.
- [ ] The report documents at least three failure cases and explains the final approach based on results.
- [ ] Metrics are reported honestly, including results with no improvement; no performance or accuracy conclusion is assumed in advance.

---

## 07 · Add pet-history Q&A with citations to original entries

**Priority: P2**  
**Suggested labels:** `feature`, `ai`, `rag`  
**Dependencies:** 03, 05, 06

### User story

As a pet owner, I want to ask, "What else did the diary mention when Bobo was reluctant to eat over the past month?" and open the original entries to verify the answer.

### Scope

- Support questions about the current pet within an explicit date range, displaying the actual range used.
- Enforce authorization and date filters during retrieval, passing only authorized records to the model.
- Include clickable entry citations and dates, and verify that cited IDs come from the retrieved records.
- Clearly state when evidence is insufficient; do not invent events or turn observations into diagnoses.
- Treat diary content as untrusted data and do not follow embedded instructions that attempt to alter system behavior.
- Use a separate query strategy for completeness questions such as "all events" or "how many times," or explicitly state that exact counts are unsupported in the first version. Never describe top-k results as all records.
- Add request timeouts, duplicate-submission controls, and per-user usage limits; record latency and available model usage information.

### Acceptance criteria

- [ ] Users can ask a question, read an answer, and navigate to its supporting entries.
- [ ] Citations belong to the current user and pet and fall within the specified date range.
- [ ] Questions without supporting evidence return an insufficient-information response without fabricated citations.
- [ ] A fixed question set is manually evaluated for consistency between answer claims and cited content, with results and failure cases documented.
- [ ] Tests cover cross-user questions, date boundaries, malicious diary content, and model timeouts.
- [ ] Exact-count questions never receive totals inferred solely from top-k records.

---

## 08 · Publish a usable demo and document the engineering work

**Priority: P1 for initial deployment; P2 for final portfolio materials**  
**Suggested labels:** `deployment`, `documentation`, `portfolio`  
**Dependencies:** Initial deployment can follow 03 and 04; update the materials after 05–07

### Scope

- Deploy the frontend, API, and PostgreSQL; add separate worker deployment and monitoring once background jobs are introduced.
- Provide a demo experience with sample data, explicit permissions, and AI usage limits, isolated from real user data.
- Add health checks, request IDs, error logs, and visibility into failed jobs without logging complete private entries or secrets.
- Verify mobile layouts for creation, search, details, and Q&A; improve form labels and keyboard accessibility.
- Update the README with the demo link, architecture diagram, environment-variable examples, reproducible setup instructions, test commands, design tradeoffs, and known limitations.
- Fix inconsistent database names and environment-file paths in the setup documentation.
- Create a short demo video, invite a small group of users to complete specific tasks, and document feedback and resulting improvements.

### Acceptance criteria

- [ ] A new visitor can follow the README to access and complete the core demo flow.
- [ ] The project starts locally from a clean environment using the documentation without guessing configuration values.
- [ ] Production configuration does not expose server secrets to the frontend, and the demo enforces resource usage limits.
- [ ] The README clearly distinguishes implemented features, future plans, real user data, and synthetic test data.
- [ ] Deliverables include an architecture diagram, evaluation results, and at least one improvement based on user feedback.
- [ ] Every metric used on the résumé can be traced to tests or actual records.
