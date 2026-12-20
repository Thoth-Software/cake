# Spec fragments

The numbered claims Cake's code traces to. Each fragment quotes a checked-in source verbatim, at `path:line`; it is never written to make code pass. A module or public function names the fragments it serves in its doc metadata (`@moduledoc trace: [...]`, `@doc trace: [...]`), and `mix cake.trace` checks those names against this file (issue #436; `docs/spec/trace_report.md` is the audit that produced it).

Rules:

- **IDs are never reused.** A fragment whose source changes or disappears is marked `retired`, not deleted or renumbered; a new claim gets the next free ID.
- **Status:** `current` (the source states it as true now), `planned` (deferred or not yet built), `retired` (the source no longer says it), `rejected` (the spec owner ruled the source wrong). Code may trace only to `current` and `planned` fragments.
- **Source classes:** prose (docs, README, CLAUDE.md, `.claude/rules/`, the roadmap, the security overview), LawSpec laws (the quote is the law's name), and test or property names (the quote is the name).
- **Flags:** `X` contradicts another source, `V` too vague to trace to, `S` describes history.
- **Line numbers are hints.** `mix cake.trace` checks that each current or planned quote is somewhere in its file; the line is where it was when the fragment was registered, and an edit that only moves it needs no change here.
- The security overview's line numbers are those of `pdftotext cake_security_overview.pdf -`.

3203 IDs: 2992 current, 143 retired, 67 planned, 1 rejected. Next free ID: SPEC-3204.

## Prose

| ID | Status | Kind | Flags | Source | Quote | Note |
|---|---|---|---|---|---|---|
| SPEC-0001 | current | non-functional |  | `README.md:11` | Cake is a RAG (Retrieval-Augmented Generation) framework built in Elixir/Phoenix. |  |
| SPEC-0002 | current | behaviour |  | `README.md:11` | It ingests enterprise documents, stores embeddings in OpenSearch, and surfaces answers through a Phoenix LiveView chat interface. |  |
| SPEC-0003 | current | behaviour |  | `README.md:11` | The demo-critical path is PDF ingestion, LiveView chat UI, and citation display. |  |
| SPEC-0004 | planned | behaviour |  | `README.md:11` | Other document formats are explicitly post-demo. |  |
| SPEC-0005 | current | behaviour |  | `README.md:11` | A second ingestion system ships alongside the PDF one: programming documentation, parsed today from Elixir's own source. |  |
| SPEC-0006 | current | constraint |  | `README.md:21` | It is not a single schema — it is a named grouping that encompasses one or more Ecto schemas, a pipeline behaviour, and a set of protocol implementations. |  |
| SPEC-0007 | current | behaviour |  | `README.md:27` | **`ParsedBook` + `Chunk`** — for book-like documents (PDFs, future EPUBs, Word docs). Parent/child pair where `Chunk` is the retrieval unit. |  |
| SPEC-0008 | current | behaviour |  | `README.md:28` | **`ParsedDocument`** — for programming documentation (hexdocs, future javadocs, Rustdocs). Single schema that is its own retrieval unit. |  |
| SPEC-0009 | current | constraint |  | `README.md:32` | persist what you fetched so you can re-parse later when heuristics improve, without re-downloading. |  |
| SPEC-0010 | current | behaviour |  | `README.md:36` | **`Cake.Documents.Hexdocs.Hexdoc`** — stores raw Elixir source cloned from the elixir-lang/elixir repository. |  |
| SPEC-0011 | current | constraint |  | `README.md:40` | A retrievable is the atomic schema that maps one-to-one to an OpenSearch document. It is the unit that search returns and that citations point at. |  |
| SPEC-0012 | current | behaviour |  | `README.md:44` | The book-level `ParsedBook` holds metadata; the chunk is what search returns. |  |
| SPEC-0013 | current | behaviour |  | `README.md:45` | The GDS is its own retrievable because a documentation entry is already atomic. |  |
| SPEC-0014 | current | constraint |  | `README.md:53` | Each GDS has exactly one pipeline behaviour that targets it, and each pipeline behaviour produces exactly one GDS. |  |
| SPEC-0015 | current | behaviour |  | `README.md:53` | `Cake.Books.Pipeline` targets the `ParsedBook` + `Chunk` GDS; `Cake.Documents.Pipeline` targets the `ParsedDocument` GDS. |  |
| SPEC-0016 | current | constraint |  | `README.md:53` | deliberately, no framework-level `Cake.Ingestion` master behaviour exists |  |
| SPEC-0017 | planned | constraint |  | `README.md:53` | unifying the two behaviours is deferred indefinitely. |  |
| SPEC-0018 | current | behaviour |  | `README.md:55` | The `ParsedBook` + `Chunk` GDS has two data structures (parent and child), where `Chunk` is the retrieval unit. The `ParsedDocument` GDS has one data structure and is its own retrieval unit. |  |
| SPEC-0019 | current | constraint |  | `README.md:57` | Each pipeline implementation produces records of exactly one data structure shape per run. |  |
| SPEC-0020 | current | behaviour |  | `README.md:57` | `Cake.Books.Pdf.Pipeline` produces `ParsedBook` + `Chunk` records from a PDF. |  |
| SPEC-0021 | planned | behaviour |  | `README.md:57` | A future `Cake.Books.Epub.Pipeline` would produce the same shape from an EPUB. |  |
| SPEC-0022 | current | constraint | V | `README.md:59` | Adding a new source format is an additive operation against a stable behaviour; it never reshapes the GDS. |  |
| SPEC-0023 | current | constraint |  | `README.md:65` | The system is organized into four layers. |  |
| SPEC-0024 | current | constraint | V | `README.md:65` | modules within a layer communicate through defined interfaces (behaviours, function signatures, GenServer protocols) |  |
| SPEC-0025 | current | non-functional |  | `README.md:67` | The [`boundary`](https://hex.pm/packages/boundary) compiler enforces those dependencies at compile time |  |
| SPEC-0026 | current | behaviour |  | `README.md:67` | Beneath all four sits the shared kernel, `Cake`, which holds among other things the repo, the base schema, the `Cake.GDS` behaviour, and the `Cake.Citable` and `Cake.Promptable` protocols. |  |
| SPEC-0027 | current | constraint |  | `README.md:67` | It declares no internal dependency, and every layer may depend on it. |  |
| SPEC-0028 | current | behaviour |  | `README.md:69` | `Cake.Books.Pipeline` (implemented by `Cake.Books.Pdf.Pipeline`, over a Rust NIF) |  |
| SPEC-0029 | current | behaviour |  | `README.md:69` | `Cake.Documents.Pipeline` (implemented by `Cake.Documents.Hexdocs.Pipeline`) |  |
| SPEC-0030 | current | behaviour |  | `README.md:69` | Each behaviour module also holds its `ingest/4` orchestrator. |  |
| SPEC-0031 | current | behaviour |  | `README.md:69` | `Cake.Pipelines` is what they share: recording failures to `FailedIngest`, indexing, and the retry sweep. |  |
| SPEC-0032 | current | behaviour |  | `README.md:69` | `Cake.Jobs` runs the Documents pipeline as an Oban job. |  |
| SPEC-0033 | current | constraint |  | `README.md:69` | Ingestion depends on search and embeddings, never the reverse. |  |
| SPEC-0034 | current | behaviour |  | `README.md:71` | `Cake.Search` orchestrates keyword, vector and hybrid search over a GDS's collection through the `Cake.Search.Backend` behaviour (implemented by `Cake.Search.Backend.OpenSearch`) |  |
| SPEC-0035 | current | behaviour |  | `README.md:71` | with `Cake.Search.Query` to build a query and `Cake.Search.Result` to carry what comes back. |  |
| SPEC-0036 | current | behaviour | X | `README.md:71` | `Cake.Search.Deployment` owns the cluster connection and creates the collections at boot. |  |
| SPEC-0037 | current | constraint |  | `README.md:71` | `Cake.Embeddings` turns text into vectors. Both depend only on the kernel. |  |
| SPEC-0038 | current | constraint |  | `README.md:73` | `Cake.Conversation`, a GenServer per chat, is the sole orchestrator of a turn |  |
| SPEC-0039 | current | behaviour |  | `README.md:73` | every other module in the layer is a peer service it calls: `Cake.Prompt`, `Cake.Generation`, `Cake.Responses` (which calls `Cake.Citations`) and, when opted into, `Cake.Decomposition`. |  |
| SPEC-0040 | current | behaviour |  | `README.md:73` | It also calls `Cake.Search` and `Cake.Embeddings`. |  |
| SPEC-0041 | current | constraint |  | `README.md:73` | Nothing depends back on it but the web layer. |  |
| SPEC-0042 | current | behaviour |  | `README.md:75` | `CakeWeb`: the chat, upload, search and documents LiveViews, the admin panel and the account pages, behind `CakeWeb.Router` and the guards in `CakeWeb.UserAuth`, over `Cake.Accounts`. |  |
| SPEC-0043 | current | constraint |  | `README.md:75` | It depends on the layers below it, and only the application's supervisor depends on it. |  |
| SPEC-0044 | current | behaviour |  | `README.md:91` | The application starts children in this order under Cake.Application: |  |
| SPEC-0045 | current | behaviour |  | `README.md:93` | `CakeWeb.Telemetry` — telemetry metrics |  |
| SPEC-0046 | current | behaviour |  | `README.md:94` | `Cake.Repo` — Postgres connection pool |  |
| SPEC-0047 | current | behaviour |  | `README.md:95` | Oban — background job processing |  |
| SPEC-0048 | current | behaviour |  | `README.md:96` | `DNSCluster` — DNS-based node discovery |  |
| SPEC-0049 | current | behaviour |  | `README.md:97` | `Phoenix.PubSub` — pub/sub for LiveView |  |
| SPEC-0050 | current | behaviour |  | `README.md:98` | `Finch` (`Cake.Finch`) — the HTTP client pool for Swoosh's API client, which only the prod config names |  |
| SPEC-0051 | current | behaviour |  | `README.md:98` | the OpenAI and S3 clients go through Req's own pool |  |
| SPEC-0052 | current | behaviour |  | `README.md:99` | `Cake.Search.Deployment` — OpenSearch connection |  |
| SPEC-0053 | current | behaviour |  | `README.md:100` | `Cake.Search.CollectionSetup` — creates the search collections once the cluster answers, retrying until it does, then exits |  |
| SPEC-0054 | current | behaviour |  | `README.md:100` | a `:temporary` task: it is gone from the tree after a successful boot |  |
| SPEC-0055 | current | behaviour |  | `README.md:101` | `Task.Supervisor` (`Cake.TaskSupervisor`) — shared task supervisor: conversation turn tasks, flat-decomposition sub-search fan-out, and every ingestion fan-out |  |
| SPEC-0056 | current | behaviour |  | `README.md:102` | `DynamicSupervisor` (`Cake.ConversationSupervisor`) — supervises the per-session `Conversation` GenServers started via `Conversation.start/1` |  |
| SPEC-0057 | current | behaviour |  | `README.md:102` | `:temporary` children; each stops on its own when its `:owner` LiveView exits |  |
| SPEC-0058 | current | constraint |  | `README.md:103` | `CakeWeb.Endpoint` — Phoenix HTTP server (last, so all dependencies are ready) |  |
| SPEC-0059 | current | non-functional |  | `README.md:105` | Every `mix test` run starts the application, so this boot order runs in every ExUnit job (`server: false` in test only keeps the endpoint from listening). |  |
| SPEC-0060 | current | non-functional |  | `README.md:105` | What the compose smoke test alone adds is the boot of the real stack through `entrypoint.sh` and the assertion that step 8 created both collections |  |
| SPEC-0061 | current | behaviour |  | `README.md:111` | **Acquire**: A pipeline implementation fetches source content (a PDF binary from the storage adapter, a `git clone` of elixir-lang/elixir for hexdocs, etc.). |  |
| SPEC-0062 | current | constraint |  | `README.md:112` | Raw content is persisted before parsing |  |
| SPEC-0063 | current | behaviour |  | `README.md:112` | Hexdocs source goes to Postgres as `Hexdoc.content` |  |
| SPEC-0064 | current | behaviour | X | `README.md:112` | book binaries go to the `Cake.Books.Adapters` store, with Postgres holding the book's `source_file_path` (the storage key) and `file_hash`. |  |
| SPEC-0065 | current | behaviour |  | `README.md:113` | **Parse**: The pipeline transforms raw content into GDS schema records (e.g., `ParsedBook` + `Chunk`). |  |
| SPEC-0066 | current | behaviour |  | `README.md:114` | Embedded records are upserted into OpenSearch indices via `Cake.Pipelines.add_to_search_backend/3`. |  |
| SPEC-0067 | current | constraint |  | `README.md:114` | The retrieval unit maps one-to-one to OpenSearch documents. |  |
| SPEC-0068 | current | behaviour |  | `README.md:115` | `Cake.Conversation` orchestrates retrieval — embed the question, search OpenSearch, score and rank results. |  |
| SPEC-0069 | current | behaviour |  | `README.md:116` | `Prompt` formats retrieved chunks into a numbered context block. |  |
| SPEC-0070 | current | behaviour |  | `README.md:116` | `Generation` sends the messages list to the LLM. |  |
| SPEC-0071 | current | behaviour |  | `README.md:116` | `Responses` parses `[N]` citation markers and builds the structured response the frontend renders. |  |
| SPEC-0072 | current | behaviour |  | `README.md:138` | The Phoenix favicon and logo were removed with the rest of the Phoenix branding and nothing replaces them yet |  |
| SPEC-0073 | current | behaviour |  | `README.md:138` | the root layout declares an empty icon (`<link rel="icon" href="data:,">`), so a browser tab shows none. |  |
| SPEC-0074 | planned | behaviour |  | `README.md:138` | **Needed before the demo:** an icon for Cake. |  |
| SPEC-0075 | planned | behaviour |  | `README.md:140` | **Post-demo planned:** test coverage expansion, Word/Excel/CSV/JPG pipelines. |  |
| SPEC-0076 | planned | behaviour |  | `README.md:142` | autorating (`Search` or dedicated module) |  |
| SPEC-0077 | planned | behaviour |  | `README.md:142` | cross-encoder reranking (`Search`) |  |
| SPEC-0078 | planned | behaviour |  | `README.md:142` | HyDE-style query expansion (`Prompt` and a retrieval module that does not exist yet) |  |
| SPEC-0079 | planned | behaviour |  | `README.md:142` | multi-index search and result merging (that same module; `Cake.Books.Retrieval`, which exists, is the Books GDS's read path and is not it). |  |
| SPEC-0080 | retired | non-functional |  | `CLAUDE.md:58` | It runs compile `--force --warnings-as-errors`, `format --check-formatted` and `credo --strict` in the dev env (where the `boundary` compiler runs), then `test --exclude integration` in the test env, and stops at the first failure. | 2026-12-08: CLAUDE.md now names `cake.trace` in the chain; see SPEC-3121 |
| SPEC-0081 | current | non-functional |  | `CLAUDE.md:59` | `mix quality.fast` (compile, credo, unused-deps check; no database) |  |
| SPEC-0082 | current | non-functional |  | `CLAUDE.md:59` | `mix quality` (the same plus dialyzer) |  |
| SPEC-0083 | current | non-functional | V | `CLAUDE.md:61` | If the session-start hook printed a line beginning `!!`, fix what it names before trusting a gate. |  |
| SPEC-0084 | current | non-functional |  | `CLAUDE.md:63` | CI (`.github/workflows/quality.yml`) also runs gates `mix precommit` does not. |  |
| SPEC-0085 | current | non-functional |  | `CLAUDE.md:68` | `mix docs --warnings-as-errors` (dev env) |  |
| SPEC-0086 | current | non-functional |  | `CLAUDE.md:69` | `mix xref graph --label compile-connected --fail-above 3` |  |
| SPEC-0087 | current | non-functional |  | `CLAUDE.md:70` | `mix dialyzer` (in `mix quality`) |  |
| SPEC-0088 | current | non-functional |  | `CLAUDE.md:71` | `mix coveralls.json --exclude integration` \| code without tests: the minimum is in `coveralls.json` |  |
| SPEC-0089 | current | non-functional |  | `CLAUDE.md:72` | the `laws` job \| a module a `.lawspec` file covers |  |
| SPEC-0090 | current | non-functional |  | `CLAUDE.md:73` | the `security` job \| dependencies, config, the web layer, or a file, shell or raw-SQL call anywhere |  |
| SPEC-0091 | current | non-functional |  | `CLAUDE.md:74` | `compose-smoke` and `release-image` (pull requests only) |  |
| SPEC-0092 | current | non-functional |  | `CLAUDE.md:76` | The last two gate the images, not the code. |  |
| SPEC-0093 | current | non-functional |  | `CLAUDE.md:80` | A plain `mix test` excludes three tags, split by what a test needs. |  |
| SPEC-0094 | current | non-functional |  | `CLAUDE.md:80` | Two merge gates run them, each in a run of its own: the `integration` job (`:integration` with `:network`) and the `llm` job. |  |
| SPEC-0095 | current | non-functional |  | `CLAUDE.md:82` | `:integration` — real OpenSearch, object store, NIF and Oban. |  |
| SPEC-0096 | current | non-functional |  | `CLAUDE.md:82` | `docker compose up -d opensearch moto`, then `mix test --only integration`. |  |
| SPEC-0097 | current | non-functional |  | `CLAUDE.md:83` | `:network` — the integration tests that also clone from the public internet. |  |
| SPEC-0098 | current | non-functional |  | `CLAUDE.md:83` | `mix test --only integration --include network` is the gate's command. |  |
| SPEC-0099 | current | non-functional |  | `CLAUDE.md:84` | `:llm` — real provider calls. `OPENAI_KEY=... mix test --only llm` (its conversation suite needs the OpenSearch node too). |  |
| SPEC-0100 | current | constraint |  | `CLAUDE.md:86` | Unit and integration tests cannot share a run; `test_helper.exs` refuses `--include integration`. |  |
| SPEC-0101 | current | constraint |  | `CLAUDE.md:86` | A live test asserts shapes and invariants, never generated content |  |
| SPEC-0102 | current | constraint |  | `CLAUDE.md:131` | **Every public function you write has a `@spec`**, `@impl` callback implementations included, and every `@callback` and protocol function is fully typed. |  |
| SPEC-0103 | current | constraint |  | `CLAUDE.md:134` | **Every custom struct defines `@type t :: %__MODULE__{}`** with every field typed; specs say `MyStruct.t()`, never `%MyStruct{}`. |  |
| SPEC-0104 | current | constraint |  | `CLAUDE.md:135` | **Every `@type` has a `@typedoc`**, struct `t/0` included; `@typep` is exempt. |  |
| SPEC-0105 | current | constraint |  | `CLAUDE.md:136` | Retrieval callbacks return `[struct()]`, not a specific struct, on purpose |  |
| SPEC-0106 | current | constraint |  | `CLAUDE.md:137` | **List-of-struct arguments are guarded with `when is_list(arg)`**, not matched on their elements |  |
| SPEC-0107 | current | constraint |  | `CLAUDE.md:138` | A module that depends on an external service takes its collaborator as an argument or from config, behind a behaviour with a mock. |  |
| SPEC-0108 | current | behaviour |  | `CLAUDE.md:138` | An orchestration-layer module validates its required opts before it spawns, as `Cake.Conversation.start_link/1` and `start/1` do for `:gds`. |  |
| SPEC-0109 | current | constraint |  | `CLAUDE.md:139` | every fallible pipeline operation reports `{:ok, _}`/`{:error, _}`; the exceptions are in `priv/reference/creating-things.md`. |  |
| SPEC-0110 | current | non-functional |  | `CLAUDE.md:160` | the `--fail-above 3` baseline comes from `Conversation.State`'s defstruct DI defaults; it ratchets to 0 once those are decoupled. |  |
| SPEC-0111 | current | behaviour |  | `CLAUDE.md:161` | `Books.Pipeline.ingest_with_sweep/5` leaves `embedding_status` at `:failed` after `retry_from_chunk` resolves a book's last failing chunk. |  |
| SPEC-0112 | current | behaviour |  | `CLAUDE.md:162` | `Hexdoc.to_parsed_docs/1` accepts only a bare `defmodule` AST, so `enum.ex`, `kernel.ex`, `string.ex` and the like yield no `ParsedDocument` and no `FailedIngest`. |  |
| SPEC-0113 | planned | behaviour |  | `CLAUDE.md:163` | Word, Excel, CSV and JPG pipelines are deferred. |  |
| SPEC-0114 | current | constraint |  | `docs/architecture/inventories.md:7` | Each top-level context is a boundary that declares the boundaries it may call (`deps`) and the modules it makes public (`exports`) |  |
| SPEC-0115 | current | constraint |  | `docs/architecture/inventories.md:7` | any cross-boundary call not covered by a declared dep is a compiler warning, which fails the build under `--warnings-as-errors` |  |
| SPEC-0116 | current | behaviour |  | `docs/architecture/inventories.md:7` | Calls made from a protocol implementation are not checked unless it is classified into a boundary, and none of the four `defimpl`s is. |  |
| SPEC-0117 | current | behaviour | X | `docs/architecture/inventories.md:9` | **`Cake`** — the shared kernel: `Repo`, `Schema`, `Mailer`, the `GDS` behaviour, the `Citable`/`Promptable` protocols, `Citations`, `FailedIngests` and `FailedIngests.FailedIngest`, `ParseBooks`. |  |
| SPEC-0118 | current | constraint |  | `docs/architecture/inventories.md:9` | `Cake.Release`, the release's database tasks, is in the kernel too, and is not exported: it touches only `Cake.Repo` |  |
| SPEC-0119 | current | constraint |  | `docs/architecture/inventories.md:9` | nothing in `lib/` calls it: its callers are the release's own scripts and `test/cake/release_test.exs` |  |
| SPEC-0120 | current | constraint |  | `docs/architecture/inventories.md:9` | Depends on nothing internal; every context may depend on it. |  |
| SPEC-0121 | current | behaviour |  | `docs/architecture/inventories.md:10` | `Cake.Books` (exports `Adapters`, `ParsedBook`, `Chunk`, `Pipeline`, `Pdf.Pipeline`, `ZipExtractor`) |  |
| SPEC-0122 | current | behaviour |  | `docs/architecture/inventories.md:10` | `Cake.Documents` (exports `Pipeline`, `Hexdocs.Pipeline`, `ParsedDocument`) depend on `Cake.Search`, `Cake.Embeddings`, and `Cake.Pipelines` |  |
| SPEC-0123 | current | behaviour |  | `docs/architecture/inventories.md:10` | `Cake.Pipelines` (exports `Context`; in turn depends on `Cake.Search`) |  |
| SPEC-0124 | current | constraint |  | `docs/architecture/inventories.md:11` | `Cake.Search` depends only on the kernel and exports `Result`, `Query`, `Hit`, `Backend`, `Provenance`, `Deployment` and `CollectionSetup`. |  |
| SPEC-0125 | current | constraint |  | `docs/architecture/inventories.md:11` | The collections created at boot come from `:search_collections` config, which is what keeps the search layer from depending back on the ingestion contexts |  |
| SPEC-0126 | current | constraint |  | `docs/architecture/inventories.md:11` | `Cake.Embeddings` likewise depends only on the kernel and exports `Behaviour`. |  |
| SPEC-0127 | current | constraint |  | `docs/architecture/inventories.md:12` | `Cake.Conversation` is the orchestrator (exports `Events`); it depends on `Cake.Prompt` (exports nothing), `Cake.Search`, `Cake.Embeddings`, `Cake.Generation` (exports `OpenAI` only, so `Cake.Generation.Anthropic` is unreachable from outside its boundary), `Cake.Responses` (exports `Result`), and `Cake.Decomposition` (exports `Result` and `LLM`). |  |
| SPEC-0128 | current | constraint |  | `docs/architecture/inventories.md:12` | `Cake.Responses → Cake.Search`, `Cake.Prompt → Cake.Search` (for the `Result` type), and `Cake.Decomposition → Cake.Prompt`/`Cake.Generation`. |  |
| SPEC-0129 | current | constraint |  | `docs/architecture/inventories.md:12` | Nothing depends back on `Cake.Conversation` except the web layer. |  |
| SPEC-0130 | current | behaviour |  | `docs/architecture/inventories.md:12` | `Cake.Candidates` is a top-level boundary of its own (deps `Cake` and `Cake.Search`, exports nothing) that the web layer calls alongside `Conversation`. |  |
| SPEC-0131 | current | constraint |  | `docs/architecture/inventories.md:13` | `Cake.Accounts` depends only on the kernel and exports `User`. |  |
| SPEC-0132 | current | constraint |  | `docs/architecture/inventories.md:14` | `CakeWeb` depends on `Cake`, `Cake.Accounts`, `Cake.Books`, `Cake.Candidates`, `Cake.Conversation`, `Cake.Embeddings` and `Cake.Search`, and exports `Endpoint` and `Telemetry` |  |
| SPEC-0133 | current | behaviour |  | `docs/architecture/inventories.md:14` | `Cake.Jobs` depends on `Cake.Documents` |  |
| SPEC-0134 | current | behaviour |  | `docs/architecture/inventories.md:14` | Cake.Application (top-level, `@moduledoc false`) on `Cake`, `CakeWeb` and `Cake.Search`. |  |
| SPEC-0135 | retired | behaviour |  | `docs/architecture/inventories.md:14` | `Mix.Tasks.Precommit` and `Mix.Tasks.Hooks.Install` with no deps, `Mix.Tasks.Cake.Nif.Check` depending on `Cake`. | 2026-12-08: inventories.md now lists four Mix tasks; see SPEC-3122 |
| SPEC-0136 | current | non-functional |  | `docs/architecture/inventories.md:16` | The compiler runs in `:dev`/`:prod` only — test files and support modules deliberately cross boundaries, so `:test` is excluded — and CI enforces it with a dev-env compile. |  |
| SPEC-0137 | current | constraint |  | `docs/architecture/inventories.md:22` | Every one of them defines `@type t`. Both kinds of schema below `use Cake.Schema`. |  |
| SPEC-0138 | current | behaviour |  | `docs/architecture/inventories.md:28` | Book-level metadata for book-like documents. GDS identity module for the Books GDS. |  |
| SPEC-0139 | current | behaviour |  | `docs/architecture/inventories.md:29` | Atomic searchable text fragment within a book, with its `embedding` and the `embedding_model` that produced it. Retrieval unit for the Books GDS. |  |
| SPEC-0140 | current | behaviour |  | `docs/architecture/inventories.md:30` | Programming documentation entry, with its `embedding` and the `embedding_model` that produced it. Both GDS identity and retrieval unit for the Documents GDS. |  |
| SPEC-0141 | current | behaviour |  | `docs/architecture/inventories.md:31` | Raw Elixir source cloned from the elixir-lang/elixir repository. Intermediate storage (raw data struct). |  |
| SPEC-0142 | current | behaviour |  | `docs/architecture/inventories.md:32` | Persists pipeline failures, tagged with the recording run's `run_id` |  |
| SPEC-0143 | current | constraint |  | `docs/architecture/inventories.md:32` | item-level ones, for retry via `Cake.Pipelines.sweep/3`, and pipeline-fatal ones (`pipeline_fatal: true`), which the run-scoped listing and the sweep leave out. |  |
| SPEC-0144 | current | constraint |  | `docs/architecture/inventories.md:33` | a `username` (what a user logs in with; 3 to 32 characters, compared case-insensitively and stored as typed) |  |
| SPEC-0145 | current | constraint |  | `docs/architecture/inventories.md:33` | a `role` (`:member` or `:admin`) |  |
| SPEC-0146 | current | constraint |  | `docs/architecture/inventories.md:33` | an `email` (required; a user cannot log in until it is confirmed, `confirmed_at`), and a hashed password. |  |
| SPEC-0147 | current | behaviour |  | `docs/architecture/inventories.md:34` | Session tokens, and the mailed tokens for email confirmation, password reset and email change. |  |
| SPEC-0148 | current | behaviour |  | `docs/architecture/inventories.md:40` | A run's identity and options, carried through an ingestion run. Fields: `run_id`, `behaviour`, `implementation`, `version`, `opts`. |  |
| SPEC-0149 | current | behaviour |  | `docs/architecture/inventories.md:41` | Fields: `index` (enforced), `size` (default 10), `must`, `should`, `filter` (each default `[]`), `min_score` (default `nil`). |  |
| SPEC-0150 | current | constraint |  | `docs/architecture/inventories.md:42` | Every backend maps its native hit type into this struct at the boundary. Fields: `id`, `score`, `source`. |  |
| SPEC-0151 | current | behaviour |  | `docs/architecture/inventories.md:43` | Carries retrieval unit, the `index` (collection name) it came from, backend score, CAKE-computed scores (cosine, relevance), hit provenance (search vs. expansion), search conditions, and prompt index. |  |
| SPEC-0152 | current | constraint |  | `docs/architecture/inventories.md:43` | Single carrier of all retrieval metadata through the pipeline. |  |
| SPEC-0153 | current | behaviour |  | `docs/architecture/inventories.md:44` | search type, query text, decomposition traceability (`decomposed`, `original_query`, `sub_question_index`), and `embedding_model` |  |
| SPEC-0154 | current | behaviour |  | `docs/architecture/inventories.md:44` | the model the query vector was embedded under, from the `:embedding_model` search opt |  |
| SPEC-0155 | current | behaviour |  | `docs/architecture/inventories.md:45` | Fields: `raw_text`, `final_text`, `chunk_map`, `citations`, `media` (always `[]` — a stub stage), `actions`, `assigns` (always `%{}` — nothing writes it), `warnings`. |  |
| SPEC-0156 | current | behaviour |  | `docs/architecture/inventories.md:45` | `Cake.Conversation` broadcasts `final_text`, `citations`, `actions` and `warnings` in `{:response_ready, _}`, and the chat renders all four. |  |
| SPEC-0157 | current | constraint |  | `docs/architecture/inventories.md:46` | Enforced keys: `id`, `embedder`, `response_model`, `provider`, `gds`, and the three decomposition budgets `max_context_tokens` (for accumulated answers/steps), `max_self_ask_iterations` and `max_ircot_iterations` (round caps) |  |
| SPEC-0158 | current | behaviour |  | `docs/architecture/inventories.md:46` | `Conversation.build_state/1` takes each from its opts, then from config, and where the config key is unset falls back to a module attribute in `Cake.Conversation` that repeats the `config/config.exs` value (4096, 5 and 5) |  |
| SPEC-0159 | current | behaviour |  | `docs/architecture/inventories.md:46` | `Cake.Prompt` has a 4096 of its own for callers that pass no `:max_context_tokens`. Those copies can drift from `config.exs`. |  |
| SPEC-0160 | current | behaviour |  | `docs/architecture/inventories.md:46` | the turn FSM fields (`state`, `pending`, `turn_ref`, `turn_pid`, `queued_question`), the `owner_ref` monitor on the optional `:owner` pid |  |
| SPEC-0161 | current | behaviour |  | `docs/architecture/inventories.md:47` | Elixir-side struct the Rust PDF NIF decodes into (via NifStruct): one page's extracted text and page number. |  |
| SPEC-0162 | current | behaviour |  | `docs/architecture/inventories.md:48` | the full extraction result (pages, skipped pages, title) |  |
| SPEC-0163 | current | behaviour |  | `docs/architecture/inventories.md:49` | a page that could not be extracted, with its page number and a `reason` string. |  |
| SPEC-0164 | current | behaviour |  | `docs/architecture/inventories.md:50` | Fields: `original_question` (enforced), `strategy`, `sub_questions` (`%{question, depends_on}` entries), `question_index` (positional index → entry, which `Search.Provenance` refers to). |  |
| SPEC-0165 | current | constraint |  | `docs/architecture/inventories.md:56` | Embedded schema validating the chat question and mode (`:auto`/`:manual`). |  |
| SPEC-0166 | current | constraint |  | `docs/architecture/inventories.md:57` | Embedded schema validating document selection as a non-empty subset of the offered candidate IDs. |  |
| SPEC-0167 | current | behaviour |  | `docs/architecture/inventories.md:67` | Callbacks: `collection_name/0`, `search_fields/0`, `load_from_hits/1`, and the optional `expand_with_neighbors/2` (`use Cake.GDS` supplies an identity default). |  |
| SPEC-0168 | current | behaviour |  | `docs/architecture/inventories.md:67` | `Cake.Books.ParsedBook`, `Cake.Documents.ParsedDocument` |  |
| SPEC-0169 | current | behaviour |  | `docs/architecture/inventories.md:68` | Callbacks: `load_binary/1`, `parse/1`, `format/0`, `success_message/0` (`format/0` is required, but nothing calls it today). |  |
| SPEC-0170 | current | behaviour |  | `docs/architecture/inventories.md:69` | Callbacks: `download/1`, `persist_raw_docs/2`, `parse/2`, `success_message/1`, and the optional `retry_from_raw/2`. |  |
| SPEC-0171 | current | behaviour |  | `docs/architecture/inventories.md:70` | Contract for embedding services: `embed/3`. |  |
| SPEC-0172 | current | behaviour |  | `docs/architecture/inventories.md:71` | Contract for LLM completion services: `complete/3` and `complete_json/3` (schema-constrained JSON). \| `Cake.Generation.OpenAI`, `Cake.Generation.Anthropic` (stub) |  |
| SPEC-0173 | current | constraint |  | `docs/architecture/inventories.md:72` | Contract for query-decomposition strategies: retrieval-free `decompose/2`, returning `{:ok, Decomposition.Result.t()}` or `{:error, reason}`. \| `Cake.Decomposition.LLM` |  |
| SPEC-0174 | current | behaviour |  | `docs/architecture/inventories.md:73` | Callbacks: `search/1` (a `Query` in, `{:ok, [Hit.t()]}` or `{:error, search_error()}` out), `index_document/3`, `delete_document/2`, `create_collection/2`, `list_collections/0`. \| `Cake.Search.Backend.OpenSearch` |  |
| SPEC-0175 | current | behaviour |  | `docs/architecture/inventories.md:74` | Contract for post-generation response processing: `process/3`. \| `Cake.Responses` |  |
| SPEC-0176 | current | behaviour |  | `docs/architecture/inventories.md:75` | Callbacks: `read/1`, `write/2`, `exists?/1`, `delete/1`, each taking the storage key `build_key/3` produces. \| `Cake.Books.Adapters.Disk`, `Cake.Books.Adapters.S3` |  |
| SPEC-0177 | current | behaviour |  | `docs/architecture/inventories.md:85` | Renders a struct as prompt context for the LLM. Each implementation defines how its data should appear in the numbered context block. \| `Cake.Books.Chunk`, `Cake.Documents.ParsedDocument` |  |
| SPEC-0178 | current | constraint |  | `docs/architecture/inventories.md:86` | Returns a map with exactly five keys: `id` (a string, normally the record's UUID), `label`, `source_ref`, `preview`, and `extras`. |  |
| SPEC-0179 | current | behaviour |  | `docs/architecture/inventories.md:86` | `Cake.Books.Chunk`, `Cake.Documents.ParsedDocument` |  |
| SPEC-0180 | current | non-functional |  | `docs/architecture/inventories.md:92` | Some modules' laws are stated in [LawSpec](https://github.com/brain-fuel/lawspec) under `lawspec/`, a Mix project of its own that the `laws` CI job runs. |  |
| SPEC-0181 | current | non-functional |  | `docs/architecture/inventories.md:96` | `Cake.Decomposition.Result` (`new/2`, `topological_order/1`) \| `lawspec/laws/decomposition.lawspec` |  |
| SPEC-0182 | current | non-functional |  | `docs/architecture/inventories.md:97` | `Cake.Citations` (`extract/2`) \| `lawspec/laws/citations.lawspec` |  |
| SPEC-0183 | current | non-functional |  | `docs/architecture/inventories.md:98` | `Cake.Responses` (`process/3`, `build_citation_map/1`) \| `lawspec/laws/responses.lawspec` |  |
| SPEC-0184 | current | non-functional |  | `docs/architecture/inventories.md:99` | `Cake.Candidates` \| `lawspec/laws/candidates.lawspec` |  |
| SPEC-0185 | current | non-functional |  | `docs/architecture/inventories.md:100` | `Cake.Prompt`: context assembly \| `lawspec/laws/prompt_context.lawspec` |  |
| SPEC-0186 | current | non-functional |  | `docs/architecture/inventories.md:101` | `Cake.Prompt`: token budgets and the two driver protocols \| `lawspec/laws/prompt_drivers.lawspec` |  |
| SPEC-0187 | current | non-functional |  | `docs/architecture/inventories.md:102` | `Cake.Search.Query`'s builders and `Backend.OpenSearch.to_query_map/1` \| `lawspec/laws/search_query.lawspec` |  |
| SPEC-0188 | current | non-functional |  | `docs/architecture/inventories.md:103` | `Cake.Generation` (the contract, as an ability) \| `lawspec/laws/generation.lawspec` |  |
| SPEC-0189 | current | non-functional |  | `docs/architecture/inventories.md:109` | `Cake.Generation.OpenAI` is set in `dev.exs`, `test.exs` and `runtime.exs`, and `Cake.Embeddings` in `dev.exs` and `runtime.exs` |  |
| SPEC-0190 | current | behaviour |  | `docs/architecture/inventories.md:109` | `:ecto_repos` (read by `Cake.Release`), `:dev_routes` (read by `CakeWeb.Router` at compile time) |  |
| SPEC-0191 | current | behaviour |  | `docs/architecture/inventories.md:111` | `:default_embedding_model` (`text-embedding-ada-002`; read by `UploadLive` and `SearchLive`) |  |
| SPEC-0192 | current | behaviour |  | `docs/architecture/inventories.md:111` | `:default_embedding_dimension` (1536; read only by `Backend.OpenSearch.build_mapping/1`) |  |
| SPEC-0193 | current | behaviour |  | `docs/architecture/inventories.md:111` | `:default_provider` (`:openai`; `UploadLive`, `SearchLive`) |  |
| SPEC-0194 | current | behaviour |  | `docs/architecture/inventories.md:111` | `:default_response_model` is set but read by nothing in `lib/`. |  |
| SPEC-0195 | current | behaviour |  | `docs/architecture/inventories.md:111` | `config :cake, Cake.Conversation` (`gds`, `embedder`, `response_model`, `provider`) is what `ChatLive` starts conversations from. |  |
| SPEC-0196 | current | behaviour |  | `docs/architecture/inventories.md:112` | `config :cake, Cake.Embeddings` — `:openai_key`, `:base_url`, `:req_options` (a `Req.Test` plug in tests, empty in prod). |  |
| SPEC-0197 | current | behaviour |  | `docs/architecture/inventories.md:112` | `config :cake, Cake.Generation.OpenAI` — `:openai_key`, `:response_url` (the Responses API endpoint), and an optional `:plug` (a `Req.Test` plug in tests, unset in prod). |  |
| SPEC-0198 | current | behaviour |  | `docs/architecture/inventories.md:112` | `:embeddings_module` swaps the whole module for the pipelines (`Cake.Embeddings.Mock` in `config/test.exs`); the pipelines read it at call time. |  |
| SPEC-0199 | current | behaviour |  | `docs/architecture/inventories.md:113` | `:search_collections` (the boot-time `{name_module, mapping_schema}` pairs) |  |
| SPEC-0200 | current | behaviour |  | `docs/architecture/inventories.md:113` | `config :cake, Cake.Search.CollectionSetup` (`:initial_ms` and `:max_ms` of the boot-time retry; set only in test |  |
| SPEC-0201 | current | non-functional |  | `docs/architecture/inventories.md:113` | the Snap cluster: one URL, set in `config/config.exs` and repeated in `dev.exs`, with nothing in `prod.exs` or `runtime.exs` |  |
| SPEC-0202 | current | behaviour |  | `docs/architecture/inventories.md:113` | `:search_backend` — set in no config file; `Backend.backend/0` defaults it to `Backend.OpenSearch`, and tests inject the Mox mock with `Application.put_env`. |  |
| SPEC-0203 | current | behaviour |  | `docs/architecture/inventories.md:113` | `:skip_search_backend` makes `Pipelines.add_to_search_backend/3` pass records through unindexed, and makes the two retry-path indexers in `Books.Pipeline` and `Documents.Pipeline` return `:ok` without indexing; `test_helper.exs` sets it for every run |  |
| SPEC-0204 | current | behaviour |  | `docs/architecture/inventories.md:113` | `Cake.SearchIntegrationCase` turns it off for the real-cluster suites and does not turn it back on |  |
| SPEC-0205 | current | behaviour |  | `docs/architecture/inventories.md:114` | `:book_storage_adapter` (`Disk` by default, `S3` in prod, `Mock` in test) |  |
| SPEC-0206 | current | behaviour |  | `docs/architecture/inventories.md:114` | `:book_storage_tenant` (the tenant segment of storage keys, `"default"`; `BOOK_STORAGE_TENANT` in prod, `config/runtime.exs`) |  |
| SPEC-0207 | current | behaviour |  | `docs/architecture/inventories.md:114` | `:book_storage_root` (the Disk adapter's directory, default `priv/book_storage`), `:book_storage_s3_bucket` (`config/runtime.exs`, from the environment). |  |
| SPEC-0208 | current | constraint |  | `docs/architecture/inventories.md:115` | `:max_zip_expanded_bytes` (268 435 456, i.e. 256 MB: the most the PDF entries of one ZIP upload may declare uncompressed in total) |  |
| SPEC-0209 | current | constraint |  | `docs/architecture/inventories.md:115` | `:max_zip_entries` (10 000 entries per archive, PDF or not) |  |
| SPEC-0210 | current | behaviour |  | `docs/architecture/inventories.md:115` | read by `Cake.Books.ZipExtractor` at call time, which also carries a matching compiled-in default for each. |  |
| SPEC-0211 | current | behaviour |  | `docs/architecture/inventories.md:116` | `:decomposition_max_context_tokens` (4096), `:max_self_ask_iterations` (5), `:max_ircot_iterations` (5), `:max_sub_search_concurrency` (4), and `:sub_search_timeout` (30 000 ms), all set in `config/config.exs` |  |
| SPEC-0212 | current | behaviour |  | `docs/architecture/inventories.md:116` | `Cake.Conversation` also carries a matching compiled-in default for each. |  |
| SPEC-0213 | current | behaviour |  | `docs/architecture/ingestion.md:7` | The ingestion layer has two pipeline behaviours |  |
| SPEC-0214 | current | constraint |  | `docs/architecture/ingestion.md:7` | Each GDS owns its own ingestion contract. |  |
| SPEC-0215 | current | behaviour |  | `docs/architecture/ingestion.md:9` | **`Cake.Documents.Pipeline`** is the behaviour for ingesting programming documentation. Its GDS is `ParsedDocument` |  |
| SPEC-0216 | current | behaviour |  | `docs/architecture/ingestion.md:9` | the `ingest/4` orchestrator that sequences callbacks into a stream pipeline — download → persist raw → parse → persist parsed → embed → index |  |
| SPEC-0217 | current | behaviour |  | `docs/architecture/ingestion.md:9` | an `ingest_with_sweep/5` variant that follows the run with `sweep`-based retry passes (nothing in `lib/` or `test/` calls the Documents one yet, #266) |  |
| SPEC-0218 | current | behaviour |  | `docs/architecture/ingestion.md:9` | Current implementation: `Cake.Documents.Hexdocs.Pipeline`. |  |
| SPEC-0219 | current | behaviour |  | `docs/architecture/ingestion.md:9` | the generic persist-parsed stage skips attrs whose `(source, version, package, title)` already exists (`ParsedDocuments.parsed_doc_exists?/4`) |  |
| SPEC-0220 | current | behaviour |  | `docs/architecture/ingestion.md:9` | the Hexdocs `persist_raw_docs/2` skips `(module, version)` pairs already stored (`Hexdocs.hexdoc_exists?/2`) |  |
| SPEC-0221 | current | behaviour |  | `docs/architecture/ingestion.md:11` | **`Cake.Books.Pipeline`** is the behaviour for ingesting books and book-like documents. Its GDS is `ParsedBook` + `Chunk` |  |
| SPEC-0222 | current | behaviour |  | `docs/architecture/ingestion.md:11` | the module also contains its own `ingest/4` orchestrator and an `ingest_with_sweep/5` variant that follows the run with `sweep`-based retry passes |  |
| SPEC-0223 | current | behaviour |  | `docs/architecture/ingestion.md:11` | Current implementation: `Cake.Books.Pdf.Pipeline`, which uses a Rustler NIF (`parsebooks` Rust crate wrapping `pdf-extract`). |  |
| SPEC-0224 | current | behaviour |  | `docs/architecture/ingestion.md:11` | `Cake.Books.Persistence` owns the write path |  |
| SPEC-0225 | current | behaviour |  | `docs/architecture/ingestion.md:11` | returns `{:duplicate, book}` for a `:completed` book whose every chunk was embedded under that model |  |
| SPEC-0226 | current | behaviour |  | `docs/architecture/ingestion.md:11` | resumes any other book behind the hash (another status, or `:completed` under another or an unknown model) with its existing chunks after clearing the vectors other models produced |  |
| SPEC-0227 | current | behaviour |  | `docs/architecture/ingestion.md:11` | inserts a new book and its chunks otherwise |  |
| SPEC-0228 | current | behaviour |  | `docs/architecture/ingestion.md:11` | `insert_books_and_chunks/3` is that insert without the lookup |  |
| SPEC-0229 | current | behaviour |  | `docs/architecture/ingestion.md:11` | a run that loses the check-then-insert race to another is a duplicate only if the winner is already `:completed` under the requested model, and otherwise a `{:concurrent_ingest, winner_id}` persist failure for the sweep to retry |  |
| SPEC-0230 | current | behaviour |  | `docs/architecture/ingestion.md:11` | `Cake.Books.Retrieval` owns the read path that `ParsedBook` delegates its `load_from_hits/1` and `expand_with_neighbors/2` GDS callbacks to |  |
| SPEC-0231 | current | constraint |  | `docs/architecture/ingestion.md:11` | The expansion returns, for each book, exactly the chunks within `offset` positions of a hit, once each, in ascending `chunk_index` order |  |
| SPEC-0232 | current | behaviour |  | `docs/architecture/ingestion.md:11` | the order of the books relative to each other is unspecified |  |
| SPEC-0233 | current | behaviour |  | `docs/architecture/ingestion.md:13` | Books is `ingest(embedding_service, format_pipeline, embedding_model, paths)` |  |
| SPEC-0234 | current | behaviour |  | `docs/architecture/ingestion.md:13` | Documents is `ingest(embedding_service, source_pipeline, version_tuple, embedding_model)` |  |
| SPEC-0235 | current | behaviour |  | `docs/architecture/ingestion.md:15` | `detuple_with_logging/3` filters `{:ok, _}/{:error, _}` streams and persists errors to `FailedIngest` |  |
| SPEC-0236 | current | behaviour |  | `docs/architecture/ingestion.md:15` | `log_and_persist_failure/3` persists one item's failure for a stage that handles outcomes itself |  |
| SPEC-0237 | current | behaviour |  | `docs/architecture/ingestion.md:15` | `add_to_search_backend/3` handles index upserts |  |
| SPEC-0238 | current | behaviour |  | `docs/architecture/ingestion.md:15` | `sweep/3` implements a retry loop for item-level failures |  |
| SPEC-0239 | current | behaviour |  | `docs/architecture/ingestion.md:15` | A `Context` struct carries pipeline identity (behaviour, implementation, version) plus a per-run `run_id` through a run |  |
| SPEC-0240 | current | constraint |  | `docs/architecture/ingestion.md:15` | `run_id` scopes `count_failures/1`, `finalize_ingest/3`, and `sweep/3` to one run so concurrent ingests of the same source never count or retry each other's failures |  |
| SPEC-0241 | current | non-functional |  | `docs/architecture/ingestion.md:15` | `Context` also carries an `opts` keyword, read for `:search_backend_timeout` (the per-record indexing deadline, default 5000 ms) |  |
| SPEC-0242 | current | behaviour |  | `docs/architecture/ingestion.md:15` | both orchestrators build it with `opts: []` today |  |
| SPEC-0243 | current | behaviour |  | `docs/architecture/ingestion.md:15` | A Books run has no source version, so its `Context.version` is the embedding model, and that is what `FailedIngest.version` holds for Books rows. |  |
| SPEC-0244 | current | behaviour |  | `docs/architecture/ingestion.md:23` | `source` (pipeline identifier), `version`, `package` (module/gem/class name), `language`, `title` (function/method name — used in embeddings), `text`, `url` |  |
| SPEC-0245 | current | behaviour |  | `docs/architecture/ingestion.md:23` | `embedding` (an array of floats whose length is the embedding model's output dimension (1536 for the default, `text-embedding-ada-002`)) |  |
| SPEC-0246 | current | constraint |  | `docs/architecture/ingestion.md:23` | `embedding_model` (nullable string: the model that produced `embedding`, written in the same update; `nil` until embedded, and on rows embedded before the column existed) |  |
| SPEC-0247 | current | behaviour |  | `docs/architecture/ingestion.md:23` | `core` (boolean: part of stdlib?) |  |
| SPEC-0248 | current | behaviour |  | `docs/architecture/ingestion.md:23` | Query helpers: `base_query/0`, `by_version/2`, `by_language/2`, `by_source/2`. |  |
| SPEC-0249 | current | behaviour |  | `docs/architecture/ingestion.md:27` | `module`, `version`, `core` (boolean, default `true`), `url`, `content` (the raw Elixir source), `source` (default `"hexdocs"`), `language` (default `"elixir"`) |  |
| SPEC-0250 | current | behaviour |  | `docs/architecture/ingestion.md:27` | Query helpers: `base_query/0`, `by_module/2`, `by_version/2` |  |
| SPEC-0251 | current | behaviour |  | `docs/architecture/ingestion.md:27` | `to_parsed_docs/1` turns one row into the `ParsedDocument` attrs the parse stage emits: one per `def` or `defp` clause (private functions are retrieval context too), titled `name/arity` |  |
| SPEC-0252 | current | behaviour |  | `docs/architecture/ingestion.md:27` | with the preceding `@doc` carried whether written as a string, a `~S`/`~s` sigil or a keyword list |  |
| SPEC-0253 | current | behaviour |  | `docs/architecture/ingestion.md:27` | `defmacro`, `defguard`, `defdelegate` and the other forms are skipped |  |
| SPEC-0254 | current | behaviour |  | `docs/architecture/ingestion.md:31` | `source_file_path` (required; the `Cake.Books.Adapters` storage key the binary was written under |  |
| SPEC-0255 | current | behaviour |  | `docs/architecture/ingestion.md:31` | `CakeWeb.BooksController` reads it back through the configured adapter for downloads |  |
| SPEC-0256 | current | behaviour |  | `docs/architecture/ingestion.md:31` | and the `Citable` `source_ref`) |  |
| SPEC-0257 | current | behaviour |  | `docs/architecture/ingestion.md:31` | `file_hash` (deduplication) |  |
| SPEC-0258 | current | behaviour |  | `docs/architecture/ingestion.md:31` | `embedding_status` (enum: pending/processing/completed/failed |  |
| SPEC-0259 | current | constraint |  | `docs/architecture/ingestion.md:31` | `pending` from parsing, `processing` once the book's chunks begin to embed, and the final value written after the index stage, so `completed` means every chunk embedded *and* indexed |  |
| SPEC-0260 | current | constraint |  | `docs/architecture/ingestion.md:31` | Eight fields are required: `source_file_path`, `source_format`, `file_hash`, `file_size`, `title`, `word_count`, `parsed_at` and `embedding_status`. |  |
| SPEC-0261 | current | constraint |  | `docs/architecture/ingestion.md:31` | Seven are declared but written by nothing in `lib/` (the PDF pipeline sets none of them): `authors`, `isbn`, `publisher`, `publication_date`, `language`, `metadata` and `table_of_contents`. |  |
| SPEC-0262 | current | behaviour |  | `docs/architecture/ingestion.md:31` | Has many `Chunk` records. |  |
| SPEC-0263 | current | behaviour |  | `docs/architecture/ingestion.md:31` | Query helpers: `base_query/0`, `by_title/2`, `by_language/2`, `by_file_path/2`, `by_author/2`, `by_format/2`, `by_isbn/2`, `by_publisher/2`, `published_on/2`, `published_before/2`, `published_after/2`, `parsed_on/2`, `parsed_before/2`, `parsed_after/2`. |  |
| SPEC-0264 | current | behaviour |  | `docs/architecture/ingestion.md:35` | `page_number` (nullable), `chunk_index` (ordering for unpaginated formats) |  |
| SPEC-0265 | current | behaviour |  | `docs/architecture/ingestion.md:35` | `section_title` (read as the prefix of the text that is embedded and as the boosted keyword-search field, but written by nothing in `lib/`: the PDF pipeline builds its chunks without one) |  |
| SPEC-0266 | current | behaviour |  | `docs/architecture/ingestion.md:35` | `word_count`, `char_count`, `embedding` and `embedding_model` (both as on `ParsedDocument` above). Belongs to `ParsedBook`. |  |
| SPEC-0267 | current | behaviour |  | `docs/architecture/ingestion.md:35` | Query helpers: `base_query/0`, `by_book/2`, `on_page/2`, `within_pages/3`, `by_section/2`. |  |
| SPEC-0268 | current | constraint |  | `docs/architecture/ingestion.md:39` | `run_id` (UUID of the `Pipelines.Context` run that recorded it; required on new rows, nullable in the table for rows predating it |  |
| SPEC-0269 | current | constraint |  | `docs/architecture/ingestion.md:39` | which stay listable as historical records but sit outside the run-scoped `count_failures/1` and `sweep/3`) |  |
| SPEC-0270 | current | behaviour |  | `docs/architecture/ingestion.md:39` | `pipeline_behaviour`, `pipeline_implementation`, `step`, `version`, `error_text`, `input_identifier`, `pipeline_fatal` (boolean) |  |
| SPEC-0271 | current | behaviour |  | `docs/architecture/ingestion.md:39` | `retry_count`, `last_retried_at` (both declared, but nothing in `lib/` writes them: a sweep deletes resolved rows and leaves unresolved rows untouched) |  |
| SPEC-0272 | current | constraint |  | `docs/architecture/ingestion.md:47` | Every changeset with string fields must call `sanitize_text_fields/1`. |  |
| SPEC-0273 | current | constraint |  | `docs/architecture/ingestion.md:47` | UUIDs are binary. |  |
| SPEC-0274 | current | constraint |  | `docs/architecture/ingestion.md:47` | Use `Cake.Schema`. |  |
| SPEC-0275 | current | behaviour |  | `docs/architecture/ingestion.md:48` | Implement `collection_name/0`, `search_fields/0`, `load_from_hits/1`. Override `expand_with_neighbors/2` if the GDS has ordering; otherwise inherit the identity default. |  |
| SPEC-0276 | current | constraint |  | `docs/architecture/ingestion.md:49` | Implement `Cake.Promptable`** on the retrieval-unit schema. Define how a search result renders in the numbered context block. |  |
| SPEC-0277 | current | constraint |  | `docs/architecture/ingestion.md:50` | Define citation metadata: the five-key map |  |
| SPEC-0278 | current | behaviour |  | `docs/architecture/ingestion.md:52` | `Cake.Search.CollectionSetup` creates every registered collection at boot, with a mapping derived from the retrieval-unit schema's fields |  |
| SPEC-0279 | current | constraint |  | `docs/architecture/ingestion.md:52` | so that schema must carry `:text` and `:embedding` fields |  |
| SPEC-0280 | current | constraint |  | `docs/architecture/ingestion.md:52` | Nobody hand-writes a mapping, and an unregistered GDS gets no collection. |  |
| SPEC-0281 | current | behaviour |  | `docs/architecture/ingestion.md:53` | Pass `gds: YourGDS` in opts. `Cake.Search` will use the GDS's callbacks for collection name, field selection, hit hydration, and neighbor expansion. |  |
| SPEC-0282 | current | behaviour |  | `docs/architecture/ingestion.md:66` | `parse/2` emits it as the `:source` attr of every `ParsedDocument` |  |
| SPEC-0283 | current | constraint |  | `docs/architecture/ingestion.md:66` | for hexdocs, `Hexdoc.doc_attrs/0` is the single source of truth: `Hexdoc.to_parsed_docs/1` merges it into every attrs map it emits |  |
| SPEC-0284 | current | behaviour |  | `docs/architecture/ingestion.md:67` | Register with Oban via `DocumentIngestionJob.enqueue_for_version/4`. |  |
| SPEC-0285 | current | constraint |  | `docs/architecture/ingestion.md:68` | `download/1` is the direct fallible callback (`{:ok, paths}` or the tagged `{:error, :download, reason}`), `persist_raw_docs/2` and `parse/2` are the stream callbacks, and `success_message/1` is declarative. |  |
| SPEC-0286 | current | behaviour |  | `docs/architecture/ingestion.md:69` | Optionally implement `retry_from_raw/2`. |  |
| SPEC-0287 | current | constraint |  | `docs/architecture/ingestion.md:75` | New schemas must `use Cake.Schema` and include `sanitize_text_fields/1`. |  |
| SPEC-0288 | current | constraint |  | `docs/architecture/ingestion.md:79` | Every stream step must record its per-item failures to `FailedIngest`, under a descriptive step name, through one of two `Cake.Pipelines` functions — never a silent filter that drops a failure without persisting it. |  |
| SPEC-0289 | current | constraint |  | `docs/architecture/ingestion.md:79` | the stream a callback returns carries bare successful values |  |
| SPEC-0290 | current | behaviour |  | `docs/architecture/ingestion.md:79` | the Books embed stage uses it, recording every failed chunk under `"books.embed"` as it maps embedding results back onto chunks |  |
| SPEC-0291 | current | constraint |  | `docs/architecture/ingestion.md:79` | Direct fallible callbacks return `{:ok, _}` / `{:error, _}` (plus `download/1`'s tagged `{:error, :download, reason}`); declarative callbacks return bare values |  |
| SPEC-0292 | current | behaviour |  | `docs/architecture/ingestion.md:79` | `Books.Pipeline.parse/1` returns a bare pair on success and raises on failure — the orchestrator rescues the exception into the per-item error tuple, and any returned value (an `{:error, _}` included) is wrapped as success |  |
| SPEC-0293 | current | constraint |  | `docs/architecture/ingestion.md:79` | Pipeline-fatal errors go in the `else` branch of the behaviour's `ingest` `with` chain |  |
| SPEC-0294 | current | constraint |  | `docs/architecture/ingestion.md:79` | Persist raw data first. |  |
| SPEC-0295 | current | constraint |  | `docs/architecture/ingestion.md:85` | Item-level failures are persisted to `FailedIngest` via `detuple_with_logging/3`, tagged with the run's `run_id`, and can be retried via `sweep/3`, which only ever touches that run's rows. |  |
| SPEC-0296 | current | behaviour |  | `docs/architecture/ingestion.md:85` | `sweep/3` makes at most `:max_sweeps` passes (default 2) and stops early when a pass resolves nothing |  |
| SPEC-0297 | current | behaviour |  | `docs/architecture/ingestion.md:85` | `ingest_with_sweep/5` returns the ingest's own result and only logs what the sweep resolved |  |
| SPEC-0298 | current | constraint |  | `docs/architecture/ingestion.md:85` | The sweep calls each pipeline's `retry/4` with no rescue, so `retry/4` answers every row with a result tuple |  |
| SPEC-0299 | current | behaviour |  | `docs/architecture/ingestion.md:85` | a row recorded under a step it has no strategy for (`Documents.Pipeline`: a source pipeline's own `"docs.persist_raw"` and `"docs.parse"`) gets `{:error, {:unsupported_step, step}}` |  |
| SPEC-0300 | current | behaviour |  | `docs/architecture/ingestion.md:85` | a row with no `input_identifier` to resume from gets `{:error, {:no_input_identifier, failure_id}}`; both are logged and counted as remaining, never retried |  |
| SPEC-0301 | current | behaviour |  | `docs/architecture/ingestion.md:85` | Books re-runs `"books.load_binary"`, `"books.parse"` and `"books.persist"` from the file and resumes `"books.embed"` and `"search_backend.index"` from the persisted chunk |  |
| SPEC-0302 | current | behaviour |  | `docs/architecture/ingestion.md:85` | Documents sends `"docs.persist"` back through the source pipeline's `retry_from_raw/2` and resumes `"docs.embed"`, `"docs.embed_persist"` and `"search_backend.index"` from the persisted document |  |
| SPEC-0303 | current | behaviour |  | `docs/architecture/ingestion.md:85` | When what a retry resumes from is gone it answers `{:error, {:chunk_not_found, id}}`, `{:error, {:document_not_found, id}}` or `{:error, {:raw_doc_not_found, id}}` |  |
| SPEC-0304 | current | behaviour |  | `docs/architecture/ingestion.md:85` | `{:error, {:retry_not_implemented, module}}` when the source pipeline has no `retry_from_raw/2` |  |
| SPEC-0305 | current | constraint |  | `docs/architecture/ingestion.md:85` | is refused the same way, with `{:error, {:embedding_model_mismatch, id, stored_models, requested}}` |  |
| SPEC-0306 | current | constraint |  | `docs/architecture/ingestion.md:85` | a `"docs.persist"` retry is checked before its re-parsed documents are inserted |  |
| SPEC-0307 | current | constraint |  | `docs/architecture/ingestion.md:85` | a retry repairs one item, and moving a book or corpus to a new model is a re-ingest |  |
| SPEC-0308 | current | constraint |  | `docs/architecture/ingestion.md:85` | For Books that refusal holds for chunk-step rows (`"books.embed"`, `"search_backend.index"`). |  |
| SPEC-0309 | current | behaviour |  | `docs/architecture/ingestion.md:85` | A file-step row (`"books.load_binary"`, `"books.parse"`, `"books.persist"`) is retried by ingesting the file's bytes again through `Persistence.persist_books_and_chunks/2` |  |
| SPEC-0310 | current | constraint |  | `docs/architecture/ingestion.md:85` | A file-step retry under another model therefore re-embeds the book under that model, with the other model's vectors already gone: it is the re-ingest, not a mixed book. |  |
| SPEC-0311 | current | behaviour |  | `docs/architecture/ingestion.md:85` | it stops at the first chunk that fails, leaving the rest unembedded, and it never writes the book's `embedding_status` |  |
| SPEC-0312 | current | behaviour |  | `docs/architecture/ingestion.md:85` | Pipeline-fatal failures short-circuit the `with` chain and are logged in the `else` branch. |  |
| SPEC-0313 | current | constraint |  | `docs/architecture/ingestion.md:87` | **A crash inside one item's task is an item-level failure.** |  |
| SPEC-0314 | current | constraint |  | `docs/architecture/ingestion.md:87` | starts its per-item tasks unlinked under `Cake.TaskSupervisor`, via `Task.Supervisor.async_stream_nolink/4` with `zip_input_on_exit: true` and the stage's timeout, never through a plain `Task.async_stream/3` |  |
| SPEC-0315 | current | behaviour |  | `docs/architecture/ingestion.md:87` | the stage's result handler records a `FailedIngest` row for that item under its step name |  |
| SPEC-0316 | current | behaviour |  | `docs/architecture/ingestion.md:87` | with the item's identifier as `input_identifier` (the chunk or document id, the storage key, the hexdoc module, the source file's path in the first Hexdocs raw-document stage, or `package@version` for a `"docs.persist"` item; a Books persist exit whose input is not a book-and-chunks pair has none) |  |
| SPEC-0317 | current | behaviour |  | `docs/architecture/ingestion.md:87` | the exception, as inspected, in `error_text` — then the run continues with the next item |  |
| SPEC-0318 | current | behaviour |  | `docs/architecture/ingestion.md:87` | A stage whose task body rescues its own exceptions into a result tuple (`"docs.persist"`, the Hexdocs `safe_*` helpers) records the exception message that way instead |  |
| SPEC-0319 | current | behaviour |  | `docs/architecture/ingestion.md:91` | the Books stage functions return `{:ok, stream}` unconditionally, and the Documents stages and `Pipelines.add_to_search_backend/3` return a bare stream |  |
| SPEC-0320 | current | constraint |  | `docs/architecture/ingestion.md:93` | every pipeline behaviour's `ingest` `with` chain must include at least one **eager, run-level fallible step** |  |
| SPEC-0321 | current | constraint |  | `docs/architecture/ingestion.md:93` | returns either `{:ok, value}` or the tagged `{:error, step, reason}` (`step` an atom naming the step) |  |
| SPEC-0322 | current | constraint |  | `docs/architecture/ingestion.md:93` | The chain's `else` routes every such error through `Pipelines.handle_ingest_error/2`. |  |
| SPEC-0323 | current | behaviour |  | `docs/architecture/ingestion.md:93` | persists a `FailedIngest` row with `pipeline_fatal: true` and `step: Atom.to_string(step)`, and returns `{:error, {step, reason}}` to the caller |  |
| SPEC-0324 | current | behaviour |  | `docs/architecture/ingestion.md:93` | An untagged `{:error, reason}` that reaches the `else` is persisted the same way under `step: "ingest"` and returned unchanged. |  |
| SPEC-0325 | current | constraint |  | `docs/architecture/ingestion.md:93` | Don't add an `else` to a chain with no fallible step. |  |
| SPEC-0326 | current | behaviour |  | `docs/architecture/ingestion.md:97` | \| `Cake.Documents.Pipeline.ingest/4` \| `source_pipeline.download/1` \| `{:error, {:download, reason}}` \| |  |
| SPEC-0327 | current | behaviour |  | `docs/architecture/ingestion.md:98` | `{:error, {:validate_paths, :no_paths}}` for an empty key list |  |
| SPEC-0328 | current | constraint |  | `docs/architecture/ingestion.md:98` | `{:error, {:validate_paths, {:invalid_paths, keys}}}` when any key is not a non-blank, NUL-free, valid UTF-8 string (`keys` lists every invalid one unchanged; keys are identifiers, so they are never sanitized) |  |
| SPEC-0329 | current | behaviour |  | `docs/architecture/ingestion.md:100` | strips NUL bytes from `:string` fields because Postgres cannot store them |  |
| SPEC-0330 | current | constraint |  | `docs/architecture/ingestion.md:100` | an identifier field such as `ParsedBook.source_file_path` or `FailedIngest.input_identifier` must never rely on it |  |
| SPEC-0331 | current | constraint |  | `docs/architecture/ingestion.md:100` | Reject unstorable identifiers at the pipeline's run-level fallible step instead, as `validate_paths/1` does. |  |
| SPEC-0332 | current | behaviour |  | `docs/architecture/ingestion.md:102` | A fatal error means nothing was attempted, and the caller gets `{:error, {step, reason}}`. |  |
| SPEC-0333 | current | behaviour |  | `docs/architecture/ingestion.md:102` | A run where every item failed still completes, and the caller gets `{:error, {:no_items_ingested, summary}}` from `finalize_ingest/3` in the `do` body, never from `else`. |  |
| SPEC-0334 | current | constraint |  | `docs/architecture/ingestion.md:104` | Item-level step names follow `"pipeline.step"` convention (e.g., `"books.parse"`, `"docs.embed"`), with one exception: the index stage both pipelines share records `"search_backend.index"`. |  |
| SPEC-0335 | current | behaviour |  | `docs/architecture/ingestion.md:104` | A pipeline-fatal row carries its step's bare name: `"download"`, `"validate_paths"`, or `"ingest"` for an untagged error. |  |
| SPEC-0336 | current | behaviour |  | `docs/architecture/ingestion.md:104` | The item-level steps are `"books.load_binary"`, `"books.parse"`, `"books.persist"` and `"books.embed"` for Books, and `"docs.persist_raw"`, `"docs.parse"`, `"docs.persist"`, `"docs.embed"` and `"docs.embed_persist"` for Documents. |  |
| SPEC-0337 | current | non-functional |  | `docs/architecture/ingestion.md:107` | The behaviour owns the union; adding a new implementation means adding its error types to the union. |  |
| SPEC-0338 | current | behaviour |  | `docs/architecture/ingestion.md:107` | `c:Cake.Books.Pipeline.load_binary/1` is specced `{:error, any()}` although `load_error()` is declared for it |  |
| SPEC-0339 | current | behaviour |  | `docs/architecture/ingestion.md:107` | `c:Cake.Documents.Pipeline.download/1` returns `{:error, :download, any()}` |  |
| SPEC-0340 | current | behaviour |  | `docs/architecture/ingestion.md:107` | `c:Cake.Embeddings.Behaviour.embed/3` returns `{:error, String.t()}` with no named type |  |
| SPEC-0341 | current | behaviour |  | `docs/architecture/ingestion.md:107` | Six unions follow the pattern today: `t:Cake.Documents.Pipeline.retry_from_raw_error/0`, `t:Cake.Generation.error_reason/0`, `t:Cake.Decomposition.error_reason/0`, and the three worked through here |  |
| SPEC-0342 | current | behaviour |  | `docs/architecture/ingestion.md:109` | union of `Snap.ResponseError.t()`, `Snap.HTTPError.t()` (a non-2xx response whose body is not JSON), `Snap.HTTPClient.Error.t()` (a failed connection, and a 5xx or 429, which `Cake.Search.HTTPClient` puts in that class), and `Jason.DecodeError.t()` |  |
| SPEC-0343 | current | non-functional |  | `docs/architecture/ingestion.md:109` | Keeping the union complete is a review rule |  |
| SPEC-0344 | current | behaviour |  | `docs/architecture/ingestion.md:109` | `index_document/3` returns the same union, passing Snap's `{:error, reason}` through unchanged. |  |
| SPEC-0345 | current | behaviour |  | `docs/architecture/ingestion.md:111` | union of `File.posix()` (Disk adapter) and `term()` (S3 adapter, because `ExAws.request/1` specs `{:error, term()}`) |  |
| SPEC-0346 | current | behaviour |  | `docs/architecture/ingestion.md:111` | The Disk implementation narrows its own specs to `File.posix()` independently. |  |
| SPEC-0347 | current | behaviour |  | `docs/architecture/ingestion.md:111` | What the S3 side actually returns is `{:http_error, status, response}` when the store answered, and the transport error when it could not be reached. |  |
| SPEC-0348 | current | behaviour |  | `docs/architecture/ingestion.md:113` | union of `{:invalid_input, map()}` and `{String.t(), Ecto.Changeset.t() \| chunk_error() \| {:concurrent_ingest, Ecto.UUID.t()}}` |  |
| SPEC-0349 | current | behaviour |  | `docs/architecture/ingestion.md:113` | `chunk_error()` itself a union of `{:invalid_chunk, keyword(), map()}` and `{:chunk_insert_count_mismatch, non_neg_integer(), non_neg_integer()}` |  |
| SPEC-0350 | current | constraint |  | `docs/architecture/ingestion.md:113` | Fully concrete — every error path is accounted for. |  |
| SPEC-0351 | current | non-functional |  | `docs/architecture/ingestion.md:115` | define the union in the behaviour (or module that owns the contract), use it in callback specs, and let each implementation narrow to its subset |  |
| SPEC-0352 | current | behaviour |  | `docs/architecture/search.md:7` | **`Cake.Search`** is a vanilla module owning Cake-internal search orchestration. |  |
| SPEC-0353 | current | behaviour |  | `docs/architecture/search.md:7` | It exposes three search entry points (`search_chunks/4`, `search_chunks_with_context/5`, and `search_docs/4` |  |
| SPEC-0354 | current | behaviour |  | `docs/architecture/search.md:7` | the latter an alias of `search_chunks/4` that nothing in `lib/` or `test/` calls |  |
| SPEC-0355 | current | behaviour |  | `docs/architecture/search.md:7` | each supporting three modes (`:keyword`, `:vector`, `:hybrid`) |  |
| SPEC-0356 | current | constraint | X | `docs/architecture/search.md:7` | The mode is the required first argument and has no default |  |
| SPEC-0357 | current | behaviour |  | `docs/architecture/search.md:7` | both callers in `lib/`, `Cake.Conversation` and `CakeWeb.SearchLive`, pass `:hybrid` |  |
| SPEC-0358 | current | behaviour |  | `docs/architecture/search.md:7` | The module reads the target index and the search fields from the GDS module passed via the `:gds` opt. |  |
| SPEC-0359 | current | behaviour |  | `docs/architecture/search.md:7` | it hydrates its hits and expands neighbors through that GDS and returns `Search.Result` structs |  |
| SPEC-0360 | current | behaviour |  | `docs/architecture/search.md:7` | where `search_chunks/4` and `search_docs/4` return the backend's hits (`{:ok, [Hit.t()]}`) |  |
| SPEC-0361 | current | behaviour |  | `docs/architecture/search.md:7` | It also owns the pure scoring utilities (`cosine_similarity/2`, `score_results/2`, `normalize_and_combine/1`, `sort_by_relevance/1`) |  |
| SPEC-0362 | current | behaviour |  | `docs/architecture/search.md:7` | `default_size/0` (30) |  |
| SPEC-0363 | current | behaviour |  | `docs/architecture/search.md:7` | `default_k/0` (30) |  |
| SPEC-0364 | current | behaviour |  | `docs/architecture/search.md:7` | `default_ef_search/0` (256) |  |
| SPEC-0365 | current | behaviour |  | `docs/architecture/search.md:7` | `default_keyword_weight/0` (0.8, the boost on the hybrid `should` clause) |  |
| SPEC-0366 | current | behaviour |  | `docs/architecture/search.md:7` | `default_expand_offset/0` (2, the neighbor window `search_chunks_with_context/5` expands by) |  |
| SPEC-0367 | current | behaviour |  | `docs/architecture/search.md:7` | `:size`, `:k`, `:ef_search`, `:keyword_weight` and `:fields` (replacing the GDS's `search_fields/0`) in opts, and `expand` as the fourth positional argument of `search_chunks_with_context/5` |  |
| SPEC-0368 | current | behaviour |  | `docs/architecture/search.md:7` | `:keyword` reads `:fields` and `:size`; `:vector` reads `:k`, `:size` and `:ef_search`; `:hybrid` reads all five |  |
| SPEC-0369 | current | behaviour |  | `docs/architecture/search.md:9` | Each backend translates `%Cake.Search.Query{}` into its native query format, executes it, and maps results back into `[%Cake.Search.Hit{}]`. |  |
| SPEC-0370 | current | non-functional |  | `docs/architecture/search.md:9` | Injected via config (`Application.get_env(:cake, :search_backend)`), mockable with Mox. |  |
| SPEC-0371 | current | behaviour |  | `docs/architecture/search.md:9` | Current implementation: `Cake.Search.Backend.OpenSearch`. |  |
| SPEC-0372 | current | behaviour |  | `docs/architecture/search.md:11` | `new/2` (accepts `:size` and `:min_score`) |  |
| SPEC-0373 | current | behaviour |  | `docs/architecture/search.md:11` | `knn/5` (an optional `:ef_search`, emitted as the clause's `method_parameters.ef_search`; `Cake.Search` always passes it) |  |
| SPEC-0374 | current | behaviour |  | `docs/architecture/search.md:11` | `match/4` (an optional `:boost`, default 1.0; `Cake.Search` passes the keyword weight as the boost on hybrid queries) |  |
| SPEC-0375 | current | behaviour |  | `docs/architecture/search.md:11` | `filter_term/3`, `min_score/2`, `size/2` |  |
| SPEC-0376 | current | behaviour |  | `docs/architecture/search.md:11` | `Backend.OpenSearch.to_query_map/1` converts a Query into the nested map OpenSearch expects. |  |
| SPEC-0377 | current | constraint |  | `docs/architecture/search.md:13` | Every backend maps its native hit type into `%Hit{}` at the boundary; downstream code (`load_from_hits/1`, result builders) works exclusively with hits. |  |
| SPEC-0378 | current | constraint |  | `docs/architecture/search.md:13` | `Hit.id` is taken from the document's own `id` field in `_source`, not from the OpenSearch `_id`, so every indexer must store an `id` field |  |
| SPEC-0379 | current | behaviour |  | `docs/architecture/search.md:13` | `Pipelines.add_to_search_backend/3` indexes each record under `record.id`, and so do the two retry-path indexers in `Books.Pipeline` and `Documents.Pipeline`, which call `Backend.backend().index_document/3` directly |  |
| SPEC-0380 | current | constraint |  | `docs/architecture/search.md:15` | **`Cake.Search.Deployment`** is the OpenSearch `Snap.Cluster` — connection management and index lifecycle only, not query logic. |  |
| SPEC-0381 | current | behaviour |  | `docs/architecture/search.md:15` | `create_missing_collections/1` takes `{name_module, mapping_schema}` pairs (`collections/0` reads the configured ones from `:search_collections`), lists the cluster's collections and creates the missing ones with `Backend.OpenSearch.build_mapping/1` |  |
| SPEC-0382 | current | behaviour |  | `docs/architecture/search.md:15` | `:text` → `text`; `:embedding` → an HNSW `knn_vector`, sized by `:default_embedding_dimension`, on the `faiss` engine with cosine similarity, `ef_construction: 512`, `m: 16`; everything else `keyword` |  |
| SPEC-0383 | current | non-functional |  | `docs/architecture/search.md:15` | three index settings: `index.knn`, a 30 s `index.refresh_interval` and `index.merge.policy.max_merge_at_once: 2` |  |
| SPEC-0384 | current | behaviour |  | `docs/architecture/search.md:15` | a cluster that is not reachable yet (a failed connection, or a 5xx or 429, which `Cake.Search.HTTPClient` reports in the same class) returns `{:error, {step, error}}` |  |
| SPEC-0385 | current | behaviour |  | `docs/architecture/search.md:15` | a cluster that refuses the request (a rejected mapping, for one) raises |  |
| SPEC-0386 | current | behaviour |  | `docs/architecture/search.md:15` | A create answered with `resource_already_exists_exception` counts as created |  |
| SPEC-0387 | current | constraint |  | `docs/architecture/search.md:15` | A collection the pass did not create itself has its `embedding` mapping checked against the declared one, and a mismatch raises, once the pass has been through every collection (so the missing ones are still created) and naming each one that is wrong |  |
| SPEC-0388 | current | behaviour |  | `docs/architecture/search.md:15` | `create_collections_unless_exist/2` is the same pass for a caller that wants it to raise either way. |  |
| SPEC-0389 | current | constraint |  | `docs/architecture/search.md:15` | Both call `Backend.OpenSearch` directly rather than through `Backend.backend/0`, so a second backend would get no boot-time collection creation. |  |
| SPEC-0390 | current | constraint |  | `docs/architecture/search.md:17` | is the `Snap.HTTPClient` adapter the `Deployment` puts in front of the configured one, in its `init/1`, so it is there under every config the cluster starts with |  |
| SPEC-0391 | current | behaviour |  | `docs/architecture/search.md:17` | a 5xx or a 429 becomes `{:error, %Snap.HTTPClient.Error{reason: :unavailable}}`, the class of a failed connection, with the response kept as a `Snap.HTTPError` in `origin`; every other response goes to Snap untouched |  |
| SPEC-0392 | current | behaviour |  | `docs/architecture/search.md:17` | An exception the wrapped adapter raises (Finch raises when no pooled connection frees up in time) comes back as `{:error, %Snap.HTTPClient.Error{reason: :adapter_raised}}` |  |
| SPEC-0393 | current | behaviour |  | `docs/architecture/search.md:17` | an exit in the caller (Finch's, when its pool goes away during a checkout) as `reason: :adapter_exited` |  |
| SPEC-0394 | current | behaviour |  | `docs/architecture/search.md:17` | The wrapped adapter's own options sit beside `:adapter` in this adapter's options |  |
| SPEC-0395 | current | behaviour |  | `docs/architecture/search.md:17` | Every `Backend.OpenSearch` call goes through it, so a search or an index request against an unavailable cluster returns that transport-class error too. |  |
| SPEC-0396 | current | behaviour |  | `docs/architecture/search.md:19` | It is a `:temporary` `Task` child of the application, started right after the `Deployment`, that runs `create_missing_collections/1` over `collections/0` until a pass completes and then exits. |  |
| SPEC-0397 | current | non-functional |  | `docs/architecture/search.md:19` | it logs each failed attempt as a warning with the reason and retries after a delay that doubles from `:initial_ms` to `:max_ms` (1 s to 30 s; `config :cake, Cake.Search.CollectionSetup` |  |
| SPEC-0398 | current | constraint |  | `docs/architecture/search.md:19` | `start_link/1` refuses a delay that is not a positive integer |  |
| SPEC-0399 | current | behaviour |  | `docs/architecture/search.md:19` | with no limit on attempts |  |
| SPEC-0400 | current | non-functional |  | `docs/architecture/search.md:19` | a release has no `entrypoint.sh` to wait for it |  |
| SPEC-0401 | current | behaviour |  | `docs/architecture/search.md:19` | Until then the application serves and a search returns the backend's `{:error, _}` tuple. |  |
| SPEC-0402 | current | behaviour |  | `docs/architecture/search.md:19` | A refusal crashes the task once and, because the child is temporary, is not retried and never counts against the supervisor's restart limit |  |
| SPEC-0403 | current | non-functional |  | `docs/architecture/search.md:19` | the application stays up without that collection until the cause is fixed and it is restarted |  |
| SPEC-0404 | current | behaviour |  | `docs/architecture/search.md:21` | OpenAI is the only one: `embed/3` has a single clause, `embed(:openai, …)`, and any other provider raises `FunctionClauseError`. |  |
| SPEC-0405 | current | non-functional |  | `docs/architecture/search.md:21` | Implements `Cake.Embeddings.Behaviour` for Mox substitution. |  |
| SPEC-0406 | current | constraint |  | `docs/architecture/search.md:21` | It embeds the text it is given verbatim — it does no title prepending itself. |  |
| SPEC-0407 | current | behaviour |  | `docs/architecture/search.md:21` | At ingestion time the pipelines prepend a title to the text before calling it (the chunk's `section_title` for books, the document `title` for docs) |  |
| SPEC-0408 | current | behaviour |  | `docs/architecture/search.md:21` | query-time callers embed the question as-is |  |
| SPEC-0409 | current | constraint |  | `docs/architecture/search.md:21` | Used at both ingestion time (by the pipelines) and query time (by `Cake.Conversation`, and directly by `CakeWeb.SearchLive`, which is why `CakeWeb` declares `Cake.Embeddings` as a boundary dep) |  |
| SPEC-0410 | current | behaviour |  | `docs/architecture/search.md:22` | Indices are one-per-GDS on a shared OpenSearch cluster |  |
| SPEC-0411 | current | behaviour |  | `docs/architecture/search.md:22` | `collection_name/0` returns a fixed name per GDS (currently `"chunks_of_books"` and `"docs"`) |  |
| SPEC-0412 | current | behaviour |  | `docs/architecture/search.md:28` | `:keyword` (BM25 multi_match), `:vector` (k-NN with cosine similarity over an HNSW/FAISS index), and `:hybrid` (vector in `must`, keyword in `should` with configurable boost) |  |
| SPEC-0413 | current | behaviour |  | `docs/architecture/search.md:28` | Both callers in `lib/` pass `:hybrid` because pure vector search struggles with exact identifiers and rare terms |  |
| SPEC-0414 | current | constraint |  | `docs/architecture/search.md:30` | A new backend implementation instantiates the conformance suite, `Cake.Search.BackendConformance`, and must pass it unchanged |  |
| SPEC-0415 | current | behaviour |  | `docs/architecture/search.md:32` | `search_chunks_with_context/5` returns `{:ok, [Cake.Search.Result.t()]}` (or the backend's error tuple). |  |
| SPEC-0416 | current | behaviour |  | `docs/architecture/search.md:32` | Direct hits carry `hit_source: :search` and the backend `_score`; expanded neighbors carry `hit_source: :expansion` and `backend_score: nil`. |  |
| SPEC-0417 | current | constraint |  | `docs/architecture/search.md:32` | The Result struct is the single carrier of retrieval metadata through the rest of the pipeline |  |
| SPEC-0418 | current | constraint | V | `docs/architecture/search.md:32` | everything above the Search.Result boundary speaks CAKE; everything below speaks vendor |  |
| SPEC-0419 | current | behaviour |  | `docs/architecture/search.md:32` | CAKE-computed scores (`cosine_score`, `relevance_score`) are populated by `Search.score_results/2` and `Search.normalize_and_combine/1` |  |
| SPEC-0420 | current | behaviour |  | `docs/architecture/search.md:32` | `prompt_index` is populated by `Prompt.prepare_context/2` on auto turns and read by nothing |  |
| SPEC-0421 | current | behaviour |  | `docs/architecture/search.md:32` | `Responses` takes each index from the `{index, result}` pair it is handed |  |
| SPEC-0422 | current | behaviour |  | `docs/architecture/search.md:32` | Each Result also carries a `Search.Provenance` describing the search conditions (type, query text, and the query's embedding model when the caller passes `:embedding_model`, as `Conversation` and `SearchLive` do) |  |
| SPEC-0423 | current | constraint |  | `docs/architecture/conversation.md:7` | **`Cake.Conversation` is the sole orchestrator, and every other module in the layer is a peer service that it calls.** |  |
| SPEC-0424 | current | constraint |  | `docs/architecture/conversation.md:7` | The dependency graph is a DAG. |  |
| SPEC-0425 | current | behaviour |  | `docs/architecture/conversation.md:7` | `Prompt` and `Responses` consume `Cake.Search` result types |  |
| SPEC-0426 | current | constraint |  | `docs/architecture/conversation.md:7` | `Responses` calls `Cake.Citations` (a kernel module that nothing else calls, `Conversation` included) |  |
| SPEC-0427 | current | behaviour |  | `docs/architecture/conversation.md:7` | `Cake.Decomposition.LLM` calls `Prompt.decomposition_prompt/1` and `Generation.complete_json/3` |  |
| SPEC-0428 | current | behaviour |  | `docs/architecture/conversation.md:10` | Conversation → Prompt |  |
| SPEC-0429 | current | behaviour |  | `docs/architecture/conversation.md:11` | Conversation → Decomposition (opt-in; Decomposition.LLM → Prompt, Generation) |  |
| SPEC-0430 | current | behaviour |  | `docs/architecture/conversation.md:12` | Conversation → Search (Cake.Search → Cake.Search.Backend → OpenSearch) |  |
| SPEC-0431 | current | behaviour |  | `docs/architecture/conversation.md:13` | Conversation → Embeddings |  |
| SPEC-0432 | current | behaviour |  | `docs/architecture/conversation.md:14` | Conversation → Generation |  |
| SPEC-0433 | current | behaviour |  | `docs/architecture/conversation.md:15` | Conversation → Responses (Responses → Citations) |  |
| SPEC-0434 | current | behaviour |  | `docs/architecture/conversation.md:18` | is a GenServer managing single-conversation state: message history, retrieved chunks, chunk map, citations, accumulated errors |  |
| SPEC-0435 | current | behaviour |  | `docs/architecture/conversation.md:18` | `start/1` spawns it under the `Cake.ConversationSupervisor` DynamicSupervisor |  |
| SPEC-0436 | current | constraint |  | `docs/architecture/conversation.md:18` | `:id` and `:gds` are validated before the process spawns (a missing one returns `{:error, %KeyError{}}`) |  |
| SPEC-0437 | current | constraint |  | `docs/architecture/conversation.md:18` | `:embedder`, `:response_model` and `:provider` are required when the state is built |  |
| SPEC-0438 | current | behaviour |  | `docs/architecture/conversation.md:18` | the collaborator modules (`:embeddings`, `:generation`, `:responses`, `:decomposition`) and the three decomposition budgets are optional |  |
| SPEC-0439 | current | behaviour |  | `docs/architecture/conversation.md:18` | an optional `:owner` pid (ChatLive passes itself) is monitored so the conversation stops when its owner exits |  |
| SPEC-0440 | current | constraint |  | `docs/architecture/conversation.md:18` | neither blocks the caller: every slow stage runs in a task under `Cake.TaskSupervisor` and reports back by PubSub broadcast (`Cake.Conversation.Events`) |  |
| SPEC-0441 | current | behaviour |  | `docs/architecture/conversation.md:18` | `autoask/2` casts the full retrieve-and-generate loop |  |
| SPEC-0442 | current | behaviour |  | `docs/architecture/conversation.md:18` | `manualask/2` replies `:ok` and retrieves candidate results (`[Search.Result.t()]`) in a `:retrieving` state, broadcasting them as `{:candidates_ready, _}` for the user to pick from |  |
| SPEC-0443 | current | behaviour |  | `docs/architecture/conversation.md:18` | `select_docs/2` then supplies the Citable ids of the chosen candidates (chunk ids, for books |  |
| SPEC-0444 | current | behaviour |  | `docs/architecture/conversation.md:18` | the web layer groups candidates by document and expands a document selection back into candidate ids via `Cake.Candidates` |  |
| SPEC-0445 | current | behaviour |  | `docs/architecture/conversation.md:18` | rejects unknown ids synchronously, and otherwise replies `:ok` while generation proceeds in a task |  |
| SPEC-0446 | current | behaviour |  | `docs/architecture/conversation.md:18` | When the `:decomposition` opt is set (a `Cake.Decomposition` implementation; default `nil`), an auto-mode turn that begins before any turn has completed decomposes the question before searching |  |
| SPEC-0447 | current | behaviour |  | `docs/architecture/conversation.md:18` | Follow-up auto turns reuse cached search results rather than re-retrieving (`manualask/2` always searches again) |  |
| SPEC-0448 | current | behaviour |  | `docs/architecture/conversation.md:18` | a completed retrieval that found nothing (`[]`) is cached and reused like any other, distinguishable from the never-retrieved `nil` |  |
| SPEC-0449 | current | behaviour |  | `docs/architecture/conversation.md:18` | A completed manual turn caches every candidate it retrieved, not only the ones the user selected, so the next auto turn answers over all of them. |  |
| SPEC-0450 | current | behaviour |  | `docs/architecture/conversation.md:19` | `Cake.Conversation.Events` defines the four broadcast shapes on the `"conversation:#{id}"` topic (`Events.topic/1`) |  |
| SPEC-0451 | current | behaviour |  | `docs/architecture/conversation.md:19` | `{:state_change, state_name}` whenever the turn FSM moves (`:retrieving`, `:awaiting_selection`, `:generating`, `:idle` |  |
| SPEC-0452 | current | behaviour |  | `docs/architecture/conversation.md:19` | an auto turn broadcasts `:generating` once before its combined retrieve-and-generate task and `:idle` when it finishes |  |
| SPEC-0453 | current | behaviour |  | `docs/architecture/conversation.md:19` | `{:candidates_ready, candidates}`, `{:response_ready, %{response: text, citations: list, actions: list, warnings: list}}`, and `{:error, reason}` |  |
| SPEC-0454 | current | constraint |  | `docs/architecture/conversation.md:19` | The four keys of a `:response_ready` payload are always present and come from the turn's `Cake.Responses.Result` |  |
| SPEC-0455 | current | behaviour |  | `docs/architecture/conversation.md:19` | its `final_text`, `citations`, `actions` and `warnings`, the last two unchanged and empty when there is nothing to download or to warn about |  |
| SPEC-0456 | current | behaviour |  | `docs/architecture/conversation.md:19` | An `autoask/2` that arrives while a turn is `:generating` is stored in `queued_question` (a later one overwrites an earlier one) |  |
| SPEC-0457 | current | behaviour |  | `docs/architecture/conversation.md:19` | replayed as a fresh turn when the current one ends, whether it completed, failed or crashed |  |
| SPEC-0458 | current | constraint |  | `docs/architecture/conversation.md:19` | every other invalid transition has no clause and crashes the GenServer by design — the UI is expected to prevent it |  |
| SPEC-0459 | current | behaviour |  | `docs/architecture/conversation.md:19` | `select_docs/2` rejects unknown ids with `{:error, {:unknown_candidate_ids, ids}}` and returns the conversation to `:idle` |  |
| SPEC-0460 | current | behaviour |  | `docs/architecture/conversation.md:19` | A `:flat` fan-out fails the whole turn with `{:error, :sub_search_timeout}` or `{:error, {:sub_search_crashed, reason}}` |  |
| SPEC-0461 | current | behaviour |  | `docs/architecture/conversation.md:19` | `t:Cake.Decomposition.error_reason/0` is `{:invalid_response, _}` or `{:generation, _}` |  |
| SPEC-0462 | current | behaviour | X | `docs/architecture/conversation.md:19` | `t:Cake.Generation.error_reason/0` enumerates transport, timeout, rate-limit, auth, HTTP-status, malformed-response, malformed-JSON, empty-response, content-filter and provider errors |  |
| SPEC-0463 | current | behaviour |  | `docs/architecture/conversation.md:19` | an embedding failure is a `String.t()` and a search failure one of the backend's error structs (`t:Cake.Search.Backend.search_error/0`), and both are broadcast unchanged as `{:error, reason}` |  |
| SPEC-0464 | current | behaviour |  | `docs/architecture/conversation.md:19` | Four read-only calls — `GenServer.call(pid, :search_results \| :chunk_map \| :citations \| :inspect)` — expose state for tests and tooling with no public wrapper |  |
| SPEC-0465 | current | behaviour |  | `docs/architecture/conversation.md:19` | `:search_results` replies `[]` for the never-retrieved `nil` |  |
| SPEC-0466 | current | behaviour |  | `docs/architecture/conversation.md:19` | The child spec is `restart: :temporary`, which is what makes the owner-exit stop final under `Cake.ConversationSupervisor`. |  |
| SPEC-0467 | current | behaviour |  | `docs/architecture/conversation.md:21` | Builds the messages list for the LLM (system prompt, conversation history, retrieved context as a numbered block, user question). |  |
| SPEC-0468 | current | behaviour |  | `docs/architecture/conversation.md:21` | On auto turns `prepare_context/2` filters chunks by relevance floor and chunk ceiling and assigns dense 1..N indices |  |
| SPEC-0469 | current | behaviour |  | `docs/architecture/conversation.md:21` | a manual turn does not go through it: `Conversation` numbers the candidates the user picked from 1 itself, with no relevance floor and no chunk ceiling |  |
| SPEC-0470 | current | behaviour |  | `docs/architecture/conversation.md:21` | `decomposition_prompt/1` (the JSON-answering prompt `Decomposition.LLM` sends) |  |
| SPEC-0471 | current | behaviour |  | `docs/architecture/conversation.md:21` | `build_with_prior_answers/5` (folds accumulated sub-question/answer pairs into the system message for sequential resolution) |  |
| SPEC-0472 | current | behaviour |  | `docs/architecture/conversation.md:21` | `fit_answer_pairs/2` (evicts oldest pairs to fit the token budget) |  |
| SPEC-0473 | current | behaviour | V | `docs/architecture/conversation.md:21` | `estimate_tokens/1` (~4 chars/token estimate) |  |
| SPEC-0474 | current | behaviour |  | `docs/architecture/conversation.md:21` | `self_ask_prompt/3` (the marker-teaching driver prompt with accumulated pairs folded in) |  |
| SPEC-0475 | current | behaviour |  | `docs/architecture/conversation.md:21` | `parse_self_ask_response/1` (classifies the model's reply as a follow-up question or the final answer) |  |
| SPEC-0476 | current | behaviour |  | `docs/architecture/conversation.md:21` | `ircot_prompt/3` (the CoT driver prompt with accumulated reasoning steps and their retrieved context folded in) |  |
| SPEC-0477 | current | behaviour |  | `docs/architecture/conversation.md:21` | `ircot_schema/0` (the `reasoning`/`retrieval_query` JSON schema its structured replies must satisfy) |  |
| SPEC-0478 | current | behaviour |  | `docs/architecture/conversation.md:21` | `parse_ircot_response/1` (classifies a validated step as continue-with-query or done) |  |
| SPEC-0479 | current | constraint |  | `docs/architecture/conversation.md:21` | The rest of its public surface is the prompt text itself — `system_message_with_context/1`, `system_message_no_context/0`, `self_ask_system_message/0`, `ircot_system_message/0`, `decomposition_system_message/0` |  |
| SPEC-0480 | current | behaviour |  | `docs/architecture/conversation.md:21` | `format_chunk/1` (one numbered context entry) |  |
| SPEC-0481 | current | behaviour |  | `docs/architecture/conversation.md:21` | `history_messages/1`, which keeps only the last five exchanges |  |
| SPEC-0482 | current | behaviour |  | `docs/architecture/conversation.md:21` | `prepare_context/2` returns `{indexed_chunks, context_quality}`, the quality being `:good` or `:none` |  |
| SPEC-0483 | current | behaviour |  | `docs/architecture/conversation.md:21` | `Conversation` discards it today |  |
| SPEC-0484 | current | behaviour |  | `docs/architecture/conversation.md:21` | Its ceiling and floor default to 10 chunks and a relevance of 0.3 (`:max_chunks`, `:min_relevance`) |  |
| SPEC-0485 | current | constraint |  | `docs/architecture/conversation.md:21` | `Conversation` passes neither opt, so nothing configures them |  |
| SPEC-0486 | current | constraint |  | `docs/architecture/conversation.md:21` | A result with no relevance score never passes the floor, whatever the floor: `nil` is not a score of zero. |  |
| SPEC-0487 | current | behaviour |  | `docs/architecture/conversation.md:21` | `parse_ircot_response/1` treats a blank `retrieval_query` as the terminator too, not only `null`. |  |
| SPEC-0488 | planned | behaviour |  | `docs/architecture/conversation.md:23` | **`Cake.Retrieval`** (planned) will own retrieval strategy: search, scoring, autorating. |  |
| SPEC-0489 | current | behaviour |  | `docs/architecture/conversation.md:23` | Today search and scoring are split between `Conversation` and `Cake.Search` |  |
| SPEC-0490 | current | constraint |  | `docs/architecture/conversation.md:23` | autorating is not implemented anywhere |  |
| SPEC-0491 | current | behaviour |  | `docs/architecture/conversation.md:25` | Two callbacks: `complete/3` (plain completion for the main answer) and `complete_json/3` (schema-constrained JSON completion, used by `Decomposition.LLM` and by `Conversation`'s IRCoT loop) |  |
| SPEC-0492 | current | constraint |  | `docs/architecture/conversation.md:25` | Callers: `Conversation` and `Cake.Decomposition.LLM`. |  |
| SPEC-0493 | current | behaviour |  | `docs/architecture/conversation.md:25` | Defines `Cake.Generation` as a behaviour; `Cake.Generation.OpenAI` is the real implementation. |  |
| SPEC-0494 | current | behaviour |  | `docs/architecture/conversation.md:25` | `Cake.Generation.Anthropic` is a placeholder stub. |  |
| SPEC-0495 | current | behaviour |  | `docs/architecture/conversation.md:27` | Builds the chunk map (integer index → chunk metadata), parses citation markers through `Cake.Citations` |  |
| SPEC-0496 | current | constraint |  | `docs/architecture/conversation.md:27` | keeps one citation per retrieval unit (by `Cake.Citable` `:id`, so a unit at two prompt indices is cited once, under the index whose marker appears first) |  |
| SPEC-0497 | current | behaviour |  | `docs/architecture/conversation.md:27` | renumbers the survivors 1..N by first appearance with no gaps |  |
| SPEC-0498 | current | behaviour |  | `docs/architecture/conversation.md:27` | rewrites the `[N]` markers in the text to match: two markers for one unit show the same number |  |
| SPEC-0499 | current | behaviour |  | `docs/architecture/conversation.md:27` | hallucinated markers take no number, are removed and are reported as warnings |  |
| SPEC-0500 | current | behaviour |  | `docs/architecture/conversation.md:27` | It derives one `:download` action per unique non-`nil` citation `source_ref` (citations without one yield no action) |  |
| SPEC-0501 | current | behaviour |  | `docs/architecture/conversation.md:27` | `Cake.Responses.Behaviour` defines the contract; `Cake.Responses.Result` is the output struct. |  |
| SPEC-0502 | current | behaviour |  | `docs/architecture/conversation.md:27` | `Conversation` keeps the result's `chunk_map` and `citations` and broadcasts its `final_text`, `citations`, `actions` and `warnings` |  |
| SPEC-0503 | current | behaviour |  | `docs/architecture/conversation.md:27` | the chat draws a source chip's download arrow from the `:download` actions and reports the warnings under the answer |  |
| SPEC-0504 | current | constraint |  | `docs/architecture/conversation.md:27` | Nothing reads `media`, `assigns` or `raw_text` today. |  |
| SPEC-0505 | current | constraint |  | `docs/architecture/conversation.md:29` | is a module of functions that hold no state and call no other process, with one side effect: `extract/2` logs a warning for each hallucinated index |  |
| SPEC-0506 | current | behaviour |  | `docs/architecture/conversation.md:29` | It parses `[N]` markers from response text, resolves them against the chunk map, separates hallucinated indices out |  |
| SPEC-0507 | current | behaviour |  | `docs/architecture/conversation.md:29` | they come back alongside the valid list, and `Responses` turns them into warnings |  |
| SPEC-0508 | current | behaviour |  | `docs/architecture/conversation.md:29` | and deduplicates, preserving first-appearance order |  |
| SPEC-0509 | current | constraint |  | `docs/architecture/conversation.md:29` | The numeric renumbering happens inside `Cake.Responses`, which renumbers the survivors by first appearance; nothing sorts them. |  |
| SPEC-0510 | current | constraint |  | `docs/architecture/conversation.md:29` | A `[0]` marker is always hallucinated, since prompt indices start at 1 on auto and manual turns alike, so it comes back as index `0` and `Responses` reports it as `{:hallucinated_citation, 0}`. |  |
| SPEC-0511 | current | behaviour |  | `docs/architecture/conversation.md:33` | **`Cake.Decomposition`** is the behaviour for query-decomposition strategies. |  |
| SPEC-0512 | current | behaviour |  | `docs/architecture/conversation.md:33` | Its single callback `decompose/2` is retrieval-free — question in, `{:ok, Decomposition.Result.t()}` or `{:error, reason}` out. |  |
| SPEC-0513 | current | constraint |  | `docs/architecture/conversation.md:33` | Strategies never touch `Search` or `Embeddings` |  |
| SPEC-0514 | current | behaviour |  | `docs/architecture/conversation.md:33` | `Conversation` performs all retrieval and feeds results back in as data. |  |
| SPEC-0515 | current | behaviour |  | `docs/architecture/conversation.md:35` | `strategy` is `:none` (atomic), `:flat` (independent sub-questions) |  |
| SPEC-0516 | current | behaviour |  | `docs/architecture/conversation.md:35` | `:sequential` (at least one `%{question, depends_on}` entry carries a dependency |  |
| SPEC-0517 | current | constraint |  | `docs/architecture/conversation.md:35` | `new/2` validates the DAG acyclic, and `topological_order/1` yields the resolution order |  |
| SPEC-0518 | current | constraint |  | `docs/architecture/conversation.md:35` | `:self_ask` (the model discovers its own follow-up questions at resolution time, so `sub_questions` is empty; `new/2` never derives it — a strategy module marks it explicitly) |  |
| SPEC-0519 | current | constraint |  | `docs/architecture/conversation.md:35` | `:ircot` (the model interleaves retrieval with chain-of-thought reasoning, emitting a retrieval query per reasoning step; like `:self_ask`, `sub_questions` is empty and a strategy module marks it explicitly) |  |
| SPEC-0520 | current | behaviour |  | `docs/architecture/conversation.md:37` | `Cake.Decomposition.LLM` is the shipped strategy: prompt from `Prompt.decomposition_prompt/1`, schema-constrained output via `Generation.complete_json/3` |  |
| SPEC-0521 | current | non-functional |  | `docs/architecture/conversation.md:37` | a Mox mock stands in for tests |  |
| SPEC-0522 | current | constraint |  | `docs/architecture/conversation.md:37` | Its JSON schema (`LLM.schema/0`) emits atomic-or-flat only |  |
| SPEC-0523 | current | constraint |  | `docs/architecture/conversation.md:37` | a `:sequential` result currently requires a strategy that emits dependency edges, and a `:self_ask` or `:ircot` result a strategy that marks it |  |
| SPEC-0524 | current | behaviour |  | `docs/architecture/conversation.md:37` | The `Conversation`-side machinery for all five tiers (atomic, flat, sequential, self-ask, IRCoT) is in place. |  |
| SPEC-0525 | current | behaviour |  | `docs/architecture/conversation.md:37` | `Conversation` calls `decompose(question, [])`, so the shipped strategy runs on its own compile-time defaults — `Cake.Generation.OpenAI` and `"gpt-4o-mini"` — not the conversation's `:generation` collaborator or `response_model`. |  |
| SPEC-0526 | current | behaviour |  | `docs/architecture/conversation.md:39` | Opt-in via `Conversation`'s `:decomposition` opt |  |
| SPEC-0527 | current | constraint |  | `docs/architecture/conversation.md:39` | the web app does not opt in today: `config :cake, Cake.Conversation`, which `ChatLive` builds its start opts from, sets no `:decomposition`, so production conversations run with `decomposition: nil` |  |
| SPEC-0528 | current | behaviour |  | `docs/architecture/conversation.md:39` | decomposition runs when an `autoask/2` turn begins while `search_results` is still `nil`, which means no turn has completed yet |  |
| SPEC-0529 | current | constraint |  | `docs/architecture/conversation.md:39` | `search_results` is written only when a whole turn succeeds, so a turn that retrieved and then failed leaves it `nil`, and the next auto turn searches and decomposes again |  |
| SPEC-0530 | current | constraint |  | `docs/architecture/conversation.md:39` | Manual mode never decomposes |  |
| SPEC-0531 | current | constraint |  | `docs/architecture/conversation.md:39` | any completed turn suppresses it: a prior manual turn's cached candidates and a turn whose retrieval found nothing (`[]`) alike |  |
| SPEC-0532 | current | behaviour |  | `docs/architecture/conversation.md:41` | Each merged result's `Search.Provenance` is stamped `decomposed: true`, with the `original_query` and a `sub_question_index` |  |
| SPEC-0533 | current | constraint |  | `docs/architecture/conversation.md:41` | The stamp is on the results kept in `State.search_results` and goes no further: a citation carries no provenance, nothing in `lib/` reads the three fields |  |
| SPEC-0534 | current | behaviour |  | `docs/architecture/conversation.md:41` | a unit that several sub-questions surfaced keeps only its highest-scoring hit, so only that sub-question's index |  |
| SPEC-0535 | current | behaviour |  | `docs/architecture/conversation.md:41` | Intermediate answers have their `[N]` markers stripped before being folded into the next prompt |  |
| SPEC-0536 | current | behaviour |  | `docs/architecture/conversation.md:41` | a `:self_ask` turn that ends by marker or an `:ircot` turn that ends by `null` reaches `Responses.process` with no markers and yields empty `citations` |  |
| SPEC-0537 | current | behaviour |  | `docs/architecture/conversation.md:41` | Among the self-ask and IRCoT endings, only the cap-exhaustion synthesis paths cite the merged context |  |
| SPEC-0538 | current | behaviour |  | `docs/architecture/conversation.md:41` | `:flat` and `:sequential` answers are always generated over it and cite it. |  |
| SPEC-0539 | current | constraint |  | `docs/architecture/conversation.md:45` | Every arrow originates from `Conversation`: |  |
| SPEC-0540 | current | behaviour |  | `docs/architecture/conversation.md:47` | User message arrives at `Conversation`. |  |
| SPEC-0541 | current | behaviour |  | `docs/architecture/conversation.md:48` | cached results are reused; otherwise it embeds the question and searches via `Cake.Search.search_chunks_with_context/5` |  |
| SPEC-0542 | current | behaviour |  | `docs/architecture/conversation.md:48` | With `:decomposition` set on such a no-cache `autoask` turn, `Decomposition.decompose` runs first and the turn searches once per sub-question, merging the results into one context |  |
| SPEC-0543 | current | behaviour |  | `docs/architecture/conversation.md:48` | Manual mode retrieves through `manualask/2`. |  |
| SPEC-0544 | current | behaviour |  | `docs/architecture/conversation.md:49` | `Conversation` → `Prompt.prepare_context` (filter and index chunks; they were ranked at retrieval, by `Search.sort_by_relevance/1`) |  |
| SPEC-0545 | current | behaviour |  | `docs/architecture/conversation.md:49` | Auto turns only: a manual turn indexes the user's selection instead. |  |
| SPEC-0546 | current | behaviour |  | `docs/architecture/conversation.md:50` | `Conversation` → `Prompt.build` (assemble messages list). |  |
| SPEC-0547 | current | behaviour |  | `docs/architecture/conversation.md:51` | `Conversation` → `Generation.complete` (LLM call). |  |
| SPEC-0548 | current | behaviour |  | `docs/architecture/conversation.md:52` | `Conversation` → `Responses.process` (chunk map, citations, structuring). |  |
| SPEC-0549 | current | behaviour |  | `docs/architecture/conversation.md:53` | `Conversation` updates state and notifies the frontend. |  |
| SPEC-0550 | current | behaviour |  | `docs/architecture/web.md:7` | It starts a `Conversation` GenServer |  |
| SPEC-0551 | current | behaviour |  | `docs/architecture/web.md:7` | subscribes to its PubSub topic for state-change, candidates-ready, response-ready, and error broadcasts |  |
| SPEC-0552 | current | behaviour |  | `docs/architecture/web.md:7` | ChatLive starts it as `:owner`, so it stops when the LiveView exits |  |
| SPEC-0553 | current | behaviour |  | `docs/architecture/web.md:7` | and monitors it the other way round |  |
| SPEC-0554 | current | behaviour |  | `docs/architecture/web.md:7` | If the conversation dies first, the page survives: it apologises, keeps the message history, disables the question form, and offers a "Start a new conversation" action |  |
| SPEC-0555 | current | behaviour |  | `docs/architecture/web.md:7` | starts a fresh `Conversation` with no memory of the earlier turns |  |
| SPEC-0556 | planned | behaviour |  | `docs/architecture/web.md:7` | restoring that state is #39 |  |
| SPEC-0557 | current | behaviour |  | `docs/architecture/web.md:7` | One window remains in which an auto-mode question can be lost to a conversation that dies between ChatLive's liveness check and the cast, because `autoask/2` does not acknowledge acceptance (#311) |  |
| SPEC-0558 | current | constraint |  | `docs/architecture/web.md:7` | Domain-level candidate grouping and chunk-ID extraction are delegated to **`Cake.Candidates`** |  |
| SPEC-0559 | current | constraint |  | `docs/architecture/web.md:7` | (a top-level boundary of its own |  |
| SPEC-0560 | current | behaviour |  | `docs/architecture/web.md:7` | it groups candidates by document id (the `Cake.Citable` `source_ref`, or the `id` of a unit with none) |  |
| SPEC-0561 | current | behaviour |  | `docs/architecture/web.md:7` | a title, a 100-character preview and a page label that counts distinct pages, so several chunks on page 5 read "PDF page 5" |  |
| SPEC-0562 | current | behaviour |  | `docs/architecture/web.md:7` | expands a selection of documents back into candidate ids (`all_chunk_ids/1`, behind "Use all", is every candidate's id) |  |
| SPEC-0563 | current | behaviour |  | `docs/architecture/web.md:7` | **`QuestionForm`** (question + mode validation) |  |
| SPEC-0564 | current | behaviour |  | `docs/architecture/web.md:7` | **`SelectionForm`** (document-selection validation with subset checking against available IDs) |  |
| SPEC-0565 | current | behaviour |  | `docs/architecture/web.md:9` | accepts PDF and ZIP uploads (ZIP archives are unpacked to PDFs via `Cake.Books.ZipExtractor`) |  |
| SPEC-0566 | current | behaviour |  | `docs/architecture/web.md:9` | writes the files through the configured `Cake.Books.Adapters` storage adapter |  |
| SPEC-0567 | current | behaviour |  | `docs/architecture/web.md:9` | then runs `Cake.Books.Pipeline.ingest/4` with `Cake.Books.Pdf.Pipeline` as an async task |  |
| SPEC-0568 | current | constraint |  | `docs/architecture/web.md:9` | 20 files, PDF or ZIP, through the drop zone |  |
| SPEC-0569 | current | constraint |  | `docs/architecture/web.md:9` | 200 PDFs through the folder option |  |
| SPEC-0570 | current | constraint |  | `docs/architecture/web.md:9` | each file up to 100 MB |  |
| SPEC-0571 | current | constraint |  | `docs/architecture/web.md:9` | bound compressed bytes only |  |
| SPEC-0572 | current | constraint |  | `docs/architecture/web.md:9` | `Cake.Books.ZipExtractor` bounds expansion, before and during inflation, by `:max_zip_entries` and `:max_zip_expanded_bytes` |  |
| SPEC-0573 | current | behaviour |  | `docs/architecture/web.md:9` | `UploadLive` reports a rejected archive with the limit it broke |  |
| SPEC-0574 | current | behaviour |  | `docs/architecture/web.md:9` | as the page's error when nothing else in the batch can be ingested (that error names only the first rejected archive) |  |
| SPEC-0575 | current | behaviour |  | `docs/architecture/web.md:9` | otherwise in a warning listing each rejected archive while the rest of the batch is ingested |  |
| SPEC-0576 | current | behaviour |  | `docs/architecture/web.md:9` | Indexed is not yet searchable: the collection takes in new documents every 30 seconds (`index.refresh_interval` |  |
| SPEC-0577 | current | behaviour |  | `docs/architecture/web.md:9` | nothing on this screen or in the chat says so (#410) |  |
| SPEC-0578 | current | behaviour |  | `docs/architecture/web.md:9` | A storage write that fails crashes the LiveView instead of being reported (#292). |  |
| SPEC-0579 | current | behaviour |  | `docs/architecture/web.md:11` | **`CakeWeb.SearchLive`** is a direct search UI at `/search` |  |
| SPEC-0580 | current | behaviour |  | `docs/architecture/web.md:11` | it embeds the query itself (`Cake.Embeddings` with `:default_provider` and `:default_embedding_model`) |  |
| SPEC-0581 | current | behaviour |  | `docs/architecture/web.md:11` | runs `Cake.Search.search_chunks_with_context/5` against the `Cake.Books.ParsedBook` GDS, which it hardcodes |  |
| SPEC-0582 | current | constraint |  | `docs/architecture/web.md:11` | renders the grouped results without starting a conversation |  |
| SPEC-0583 | current | behaviour |  | `docs/architecture/web.md:13` | is the documents list at `/documents`: a read-only table of what has been uploaded, newest first |  |
| SPEC-0584 | current | behaviour |  | `docs/architecture/web.md:13` | `Cake.Books.list_parsed_books_newest_first/0`, which returns a map of the six fields the list shows for each book, not a `ParsedBook` |  |
| SPEC-0585 | current | behaviour |  | `docs/architecture/web.md:13` | to a user the screen is "Documents" |  |
| SPEC-0586 | current | behaviour |  | `docs/architecture/web.md:13` | The list is read when the page opens and again when the Refresh button is pressed, and the page says when it was last read |  |
| SPEC-0587 | current | constraint |  | `docs/architecture/web.md:13` | nothing announces that an ingest finished, since the ingestion layer broadcasts nothing |  |
| SPEC-0588 | current | behaviour |  | `docs/architecture/web.md:13` | a book can read "failed" after a retry fixed it |  |
| SPEC-0589 | current | behaviour |  | `docs/architecture/web.md:13` | a scanned PDF "completed" with nothing searchable (#293) |  |
| SPEC-0590 | current | behaviour |  | `docs/architecture/web.md:13` | a title the parser got wrong is shown wrong (#86) |  |
| SPEC-0591 | current | behaviour |  | `docs/architecture/web.md:15` | is one document at `/documents/:id`: the same fields, plus its authors, its word count and the number of chunks it was split into (`Cake.Books.count_chunks/1`) |  |
| SPEC-0592 | current | behaviour |  | `docs/architecture/web.md:15` | with the download as the page's primary button |  |
| SPEC-0593 | current | behaviour |  | `docs/architecture/web.md:15` | A well-formed id that matches no document is a 404 |  |
| SPEC-0594 | current | behaviour |  | `docs/architecture/web.md:15` | one that is not a UUID is a 400 |  |
| SPEC-0595 | current | constraint |  | `docs/architecture/web.md:15` | There is no create, edit or delete on either page. |  |
| SPEC-0596 | current | behaviour |  | `docs/architecture/web.md:17` | **`CakeWeb.Titles`** is how a document's title is displayed in the chat and on the documents pages |  |
| SPEC-0597 | current | behaviour |  | `docs/architecture/web.md:17` | (the search screen shows the stored title as it is) |  |
| SPEC-0598 | current | behaviour |  | `docs/architecture/web.md:17` | `display/1` for a stored title, and `display_citation_label/1`, the chat's variant, for a citation's label |  |
| SPEC-0599 | current | constraint |  | `docs/architecture/web.md:17` | Neither corrects a title the parser got wrong. |  |
| SPEC-0600 | current | behaviour |  | `docs/architecture/web.md:19` | serves authenticated book downloads at `/books/download/*file_path` |  |
| SPEC-0601 | current | constraint |  | `docs/architecture/web.md:19` | only keys recorded as a `ParsedBook`'s `source_file_path` that also pass `Cake.Books.Adapters.valid_key?/1` are read back through the configured adapter |  |
| SPEC-0602 | current | behaviour |  | `docs/architecture/web.md:19` | the same store `UploadLive` writes to |  |
| SPEC-0603 | current | behaviour |  | `docs/architecture/web.md:19` | anything else is reported as not found |  |
| SPEC-0604 | current | behaviour |  | `docs/architecture/web.md:21` | is the landing page of the admin area at `/admin`, where the top bar's Admin link leads |  |
| SPEC-0605 | current | behaviour |  | `docs/architecture/web.md:21` | it names what an admin can manage, which today is the logins, and links to them |  |
| SPEC-0606 | current | constraint |  | `docs/architecture/web.md:23` | is three LiveViews under `/admin/users`, inside the admin `live_session`, so every one of them is behind the admin guard |  |
| SPEC-0607 | current | behaviour |  | `docs/architecture/web.md:23` | an admin creates a login, changes it, sets a new password for it, confirms its email by hand or takes the confirmation back, and removes it |  |
| SPEC-0608 | current | behaviour |  | `docs/architecture/web.md:25` | lists every login in username order: username, email, role, whether the email is confirmed, and created date |  |
| SPEC-0609 | current | behaviour |  | `docs/architecture/web.md:25` | "New login" is its primary action |  |
| SPEC-0610 | current | constraint |  | `docs/architecture/web.md:25` | each row but the admin's own has a Delete button behind a confirmation |  |
| SPEC-0611 | current | behaviour |  | `docs/architecture/web.md:25` | On a phone the table keeps the username, the role and Delete. |  |
| SPEC-0612 | current | behaviour |  | `docs/architecture/web.md:26` | at `/admin/users/:id`, is one login's page: its fields, and the way to its form and to setting its password |  |
| SPEC-0613 | current | behaviour |  | `docs/architecture/web.md:26` | It confirms an unconfirmed login by hand, or takes a confirmation back behind a confirmation dialog (`Cake.Accounts.set_user_confirmed/3`) |  |
| SPEC-0614 | current | constraint |  | `docs/architecture/web.md:26` | the admin's own page has neither button |  |
| SPEC-0615 | current | constraint |  | `docs/architecture/web.md:26` | The last confirmed admin's confirmation cannot be taken back either |  |
| SPEC-0616 | current | behaviour |  | `docs/architecture/web.md:26` | their page has the button all the same, and the refusal is a notice |  |
| SPEC-0617 | current | behaviour |  | `docs/architecture/web.md:27` | `:new` at `/admin/users/new` (username, email, password, role; `Cake.Accounts.create_user/1`) |  |
| SPEC-0618 | current | constraint |  | `docs/architecture/web.md:27` | `:edit` at `/admin/users/:id/edit` (username, email and role, never the password; `Cake.Accounts.update_user/2`, which leaves the confirmation as it was |  |
| SPEC-0619 | retired | behaviour |  | `docs/architecture/web.md:27` | `:password` at `/admin/users/:id/password` (a new password and nothing else; `Cake.Accounts.reset_user_password/2`) | quote no longer in source; replaced by SPEC-3199 |
| SPEC-0620 | current | behaviour |  | `docs/architecture/web.md:29` | What the panel refuses, it refuses on the page |  |
| SPEC-0621 | current | behaviour |  | `docs/architecture/web.md:29` | setting a password or deleting a login ends that user everywhere at once: the context deletes their sessions and tokens |  |
| SPEC-0622 | current | behaviour |  | `docs/architecture/web.md:29` | the LiveView then calls `CakeWeb.UserAuth.end_live_sessions/1`, which sends their open pages to the log-in page |  |
| SPEC-0623 | current | constraint | V | `docs/architecture/web.md:29` | why a typed password never comes back |  |
| SPEC-0624 | current | constraint | V | `docs/architecture/web.md:29` | how two admins working at once are kept from overwriting each other or acting on a login that is gone |  |
| SPEC-0625 | current | behaviour |  | `docs/architecture/web.md:31` | The home page is open to everyone. |  |
| SPEC-0626 | current | constraint |  | `docs/architecture/web.md:31` | The chat, the documents pages, the search and the upload are one `live_session` (`:authenticated_app`) behind a log-in |  |
| SPEC-0627 | current | behaviour |  | `docs/architecture/web.md:31` | so moving between them is a live navigation and not a page load |  |
| SPEC-0628 | current | constraint |  | `docs/architecture/web.md:31` | the download route sits behind the same plug |  |
| SPEC-0629 | current | constraint |  | `docs/architecture/web.md:31` | The admin area is a `live_session` of its own (`:admin`). |  |
| SPEC-0630 | current | constraint |  | `docs/architecture/web.md:31` | the ones a logged-in user is turned away from (register, log in, the two password-reset pages) |  |
| SPEC-0631 | current | constraint |  | `docs/architecture/web.md:31` | the settings page, which needs a log-in |  |
| SPEC-0632 | current | behaviour |  | `docs/architecture/web.md:31` | the two confirmation pages, open to both |  |
| SPEC-0633 | current | behaviour |  | `docs/architecture/web.md:31` | `CakeWeb.UserSessionController` takes the log-in form's POST and the log-out |  |
| SPEC-0634 | current | behaviour |  | `docs/architecture/web.md:31` | the settings page's password form posts to the same action with `_action=password_updated`, which logs the user in again after the change and returns them to the settings page |  |
| SPEC-0635 | current | behaviour |  | `docs/architecture/web.md:31` | The settings `live_session` also routes `/users/settings/confirm_email/:token`, the link mailed for an email change. |  |
| SPEC-0636 | current | constraint |  | `docs/architecture/web.md:31` | In development only, `/dev/dashboard` and `/dev/mailbox` are Phoenix's LiveDashboard and the Swoosh mailbox |  |
| SPEC-0637 | current | behaviour |  | `docs/architecture/web.md:33` | `fetch_current_user/2`, which the `:browser` pipeline runs on every request |  |
| SPEC-0638 | current | behaviour |  | `docs/architecture/web.md:33` | `require_authenticated_user/2`, `redirect_if_user_is_authenticated/2` and `require_admin/2`) and the four `on_mount/4` LiveView hooks (`:mount_current_user`, `:ensure_authenticated`, `:redirect_if_user_is_authenticated`, `:ensure_admin`) |  |
| SPEC-0639 | current | constraint |  | `docs/architecture/web.md:33` | The `/admin` scope is behind the plug `require_admin/2` and the hook `:ensure_admin` |  |
| SPEC-0640 | current | behaviour |  | `docs/architecture/web.md:33` | an admin goes through, a logged-in user who is not one is sent to the home page with a "not authorized" flash |  |
| SPEC-0641 | current | behaviour |  | `docs/architecture/web.md:33` | a visitor who is not logged in is sent to the log-in page |  |
| SPEC-0642 | current | constraint |  | `docs/architecture/web.md:33` | Neither needs the authentication plug or hook before it. |  |
| SPEC-0643 | current | constraint |  | `docs/architecture/web.md:33` | Both read the user, and so the role, from the database on each request and each mount, so a demotion takes effect on the user's next navigation |  |
| SPEC-0644 | current | behaviour |  | `docs/architecture/web.md:33` | `end_live_sessions/1` sends a user's open pages to the log-in page when an admin sets their password or deletes them, or when the settings page finds its user deleted |  |
| SPEC-0645 | retired | behaviour |  | `docs/architecture/web.md:33` | a password the user changes or resets themselves deletes their sessions without it | quote no longer in source; replaced by SPEC-3202 and SPEC-3203 |
| SPEC-0646 | current | constraint |  | `docs/architecture/web.md:33` | `:ensure_admin` looks the session up again on every event of a connected admin page |  |
| SPEC-0647 | current | constraint |  | `docs/architecture/web.md:33` | These `live_session` hooks are the only access check on a LiveView mount (no LiveView declares its own `on_mount`) |  |
| SPEC-0648 | current | constraint |  | `docs/architecture/web.md:33` | so they must run on every connected mount; `CakeWeb.LiveJoinAuthorizationTest` pins that a join without a URL cannot skip them |  |
| SPEC-0649 | current | behaviour |  | `docs/architecture/web.md:37` | Seven LiveViews. |  |
| SPEC-0650 | current | behaviour |  | `docs/architecture/web.md:37` | A user logs in with a username. |  |
| SPEC-0651 | current | constraint |  | `docs/architecture/web.md:37` | Every user also has an email, and cannot log in until it is confirmed. |  |
| SPEC-0652 | current | behaviour |  | `docs/architecture/web.md:37` | Each page is a `header/1` and a form in a card, at the shell's default width. |  |
| SPEC-0653 | current | non-functional |  | `docs/architecture/web.md:37` | Tokens, sessions and hashing are as `mix phx.gen.auth` generates them. |  |
| SPEC-0654 | current | behaviour |  | `docs/architecture/web.md:41` | `CakeWeb.UserLoginLive` \| `/users/log_in` |  |
| SPEC-0655 | current | constraint |  | `docs/architecture/web.md:41` | The form posts to `CakeWeb.UserSessionController`, which answers a wrong username and a wrong password alike |  |
| SPEC-0656 | current | constraint |  | `docs/architecture/web.md:41` | refuses a user whose email is not confirmed, saying so only when the password is right |  |
| SPEC-0657 | current | behaviour |  | `docs/architecture/web.md:41` | The page links to the confirmation instructions page. |  |
| SPEC-0658 | current | behaviour |  | `docs/architecture/web.md:42` | `CakeWeb.UserRegistrationLive` \| `/users/register` \| A username, an email and a password. |  |
| SPEC-0659 | current | behaviour |  | `docs/architecture/web.md:42` | It sends the confirmation instructions and sends the visitor to the log-in page |  |
| SPEC-0660 | current | constraint |  | `docs/architecture/web.md:42` | it logs nobody in |  |
| SPEC-0661 | current | behaviour |  | `docs/architecture/web.md:42` | A delivery that failed would crash the page with the user already stored: the mail adapter in use cannot fail |  |
| SPEC-0662 | current | behaviour |  | `docs/architecture/web.md:43` | Shows the username, which this page does not change (an admin's action). |  |
| SPEC-0663 | current | behaviour |  | `docs/architecture/web.md:43` | Offers changing the email, confirmed by a link mailed to the new address |  |
| SPEC-0664 | current | behaviour |  | `docs/architecture/web.md:43` | `CakeWeb.UserSettingsLive` \| `/users/settings` |  |
| SPEC-0665 | current | behaviour |  | `docs/architecture/web.md:44` | An email. The answer is the same whether or not it matches a user. |  |
| SPEC-0666 | current | behaviour |  | `docs/architecture/web.md:44` | `CakeWeb.UserForgotPasswordLive` \| `/users/reset_password` |  |
| SPEC-0667 | current | behaviour |  | `docs/architecture/web.md:45` | `CakeWeb.UserResetPasswordLive` \| `/users/reset_password/:token` |  |
| SPEC-0668 | current | behaviour |  | `docs/architecture/web.md:45` | Resetting a password does not confirm the email (#402). |  |
| SPEC-0669 | current | behaviour |  | `docs/architecture/web.md:46` | An email, answered the same whether or not it matches. |  |
| SPEC-0670 | current | behaviour |  | `docs/architecture/web.md:46` | `CakeWeb.UserConfirmationInstructionsLive` \| `/users/confirm` |  |
| SPEC-0671 | current | behaviour |  | `docs/architecture/web.md:47` | `CakeWeb.UserConfirmationLive` \| `/users/confirm/:token` \| The token from the confirmation mail. |  |
| SPEC-0672 | current | behaviour |  | `docs/architecture/web.md:49` | A user who registers is unconfirmed until they follow the mailed link. |  |
| SPEC-0673 | current | behaviour |  | `docs/architecture/web.md:49` | A user made with `Cake.Accounts.create_user/1` (the first admin, a login an admin hands out, the dev seed's) is confirmed from the start and is sent nothing. |  |
| SPEC-0674 | current | behaviour |  | `docs/architecture/web.md:49` | Where mail has nowhere to go, as in a release today, an admin confirms a user by hand |  |
| SPEC-0675 | current | behaviour |  | `docs/architecture/web.md:49` | `Cake.Accounts.set_user_confirmed/3` confirms a user or takes the confirmation back, for an admin or for `:operator` (the command line) |  |
| SPEC-0676 | current | constraint |  | `docs/architecture/web.md:49` | refuses to take a user's own confirmation back from them (`{:error, :own_account}`) |  |
| SPEC-0677 | current | constraint |  | `docs/architecture/web.md:49` | or the last confirmed admin's from anyone (`{:error, :last_confirmed_admin}` |  |
| SPEC-0678 | current | behaviour |  | `docs/architecture/web.md:49` | The gate is at log-in: taking a confirmation back does not end the sessions the user already has (#401). |  |
| SPEC-0679 | current | behaviour |  | `docs/architecture/web.md:49` | The screen for it is the admin panel's. |  |
| SPEC-0680 | current | constraint |  | `docs/architecture/web.md:51` | No page crashes for it, and each answers as it would a moment later. |  |
| SPEC-0681 | current | constraint |  | `docs/architecture/web.md:51` | Log-in answers as for a wrong username or password, so it still says nothing of whether the username existed. |  |
| SPEC-0682 | current | behaviour |  | `docs/architecture/web.md:51` | The reset and confirmation pages answer as for a link they do not accept, and so does the link mailed for an email change. |  |
| SPEC-0683 | current | behaviour |  | `docs/architecture/web.md:51` | The settings page sends the user to the log-in page, told that their session has ended, when the password form is submitted or when the email form is submitted with an email and a current password it accepts |  |
| SPEC-0684 | current | behaviour |  | `docs/architecture/web.md:51` | it calls `CakeWeb.UserAuth.end_live_sessions/1`, so the user's other open pages go with it |  |
| SPEC-0685 | current | behaviour |  | `docs/architecture/web.md:51` | Registration, should the new account be deleted before its confirmation link is stored, says that the account no longer exists and keeps the form up. |  |
| SPEC-0686 | current | constraint |  | `docs/architecture/web.md:51` | The two pages that ask for an email answer as they answer any email |  |
| SPEC-0687 | current | constraint |  | `docs/architecture/web.md:51` | `Cake.Accounts` answers for a user who is gone instead of raising |  |
| SPEC-0688 | current | constraint | V | `docs/architecture/web.md:53` | Nothing closes the self-service pages on a public deployment yet (#367), so all seven are open. |  |
| SPEC-0689 | current | behaviour |  | `docs/architecture/web.md:57` | Every page is rendered inside one shell, `CakeWeb.Layouts.app/1`: a top bar, the page, and the flash messages. |  |
| SPEC-0690 | current | behaviour |  | `docs/architecture/web.md:57` | The top bar shows the product name (a link home for a visitor, to the chat for a signed-in user) |  |
| SPEC-0691 | current | behaviour |  | `docs/architecture/web.md:57` | the pages the user may open, the theme toggle, and an account area |  |
| SPEC-0692 | current | behaviour |  | `docs/architecture/web.md:61` | \| A visitor \| none \| Register, Log in \| |  |
| SPEC-0693 | current | behaviour |  | `docs/architecture/web.md:62` | \| A member \| Chat, Documents, Upload, Search \| a menu under the username: Change password (the settings page), Log out \| |  |
| SPEC-0694 | current | behaviour |  | `docs/architecture/web.md:63` | \| An admin \| Chat, Documents, Upload, Search, Admin \| the same menu \| |  |
| SPEC-0695 | current | behaviour |  | `docs/architecture/web.md:65` | The links come from the user's role as it was when the page was loaded |  |
| SPEC-0696 | current | constraint |  | `docs/architecture/web.md:65` | they are only links: the routes are guarded by `CakeWeb.UserAuth` whatever the bar shows |  |
| SPEC-0697 | current | behaviour |  | `docs/architecture/web.md:65` | why its own entry is then not a link, and how the bar collapses on a narrow screen |  |
| SPEC-0698 | current | behaviour |  | `docs/architecture/web.md:67` | **`CakeWeb.PageController`** serves the home page at `/`. |  |
| SPEC-0699 | current | behaviour |  | `docs/architecture/web.md:67` | A visitor gets the product name, one sentence about it and a log-in button, inside the shell. |  |
| SPEC-0700 | current | behaviour |  | `docs/architecture/web.md:67` | A signed-in user is redirected to `/chat`, with any flash carried along |  |
| SPEC-0701 | current | behaviour |  | `docs/architecture/web.md:67` | log-in itself still lands on `/`, so this is where a user arrives after logging in |  |
| SPEC-0702 | current | behaviour |  | `docs/architecture/web.md:69` | one page for every status, with the status code, its standard message and a link home |  |
| SPEC-0703 | current | behaviour |  | `docs/architecture/web.md:69` | The endpoint renders it inside the root layout (`render_errors` in `config/config.exs`), so it is styled and themed, and outside the shell |  |
| SPEC-0704 | current | behaviour |  | `docs/architecture/web.md:69` | In development Phoenix's debug page is shown instead. |  |
| SPEC-0705 | current | behaviour |  | `docs/architecture/web.md:69` | JSON errors are `CakeWeb.ErrorJSON`'s. |  |
| SPEC-0706 | current | non-functional |  | `docs/architecture/web.md:73` | The web layer's kit is the one `mix phx.new` generates on Phoenix 1.8: Tailwind v4 with daisyUI 5, built without Node. |  |
| SPEC-0707 | current | non-functional |  | `docs/architecture/web.md:73` | `docs/ui-reference/` holds reference screenshots of the home page, the shell and the search screen in each state, in both themes and at two widths (the member's open menu at phone width only) |  |
| SPEC-0708 | current | behaviour |  | `docs/architecture/web.md:75` | `flash/1`, `button/1`, `input/1`, `header/1`, `table/1`, `list/1` and `icon/1`, the `show/2` and `hide/2` JS commands, and `translate_error/1` and `translate_errors/2` |  |
| SPEC-0709 | current | behaviour |  | `docs/architecture/web.md:75` | `use CakeWeb, :html` and `:live_view` import it. |  |
| SPEC-0710 | current | behaviour |  | `docs/architecture/web.md:75` | Cake adds four components to it: the three state components that every screen uses for the same three situations (`empty_state/1`, `working/1` and `notice/1`), and `status_badge/1` for an ingestion status |  |
| SPEC-0711 | current | behaviour |  | `docs/architecture/web.md:75` | a `table/1` `:col` may carry a `class`, `header/1` takes one, and `flash/1` sits in the bottom corner (`toast-bottom`) |  |
| SPEC-0712 | current | behaviour |  | `docs/architecture/web.md:77` | `root.html.heex`, the HTML skeleton every page is rendered into, which sets the theme before first paint |  |
| SPEC-0713 | current | behaviour |  | `docs/architecture/web.md:77` | the page title ("<page> · Cake" for a page that assigns `page_title`, "Cake" for one that assigns none) |  |
| SPEC-0714 | current | behaviour |  | `docs/architecture/web.md:77` | `flash_group/1`, which renders the flash messages and the two connection-lost notices as daisyUI toasts |  |
| SPEC-0715 | current | behaviour |  | `docs/architecture/web.md:77` | `theme_toggle/1`, the top bar's system / light / dark switch |  |
| SPEC-0716 | current | constraint |  | `docs/architecture/web.md:77` | Each LiveView and the home page call `app/1` from their own template |  |
| SPEC-0717 | current | constraint |  | `docs/architecture/web.md:77` | `use CakeWeb, :live_view` names no layout |  |
| SPEC-0718 | current | non-functional |  | `docs/architecture/web.md:79` | `assets/css/app.css` is the stylesheet's entry point and the whole Tailwind configuration, the two themes (`light` and `dark`) included. |  |
| SPEC-0719 | current | behaviour |  | `docs/architecture/web.md:79` | `assets/js/app.js` connects the LiveSocket and the topbar, and hands the LiveSocket the hooks, each a file beside it |  |
| SPEC-0720 | current | constraint |  | `docs/architecture/web.md:79` | (`follow_newest.js`, the chat's, is the only one) |  |
| SPEC-0721 | current | non-functional |  | `docs/architecture/web.md:79` | `mix assets.build` writes `priv/static/assets/css/app.css` and `priv/static/assets/js/app.js`, and `mix assets.deploy` minifies and digests them. |  |
| SPEC-0722 | current | constraint |  | `docs/architecture/web.md:79` | Neither needs Node. |  |
| SPEC-0723 | current | behaviour |  | `docs/architecture/web.md:83` | A user is a `:member` or an `:admin` (`Cake.Accounts.User`'s `role`). |  |
| SPEC-0724 | current | constraint |  | `docs/architecture/web.md:83` | Registration always makes a member, whatever the request carries. |  |
| SPEC-0725 | current | constraint |  | `docs/architecture/web.md:83` | There is always at least one admin |  |
| SPEC-0726 | current | constraint |  | `docs/architecture/web.md:83` | `Cake.Accounts.update_user_role/2`, `Cake.Accounts.update_user/2` (the admin panel's, which changes the username, the email and the role together) and `Cake.Accounts.delete_user/1` refuse to demote or delete the last one with `{:error, :last_admin}` |  |
| SPEC-0727 | current | constraint |  | `docs/architecture/web.md:83` | They go by the role in the database and are decided one at a time, under one advisory lock |  |
| SPEC-0728 | current | constraint |  | `docs/architecture/web.md:85` | An admin who is not confirmed cannot log in, so there is also always a confirmed admin, once there is one. |  |
| SPEC-0729 | current | constraint |  | `docs/architecture/web.md:85` | A demotion or deletion by those three functions, or a confirmation taken back by `Cake.Accounts.set_user_confirmed/3`, that would leave no confirmed admin is refused with `{:error, :last_confirmed_admin}`. |  |
| SPEC-0730 | current | constraint |  | `docs/architecture/web.md:85` | `set_user_confirmed/3` refuses it whoever asks, the command line (`:operator`) included. |  |
| SPEC-0731 | current | constraint |  | `docs/architecture/web.md:85` | It is decided under the same lock, and each of the four also locks the row of the user it is about |  |
| SPEC-0732 | current | behaviour |  | `docs/architecture/web.md:85` | Taking away the only admin there is stays `{:error, :last_admin}` |  |
| SPEC-0733 | current | behaviour |  | `docs/architecture/web.md:85` | an admin who is not confirmed is not what the rule keeps: they can be demoted or deleted while any other admin remains |  |
| SPEC-0734 | current | behaviour |  | `docs/architecture/web.md:85` | The panel shows the refusal where it was asked for: an error on the role in the edit form, a notice on the list and on the login's page. |  |
| SPEC-0735 | current | constraint |  | `docs/architecture/web.md:85` | `Cake.Accounts` never refuses a confirmation (the panel refuses an admin their own) and does not take the advisory lock for one |  |
| SPEC-0736 | current | non-functional |  | `docs/architecture/web.md:85` | confirming from the command line is the way back in if no admin is confirmed anyway |  |
| SPEC-0737 | current | behaviour |  | `docs/architecture/web.md:87` | an admin uses the panel's "New login" (`/admin/users/new`) |  |
| SPEC-0738 | current | constraint |  | `docs/architecture/web.md:87` | No screen can create the first admin, because every admin screen needs an admin |  |
| SPEC-0739 | current | non-functional |  | `docs/architecture/web.md:87` | it is created by calling `Cake.Accounts.create_user/1`, with the password kept off the command line |  |
| SPEC-0740 | current | behaviour |  | `docs/architecture/web.md:89` | The dev seed (`priv/repo/seeds.exs`) creates a dev login, `admin`, as a confirmed admin |  |
| SPEC-0741 | current | behaviour |  | `docs/architecture/web.md:89` | makes it one on a database that was seeded before roles or confirmation existed |  |
| SPEC-0742 | current | non-functional |  | `docs/architecture/web.md:89` | Its password is in the repository, and the dev image's `entrypoint.sh` runs the seed on every boot |  |
| SPEC-0743 | current | constraint |  | `docs/architecture/web.md:89` | so that image must never serve anyone but a developer |  |
| SPEC-0744 | current | non-functional |  | `docs/architecture/deployment.md:5` | There are two images, and they are not variants of each other. |  |
| SPEC-0745 | current | non-functional |  | `docs/architecture/deployment.md:5` | **`Dockerfile` is the dev image**: `MIX_ENV=dev`, started through `entrypoint.sh` |  |
| SPEC-0746 | current | non-functional |  | `docs/architecture/deployment.md:5` | waits for OpenSearch to report yellow or green (polling every 5 s, with no timeout) |  |
| SPEC-0747 | current | non-functional |  | `docs/architecture/deployment.md:5` | runs `mix deps.get`, recompiles the app and the NIF, creates the database if it is missing and migrates it, runs the seed and starts `mix phx.server` |  |
| SPEC-0748 | current | non-functional |  | `docs/architecture/deployment.md:5` | It is what `docker-compose.yml` builds, and the `compose-smoke` gate covers it |  |
| SPEC-0749 | current | non-functional |  | `docs/architecture/deployment.md:5` | **`Dockerfile.release` is the release image**, the one that is deployed |  |
| SPEC-0750 | current | non-functional |  | `docs/architecture/deployment.md:5` | a `mix release` built in a builder stage that has Rust for the `parsebooks` crate and builds the assets with `mix assets.deploy`, copied into a runner stage with no Mix, no compiler and no Rust, running as `nobody`. |  |
| SPEC-0751 | current | non-functional |  | `docs/architecture/deployment.md:5` | Its build context is filtered by `Dockerfile.release.dockerignore`, which BuildKit prefers over `.dockerignore` when building that file |  |
| SPEC-0752 | current | non-functional |  | `docs/architecture/deployment.md:5` | `.dockerignore` stays the dev image's, which needs `test/` in its context |  |
| SPEC-0753 | current | non-functional |  | `docs/architecture/deployment.md:7` | `server` (starts the app with `PHX_SERVER=true`) |  |
| SPEC-0754 | current | non-functional |  | `docs/architecture/deployment.md:7` | the first two are overlays in `rel/overlays/bin/`, each with a `.bat` twin beside it |  |
| SPEC-0755 | current | non-functional |  | `docs/architecture/deployment.md:7` | `migrate` (runs `Cake.Release.migrate/0`, which applies every pending migration without starting the app) |  |
| SPEC-0756 | current | non-functional |  | `docs/architecture/deployment.md:7` | `Cake.Release.rollback/2` is reached through `cake eval`. |  |
| SPEC-0757 | current | constraint |  | `docs/architecture/deployment.md:7` | `server`, `migrate` and `cake eval` evaluate `config/runtime.exs` first, whose prod block raises unless `DATABASE_URL`, `SECRET_KEY_BASE`, `OPENAI_KEY` and `BOOK_STORAGE_S3_BUCKET` are set |  |
| SPEC-0758 | current | non-functional |  | `docs/architecture/deployment.md:7` | `cake rpc` and `cake remote` attach to the node that is already running and evaluate no configuration of their own. |  |
| SPEC-0759 | current | constraint |  | `docs/architecture/deployment.md:7` | The release never runs `priv/repo/seeds.exs`: there is no entry point for it, and the image does not contain the file. |  |
| SPEC-0760 | current | constraint |  | `docs/architecture/deployment.md:7` | `priv/native` is kept out of the build context and removed in the builder stage before `mix compile` builds the only `parsebooks.so` the release carries. |  |
| SPEC-0761 | current | non-functional |  | `docs/architecture/deployment.md:9` | The `release-image` gate covers this image (`ci/release_smoke.sh`, on every pull request). |  |
| SPEC-0762 | current | non-functional |  | `docs/architecture/deployment.md:9` | `bin/cake eval` extracts a fixture PDF through `Cake.ParseBooks.extract_pdf/1` (the fixture is mounted, since the image carries no `test/`), so the NIF compiled in the builder stage loads in the runner stage |  |
| SPEC-0763 | current | non-functional |  | `docs/architecture/deployment.md:9` | `bin/migrate` applies every migration under `priv/repo/migrations` to an empty Postgres |  |
| SPEC-0764 | current | non-functional |  | `docs/architecture/deployment.md:9` | a marker file the script plants in the host's `priv/native` before building does not reach the release, whose `priv/native` holds `parsebooks.so` and nothing else |  |
| SPEC-0765 | current | non-functional |  | `docs/architecture/deployment.md:9` | and no `seeds.exs` is in the release. It does not boot the app. |  |
| SPEC-0766 | current | non-functional | X | `docs/architecture/deployment.md:9` | The release cannot boot in prod yet, because of the search node: its address is the one `config/config.exs` sets at build time (`http://opensearch:9200`), and neither `config/prod.exs` nor `config/runtime.exs` has anything for it (#362). |  |
| SPEC-0767 | current | non-functional |  | `docs/architecture/deployment.md:9` | `config/runtime.exs` reads the object store's bucket, tenant and region and the web endpoint's host, port and secret from the environment. |  |
| SPEC-0768 | current | behaviour |  | `docs/runbooks/first-admin.md:7` | An admin opens Admin, then "Manage logins", then "New login" (`/admin/users/new`), types a username, the person's email and a password, picks a role |  |
| SPEC-0769 | current | behaviour |  | `docs/runbooks/first-admin.md:7` | The login works at once |  |
| SPEC-0770 | current | behaviour |  | `docs/runbooks/first-admin.md:7` | use "Set password", which also logs that person out everywhere. |  |
| SPEC-0771 | current | constraint |  | `docs/runbooks/first-admin.md:11` | No screen can create the first admin, because every admin screen needs an admin. |  |
| SPEC-0772 | current | constraint |  | `docs/runbooks/first-admin.md:11` | It is created by calling `Cake.Accounts.create_user/1` with a username, an email, a password and a role. All four are required. |  |
| SPEC-0773 | current | non-functional |  | `docs/runbooks/first-admin.md:20` | In a release the call goes through `bin/cake rpc`, which evaluates the expression on the running node. |  |
| SPEC-0774 | current | non-functional |  | `docs/runbooks/first-admin.md:20` | That node does not have the environment of the shell that ran `rpc`, so the password comes from standard input, which `rpc` does pass through: |  |
| SPEC-0775 | current | behaviour |  | `docs/runbooks/first-admin.md:30` | Only the line's newline is removed (`String.trim_trailing/2`), so a password that begins or ends with a space is the one stored. |  |
| SPEC-0776 | current | non-functional |  | `docs/runbooks/first-admin.md:31` | The `rpc` command then exits non-zero, so a script stops there, and the running node is unaffected. |  |
| SPEC-0777 | current | constraint |  | `docs/runbooks/first-admin.md:35` | An admin who is not confirmed cannot log in |  |
| SPEC-0778 | current | constraint |  | `docs/runbooks/first-admin.md:35` | `Cake.Accounts` refuses to take away the last confirmed admin |  |
| SPEC-0779 | current | constraint |  | `docs/runbooks/first-admin.md:35` | `Cake.Accounts` never refuses a confirmation. |  |
| SPEC-0780 | current | behaviour |  | `docs/runbooks/first-admin.md:38` | {:ok, user} = Cake.Accounts.set_user_confirmed(:operator, user, true) |  |
| SPEC-0781 | current | behaviour |  | `docs/runbooks/first-admin.md:47` | An email no user has raises, so the command exits non-zero and changes nothing. |  |
| SPEC-0782 | current | behaviour |  | `docs/runbooks/first-admin.md:47` | make them an admin the same way, with `Cake.Accounts.update_user_role(user, :admin)`. |  |
| SPEC-0783 | current | non-functional |  | `docs/demo-script.md:3` | thirteen steps, in a real browser, against a real search node and the real provider, at desktop and phone width and in both themes |  |
| SPEC-0784 | current | non-functional | V | `docs/demo-script.md:5` | a short PDF ingests in a few seconds, a long one in minutes |  |
| SPEC-0785 | current | non-functional | V | `docs/demo-script.md:5` | each answer (a few seconds) |  |
| SPEC-0786 | current | constraint |  | `docs/demo-script.md:10` | No screen creates one |  |
| SPEC-0787 | current | behaviour |  | `docs/demo-script.md:10` | A dev database has one already if the seed has been run on it (`mix ecto.setup` runs it, and so does the dev container on every boot) |  |
| SPEC-0788 | current | behaviour |  | `docs/demo-script.md:12` | The top bar's toggle switches between following the system, light and dark. |  |
| SPEC-0789 | current | behaviour |  | `docs/demo-script.md:12` | it is remembered per browser |  |
| SPEC-0790 | current | behaviour |  | `docs/demo-script.md:18` | The product name, one sentence and a log-in button. Nobody is logged in, so the top bar offers only Register and Log in. |  |
| SPEC-0791 | current | behaviour |  | `docs/demo-script.md:19` | leave the role at Member |  |
| SPEC-0792 | current | behaviour |  | `docs/demo-script.md:19` | Log-in lands on the chat. |  |
| SPEC-0793 | current | behaviour |  | `docs/demo-script.md:19` | The new login is in the list at once, marked Confirmed |  |
| SPEC-0794 | current | behaviour |  | `docs/demo-script.md:19` | nothing is mailed to the address |  |
| SPEC-0795 | current | behaviour |  | `docs/demo-script.md:20` | The member's top bar has Chat, Documents, Upload and Search, and no Admin. |  |
| SPEC-0796 | current | constraint |  | `docs/demo-script.md:21` | The member is sent back to the chat and told they are not authorized. |  |
| SPEC-0797 | current | behaviour |  | `docs/demo-script.md:22` | press **Upload and ingest** |  |
| SPEC-0798 | current | behaviour |  | `docs/demo-script.md:22` | The queue shows the file, its size and its progress. |  |
| SPEC-0799 | current | behaviour |  | `docs/demo-script.md:22` | While it ingests the page says to keep the tab open. |  |
| SPEC-0800 | current | behaviour |  | `docs/demo-script.md:22` | It ends in "Ingestion complete" with the number of sections indexed. |  |
| SPEC-0801 | current | behaviour |  | `docs/demo-script.md:22` | On a phone there is nothing to drag: the drop zone is a **Choose files** button. |  |
| SPEC-0802 | current | behaviour |  | `docs/demo-script.md:23` | Follow **See the documents** |  |
| SPEC-0803 | current | behaviour |  | `docs/demo-script.md:23` | The list has the title, the page count, a Completed badge, the upload time and a download link. |  |
| SPEC-0804 | current | behaviour |  | `docs/demo-script.md:23` | The document's page adds the word count and the number of chunks. |  |
| SPEC-0805 | current | behaviour |  | `docs/demo-script.md:24` | The answer carries `[1]`-style markers, and the chips under it carry the same numbers, each with its title and page. |  |
| SPEC-0806 | current | behaviour |  | `docs/demo-script.md:24` | Hover a source chip under the answer (on a phone, tap it). |  |
| SPEC-0807 | current | behaviour |  | `docs/demo-script.md:24` | The chip's label opens a preview of the passage |  |
| SPEC-0808 | current | behaviour |  | `docs/demo-script.md:24` | its arrow downloads the file that was uploaded, byte for byte |  |
| SPEC-0809 | current | behaviour |  | `docs/demo-script.md:24` | A warning notice under an answer, "Check this answer", says what went wrong with it. |  |
| SPEC-0810 | current | behaviour |  | `docs/demo-script.md:24` | the answer held a bracketed reference that matched no retrieved passage: it has been removed from the text, and the notice says how many there were |  |
| SPEC-0811 | current | behaviour |  | `docs/demo-script.md:24` | A bracketed number that was never meant as a citation is counted too. |  |
| SPEC-0812 | current | behaviour |  | `docs/demo-script.md:25` | It is answered in context, and cites again. |  |
| SPEC-0813 | current | behaviour |  | `docs/demo-script.md:26` | Switch on **Manual selection** and ask the first question again. Tick the document and press **Use selected**. |  |
| SPEC-0814 | current | behaviour |  | `docs/demo-script.md:26` | Before anything is written, the documents the search found are shown as cards, each with its pages and a preview. |  |
| SPEC-0815 | current | constraint |  | `docs/demo-script.md:26` | The answer uses only what was ticked. |  |
| SPEC-0816 | current | behaviour |  | `docs/demo-script.md:27` | The document comes back as a card with a chip per matching page; a chip shows the start of its passage. |  |
| SPEC-0817 | current | constraint |  | `docs/demo-script.md:27` | This is the retrieval on its own, with no answer written. |  |
| SPEC-0818 | current | behaviour |  | `docs/demo-script.md:28` | The member stays logged in. The old password no longer works; the new one does. |  |
| SPEC-0819 | current | behaviour |  | `docs/demo-script.md:29` | The member's open page goes to the log-in page by itself, saying the session has ended. |  |
| SPEC-0820 | current | behaviour |  | `docs/demo-script.md:29` | Only the password the admin set works now. |  |
| SPEC-0821 | current | behaviour |  | `docs/demo-script.md:30` | The row goes. |  |
| SPEC-0822 | current | behaviour |  | `docs/demo-script.md:30` | A page the member had open is logged out the same way, and the login is refused. |  |
| SPEC-0823 | current | constraint |  | `docs/demo-script.md:38` | The chat is not saved anywhere. |  |
| SPEC-0824 | current | behaviour |  | `docs/demo-script.md:38` | Reloading the page, or leaving it and coming back, gives an empty chat. |  |
| SPEC-0825 | current | behaviour |  | `docs/demo-script.md:39` | The passages found for the first question are the ones every ordinary follow-up is answered from. |  |
| SPEC-0826 | current | behaviour |  | `docs/demo-script.md:39` | a second question about something else is answered from the wrong passages, or not at all |  |
| SPEC-0827 | current | behaviour |  | `docs/demo-script.md:39` | a manual-selection question always searches afresh, and the follow-ups after it use what it found |  |
| SPEC-0828 | current | behaviour |  | `docs/demo-script.md:40` | Ingestion runs for as long as the upload page is open. Closing the tab or navigating away stops it. |  |
| SPEC-0829 | current | behaviour | X | `docs/demo-script.md:40` | There is no progress bar: the page says it is working until it is done. |  |
| SPEC-0830 | current | behaviour |  | `docs/demo-script.md:41` | The search index takes in new passages every 30 seconds |  |
| SPEC-0831 | current | behaviour |  | `docs/demo-script.md:41` | a question asked sooner than that after the upload page says "Ingestion complete" can find nothing, and the follow-ups in that conversation then find nothing either |  |
| SPEC-0832 | current | behaviour |  | `docs/demo-script.md:41` | The upload page's own link to the chat leads straight into this. |  |
| SPEC-0833 | current | behaviour |  | `docs/demo-script.md:42` | It uploads, and it is listed as Completed, but nothing in it can be found. |  |
| SPEC-0834 | current | behaviour |  | `docs/demo-script.md:43` | The upload's figures count sections, not files. |  |
| SPEC-0835 | current | constraint |  | `docs/demo-script.md:44` | Uploading a file that is already in the library reports nothing indexed and nothing failed. |  |
| SPEC-0836 | current | behaviour |  | `docs/demo-script.md:45` | A list or a heading in an answer is shown as the model typed it, not formatted. |  |
| SPEC-0837 | current | behaviour |  | `docs/demo-script.md:46` | The title is whatever the PDF says its title is, which is sometimes a file name or nothing ("Untitled"). |  |
| SPEC-0838 | current | constraint |  | `docs/demo-script.md:47` | Every login sees and searches every uploaded document, and nothing can be deleted from the screens. |  |
| SPEC-0839 | current | constraint |  | `docs/demo-script.md:48` | The browser tab has no icon. |  |
| SPEC-0840 | current | non-functional |  | `docs/ui-reference/README.md:5` | Each state is captured four times, as `<state>-<width>-<theme>.png` |  |
| SPEC-0841 | current | non-functional |  | `docs/ui-reference/README.md:7` | `desktop` (1280 × 800) or `phone` (390 × 844), at twice the pixel density |  |
| SPEC-0842 | current | constraint |  | `docs/ui-reference/README.md:7` | nothing scrolls sideways at 360px |  |
| SPEC-0843 | current | behaviour |  | `docs/ui-reference/README.md:8` | `light` (daisyUI's Fantasy) or `dark` (its Dracula) |  |
| SPEC-0844 | current | behaviour |  | `docs/ui-reference/README.md:12` | The home page for a visitor: the product name, one sentence, the log-in button. |  |
| SPEC-0845 | current | behaviour |  | `docs/ui-reference/README.md:13` | The app shell for a member, on the search screen before any search: the top bar's links, the theme toggle, the user menu, a `header/1` and a form with its one primary button. |  |
| SPEC-0846 | current | behaviour |  | `docs/ui-reference/README.md:14` | Phone width only: the menu the top bar's links collapse into, open. |  |
| SPEC-0847 | current | behaviour |  | `docs/ui-reference/README.md:15` | The app shell for an admin, on the admin landing page: the same, with the Admin link, marked as the current page. |  |
| SPEC-0848 | current | behaviour |  | `docs/ui-reference/README.md:16` | `working/1`: a search in flight. |  |
| SPEC-0849 | current | behaviour |  | `docs/ui-reference/README.md:17` | `empty_state/1`: a search that finished and found nothing. |  |
| SPEC-0850 | current | behaviour |  | `docs/ui-reference/README.md:18` | `notice/1` of kind `:error`: a search that failed. |  |
| SPEC-0851 | current | behaviour |  | `docs/ui-reference/README.md:19` | Content results as cards, with page chips. |  |
| SPEC-0852 | current | non-functional |  | `docs/ui-reference/README.md:23` | In a real browser (headless Chromium, driven by Playwright) against the dev server |  |
| SPEC-0853 | current | non-functional |  | `docs/ui-reference/README.md:25` | Nothing in the pictures comes from a real document or a real provider. |  |
| SPEC-0854 | current | non-functional |  | `.claude/rules/compose-smoke.md:12` | `ci/compose_smoke.sh`, which gates the dev image |  |
| SPEC-0855 | current | non-functional |  | `.claude/rules/compose-smoke.md:12` | `ci/release_smoke.sh`, the `release-image` job's script, which gates the release image (`Dockerfile.release`) |  |
| SPEC-0856 | current | non-functional |  | `.claude/rules/compose-smoke.md:14` | The `compose-smoke` job in `quality.yml` runs `ci/compose_smoke.sh` on every PR. |  |
| SPEC-0857 | current | non-functional |  | `.claude/rules/compose-smoke.md:14` | `Cake.Application`'s supervision order runs there too (`server: false` in test only keeps the endpoint from listening) |  |
| SPEC-0858 | current | non-functional |  | `.claude/rules/compose-smoke.md:14` | nothing in them boots through `entrypoint.sh` or asserts that `Cake.Search.Deployment`'s boot-time collection creation happened |  |
| SPEC-0859 | current | non-functional |  | `.claude/rules/compose-smoke.md:14` | The script builds the image from the `Dockerfile`, starts `db` and `opensearch`, waits on their health checks with a bounded timeout |  |
| SPEC-0860 | current | behaviour |  | `.claude/rules/compose-smoke.md:14` | (the entrypoint waits for OpenSearch itself but not for Postgres) |  |
| SPEC-0861 | current | non-functional |  | `.claude/rules/compose-smoke.md:14` | HTTP 200 from the app through the published port |  |
| SPEC-0862 | current | behaviour |  | `.claude/rules/compose-smoke.md:14` | both collections (`chunks_of_books`, `docs`) exist in OpenSearch, proving the `Cake.Search.CollectionSetup` child ran |  |
| SPEC-0863 | current | non-functional |  | `.claude/rules/compose-smoke.md:14` | the retry itself is pinned by unit tests, not here |  |
| SPEC-0864 | current | behaviour |  | `.claude/rules/compose-smoke.md:14` | every migration under `priv/repo/migrations` is in `schema_migrations` |  |
| SPEC-0865 | current | non-functional |  | `.claude/rules/compose-smoke.md:14` | a one-shot `mix cake.nif.check test/support/fixtures/pdfs/multi_page.pdf` inside the app container extracts the fixture through `Cake.ParseBooks.extract_pdf/1`, proving the recompile produced a loadable Linux `.so` |  |
| SPEC-0866 | current | non-functional |  | `.claude/rules/compose-smoke.md:14` | the script first overwrites `priv/native/parsebooks.so` with a stale file in the created, not yet started, app container |  |
| SPEC-0867 | current | non-functional |  | `.claude/rules/compose-smoke.md:14` | It tears the stack down with `docker compose down -v` on every exit path, printing the container logs first on failure. |  |
| SPEC-0868 | current | non-functional |  | `.claude/rules/compose-smoke.md:14` | `docker-compose.yml` unchanged, layered with `docker-compose.ci.yml` |  |
| SPEC-0869 | current | non-functional |  | `.claude/rules/compose-smoke.md:14` | no dev bind mount, so the image runs as built |  |
| SPEC-0870 | current | non-functional |  | `.claude/rules/compose-smoke.md:14` | no `db`/`opensearch` host ports, both are queried through `docker compose exec` |  |
| SPEC-0871 | current | non-functional |  | `.claude/rules/compose-smoke.md:14` | OpenSearch pinned to the release the `integration` job pins |  |
| SPEC-0872 | current | non-functional |  | `.claude/rules/compose-smoke.md:14` | interpolated from `.env.ci` (checked in and secret-free |  |
| SPEC-0873 | current | non-functional |  | `.claude/rules/compose-smoke.md:14` | the trust-authenticated `CAKE_PG*` role |  |
| SPEC-0874 | current | non-functional |  | `.claude/rules/compose-smoke.md:14` | an `OPENSEARCH_INITIAL_ADMIN_PASSWORD` that only has to pass the image's strength check because the security plugin is disabled |  |
| SPEC-0875 | current | non-functional |  | `.claude/rules/compose-smoke.md:14` | a placeholder `OPENAI_KEY` — the app boots without a real one, and this is the proof |  |
| SPEC-0876 | current | non-functional |  | `.claude/rules/compose-smoke.md:14` | (both publish the app on 4000) |  |
| SPEC-0877 | current | non-functional |  | `.claude/rules/compose-smoke.md:18` | SMOKE_KEEP=1 ci/compose_smoke.sh |  |
| SPEC-0878 | current | constraint |  | `.claude/rules/compose-smoke.md:21` | It runs under its own compose project (`cake-smoke`), so its `down -v` never touches the dev stack's volumes. |  |
| SPEC-0879 | current | non-functional |  | `.claude/rules/front-end.md:16` | The kit is `mix phx.new` output |  |
| SPEC-0880 | current | constraint |  | `.claude/rules/front-end.md:18` | No hard-coded palette colours. |  |
| SPEC-0881 | current | constraint |  | `.claude/rules/front-end.md:19` | `mix assets.build` and `mix assets.deploy` run the standalone Tailwind and esbuild binaries and nothing else: no `package.json`, no `node_modules`, no npm package. |  |
| SPEC-0882 | current | constraint |  | `.claude/rules/front-end.md:19` | A JavaScript library is vendored as a file under `assets/vendor/` |  |
| SPEC-0883 | current | constraint |  | `.claude/rules/front-end.md:20` | A LiveView's `render/1` wraps its content in `<Layouts.app flash={@flash} current_user={@current_user}>`, and so does a controller template (`page_html/home.html.heex`). |  |
| SPEC-0884 | current | constraint |  | `.claude/rules/front-end.md:20` | `current_user` is a required attribute, so one that forgets the user does not compile |  |
| SPEC-0885 | current | constraint |  | `.claude/rules/front-end.md:20` | `CakeWeb.ErrorHTML` renders inside the root layout and outside the shell |  |
| SPEC-0886 | current | constraint |  | `.claude/rules/front-end.md:21` | **Every LiveView sets `page_title`.** |  |
| SPEC-0887 | current | behaviour |  | `.claude/rules/front-end.md:21` | it adds the suffix only when the first page it rendered had a title |  |
| SPEC-0888 | current | non-functional |  | `.claude/rules/front-end.md:21` | `CakeWeb.ShellTest` lists every page with its title |  |
| SPEC-0889 | current | constraint |  | `.claude/rules/front-end.md:22` | **A page the top bar links to passes `current_page`** |  |
| SPEC-0890 | current | behaviour |  | `.claude/rules/front-end.md:22` | Without it the entry is a link to the page being shown, and following it remounts the LiveView and discards its state. |  |
| SPEC-0891 | current | non-functional |  | `.claude/rules/front-end.md:22` | `CakeWeb.ShellTest` checks each such page marks itself. |  |
| SPEC-0892 | current | constraint |  | `.claude/rules/front-end.md:23` | A new page goes in the shell's links in one place**, `nav_links/1` in `layouts.ex` |  |
| SPEC-0893 | current | non-functional |  | `.claude/rules/front-end.md:23` | `CakeWeb.LayoutsTest`, `LayoutsPropertyTest` and `ShellTest`, which pin who sees which link |  |
| SPEC-0894 | current | behaviour |  | `.claude/rules/front-end.md:23` | The links are rendered twice (`#main-nav` for wide screens, `#mobile-nav` for the menu they collapse into), so a link has no `id` |  |
| SPEC-0895 | current | constraint |  | `.claude/rules/front-end.md:24` | **A form is `<.form>` with `<.input>`.** |  |
| SPEC-0896 | current | constraint |  | `.claude/rules/front-end.md:24` | The chat was the last, and the module is gone |  |
| SPEC-0897 | current | non-functional |  | `.claude/rules/front-end.md:25` | **LiveView is 1.0.** |  |
| SPEC-0898 | current | constraint |  | `.claude/rules/front-end.md:25` | What needs the newer one is left out: colocated hooks (the `phoenix-colocated/cake` import in `app.js`), colocated CSS (its import and `@source` in `app.css`) and the `:phoenix_live_view` compiler in `mix.exs`. |  |
| SPEC-0899 | current | constraint |  | `.claude/rules/front-end.md:25` | A hook goes in `assets/js/` and is passed to `LiveSocket` by hand. |  |
| SPEC-0900 | planned | non-functional |  | `.claude/rules/front-end.md:25` | Bring the three back together when LiveView is bumped. |  |
| SPEC-0901 | current | behaviour |  | `.claude/rules/front-end.md:31` | Content goes straight into `Layouts.app`, which renders it into one column. |  |
| SPEC-0902 | current | constraint |  | `.claude/rules/front-end.md:31` | a table of records or the chat asks for `width={:wide}` |  |
| SPEC-0903 | current | constraint |  | `.claude/rules/front-end.md:31` | A screen does not set a width of its own. |  |
| SPEC-0904 | current | constraint |  | `.claude/rules/front-end.md:32` | One `<.header>` per screen, first in the page. |  |
| SPEC-0905 | current | constraint |  | `.claude/rules/front-end.md:33` | Headings, buttons and labels are in sentence case |  |
| SPEC-0906 | current | constraint |  | `.claude/rules/front-end.md:34` | One primary button per view (`<.button variant="primary">`), for its main action. |  |
| SPEC-0907 | current | constraint |  | `.claude/rules/front-end.md:34` | A destructive action is `btn btn-error`, behind a confirmation (`data-confirm`). |  |
| SPEC-0908 | current | constraint |  | `.claude/rules/front-end.md:35` | Tabular records (documents, users) are a `<.table>`; one record's fields are a `<.list>`. |  |
| SPEC-0909 | current | constraint |  | `.claude/rules/front-end.md:35` | rather than letting the table scroll sideways |  |
| SPEC-0910 | current | constraint |  | `.claude/rules/front-end.md:35` | Content results (search hits, candidate documents) are cards |  |
| SPEC-0911 | current | constraint |  | `.claude/rules/front-end.md:36` | Nothing to show yet is `<.empty_state>`; work under way is `<.working>` |  |
| SPEC-0912 | current | constraint |  | `.claude/rules/front-end.md:36` | a message that is part of the page is `<.notice>` with its `kind` (`:info`, `:success`, `:warning`, `:error`) |  |
| SPEC-0913 | current | constraint |  | `.claude/rules/front-end.md:36` | Never a one-off spinner, alert or "nothing here" line. |  |
| SPEC-0914 | current | constraint |  | `.claude/rules/front-end.md:36` | `<.flash>` stays the dismissible message after an action. |  |
| SPEC-0915 | current | non-functional |  | `.claude/rules/front-end.md:36` | passes `role="note"` so it is not spoken ahead of it (the chat's warning under an answer) |  |
| SPEC-0916 | current | non-functional |  | `.claude/rules/front-end.md:37` | A preview that opens on hover also opens from the keyboard and by tap |  |
| SPEC-0917 | current | non-functional |  | `.claude/rules/front-end.md:37` | a daisyUI `tooltip` around a focusable element (`tabindex="0"`) that the preview describes (`aria-describedby`, `role="tooltip"`) |  |
| SPEC-0918 | current | behaviour |  | `.claude/rules/front-end.md:37` | the row of chips is the positioned ancestor (`relative`) and each tooltip is `static` |  |
| SPEC-0919 | current | behaviour |  | `.claude/rules/front-end.md:37` | add `bottom-auto -mt-2 -translate-y-full`, which opens it just above its own chip's line |  |
| SPEC-0920 | current | constraint |  | `.claude/rules/front-end.md:38` | `badge-success` for done, `badge-warning` for under way, `badge-error` for failed, `badge-ghost` for not started |  |
| SPEC-0921 | current | behaviour |  | `.claude/rules/front-end.md:38` | An ingestion status is `<.status_badge status={...}>`, which carries those colours. |  |
| SPEC-0922 | current | constraint |  | `.claude/rules/front-end.md:39` | Heroicons outline through `<.icon>`, `size-5` inline with text and `size-10` in an empty state. |  |
| SPEC-0923 | current | constraint |  | `.claude/rules/front-end.md:40` | **Secondary text** is `text-base-content/70` |  |
| SPEC-0924 | current | constraint |  | `.claude/rules/front-end.md:41` | Nothing scrolls sideways at 360px, and the primary action stays reachable. |  |
| SPEC-0925 | current | constraint |  | `.claude/rules/front-end.md:41` | where a page shows it back, it has to wrap (`wrap-anywhere`), as `empty_state/1` does |  |
| SPEC-0926 | current | constraint |  | `.claude/rules/front-end.md:43` | A component a second screen will also need goes into `CakeWeb.CoreComponents` once, with a `@doc`, a `@spec` and a test in `CakeWeb.CoreComponentsTest` |  |
| SPEC-0927 | current | constraint |  | `.claude/rules/front-end.md:43` | A screen does not keep a private copy. |  |
| SPEC-0928 | current | behaviour |  | `.claude/rules/front-end.md:47` | The 1.8 `button/1` uses its own `btn btn-primary btn-soft` only when the caller passes no `class`. |  |
| SPEC-0929 | current | non-functional |  | `.claude/rules/front-end.md:48` | The LiveView tests assert on text and structure, so a page that has lost its styling passes them. |  |
| SPEC-0930 | current | non-functional |  | `.claude/rules/front-end.md:49` | In Docker the watchers are off (`config/dev.exs`) and the repo is bind-mounted, so the container serves whatever `priv/static/assets/` the host built. |  |
| SPEC-0931 | current | non-functional |  | `.claude/rules/front-end.md:50` | or credo fails it (`LiveViewFormCanBeRehydrated`) |  |
| SPEC-0932 | current | behaviour |  | `.claude/rules/front-end.md:50` | A form that has no change event and nothing worth recovering says so with `phx-auto-recover="ignore"`, as the search box does. |  |
| SPEC-0933 | current | constraint |  | `.claude/rules/front-end.md:51` | Phoenix's was removed and Cake has none yet |  |
| SPEC-0934 | current | behaviour |  | `.claude/rules/front-end.md:51` | the root layout declares an empty icon so browsers do not request `/favicon.ico` |  |
| SPEC-0935 | current | behaviour |  | `.claude/rules/front-end.md:52` | `root.html.heex` sets `data-theme` from an inline `<script>` before first paint. |  |
| SPEC-0936 | current | non-functional |  | `.claude/rules/front-end.md:52` | A Content-Security-Policy without `'unsafe-inline'` blocks it (#213). |  |
| SPEC-0937 | current | non-functional |  | `.claude/rules/front-end.md:58` | `mix phx.new cake --no-install` with `phx_new` 1.8.16 |  |
| SPEC-0938 | current | behaviour |  | `.claude/rules/front-end.md:58` | the generator's placeholder navbar is replaced by Cake's shell |  |
| SPEC-0939 | current | non-functional |  | `.claude/rules/front-end.md:58` | the theme buttons' `aria-label`s |  |
| SPEC-0940 | current | behaviour |  | `.claude/rules/front-end.md:58` | the flash's position (the bottom corner, `toast-bottom` |  |
| SPEC-0941 | current | behaviour |  | `.claude/rules/front-end.md:58` | the flash wording the 1.7 `flash_group/1` had (the "Success!" and "Error!" titles, and the server-error notice's text; `CakeWeb.LayoutsTest` pins both) |  |
| SPEC-0942 | current | non-functional |  | `.claude/rules/front-end.md:59` | The Mix dependency `:daisyui` in `mix.exs`: the GitHub repository at a tag, sparse-checked-out to `packages/bundle`, not compiled. |  |
| SPEC-0943 | current | non-functional |  | `.claude/rules/front-end.md:59` | `app.css` loads it with `@plugin "daisyui/packages/bundle/daisyui"`. |  |
| SPEC-0944 | current | non-functional |  | `.claude/rules/front-end.md:60` | Two `daisyui-theme` blocks in `app.css`, named `light` and `dark` |  |
| SPEC-0945 | current | non-functional |  | `.claude/rules/front-end.md:60` | `light` is Fantasy, `dark` is Dracula |  |
| SPEC-0946 | current | non-functional |  | `.claude/rules/front-end.md:61` | `assets/vendor/heroicons.js` turns its SVGs into `hero-*` classes. |  |
| SPEC-0947 | current | non-functional |  | `.claude/rules/front-end.md:62` | Standalone binaries the `:tailwind` and `:esbuild` Hex packages download into `_build/` (`mix assets.setup`), at the `version:` each has in `config/config.exs`. |  |
| SPEC-0948 | current | constraint |  | `.claude/rules/front-end.md:62` | Tailwind is configured in `app.css`; there is no `tailwind.config.js`. |  |
| SPEC-0949 | current | non-functional |  | `.claude/rules/front-end.md:64` | `:daisyui` and `:heroicons` are Git dependencies. `mix hex.audit` and `mix deps.audit` read Hex packages, so neither covers them |  |
| SPEC-0950 | current | non-functional | X | `.claude/rules/infrastructure-gotchas.md:25` | Dev runs three containers via `docker-compose.yml`: `cake_app`, `cake_db` (Postgres 14), `cake_opensearch`. |  |
| SPEC-0951 | current | non-functional |  | `.claude/rules/infrastructure-gotchas.md:27` | The `.:/app` bind mount overlays macOS binaries onto the Linux container. |  |
| SPEC-0952 | current | non-functional |  | `.claude/rules/infrastructure-gotchas.md:27` | `entrypoint.sh` forces recompilation in sequence: `rm -f priv/native/*.so` → `mix deps.compile --force bcrypt_elixir` → `mix compile --force`. |  |
| SPEC-0953 | current | non-functional |  | `.claude/rules/infrastructure-gotchas.md:27` | Diagnostic for this failure: "module not available" — not `:nif_not_loaded`. |  |
| SPEC-0954 | current | non-functional |  | `.claude/rules/infrastructure-gotchas.md:27` | `mix cake.nif.check PATH` reproduces it on demand (it extracts a PDF through the NIF without starting the app) |  |
| SPEC-0955 | current | non-functional |  | `.claude/rules/infrastructure-gotchas.md:27` | the compose smoke gate runs it inside the app container on every PR |  |
| SPEC-0956 | current | non-functional |  | `.claude/rules/infrastructure-gotchas.md:28` | `Dockerfile` is the dev image |  |
| SPEC-0957 | current | non-functional |  | `.claude/rules/infrastructure-gotchas.md:28` | `Dockerfile.release` is the release image, the one that is deployed |  |
| SPEC-0958 | current | constraint |  | `.claude/rules/infrastructure-gotchas.md:28` | They share nothing but the base image tags, which move together with `.tool-versions` and `quality.yml`. |  |
| SPEC-0959 | current | non-functional |  | `.claude/rules/infrastructure-gotchas.md:29` | `Dockerfile.release.dockerignore`, not `.dockerignore`: BuildKit prefers `<Dockerfile>.dockerignore`. |  |
| SPEC-0960 | current | constraint |  | `.claude/rules/infrastructure-gotchas.md:29` | The Dockerfile removes `priv/native` and the seeds itself before compiling, so neither a host-built NIF nor the seeds reach the image either way. |  |
| SPEC-0961 | current | non-functional |  | `.claude/rules/infrastructure-gotchas.md:29` | `ci/release_smoke.sh` plants a marker file in `priv/native` before building and fails if it reaches the release. |  |
| SPEC-0962 | current | constraint |  | `.claude/rules/infrastructure-gotchas.md:30` | **The release image has no Rust, no Mix and no `test/`.** |  |
| SPEC-0963 | current | non-functional |  | `.claude/rules/infrastructure-gotchas.md:30` | The NIF is compiled in the builder stage (`native/` is copied in; Rust is installed there) and travels inside the release at `lib/cake-<vsn>/priv/native/parsebooks.so`. |  |
| SPEC-0964 | current | non-functional |  | `.claude/rules/infrastructure-gotchas.md:30` | `mix cake.nif.check` does not exist in a release; `ci/release_smoke.sh` does the same through `bin/cake eval` with the fixture mounted. |  |
| SPEC-0965 | current | non-functional |  | `.claude/rules/infrastructure-gotchas.md:31` | **`bin/cake eval` evaluates `config/runtime.exs`.** |  |
| SPEC-0966 | current | constraint |  | `.claude/rules/infrastructure-gotchas.md:31` | Every one-shot command in the release (`bin/migrate` included) raises unless the variables the prod block demands are set (`DATABASE_URL`, `SECRET_KEY_BASE`, `OPENAI_KEY`, `BOOK_STORAGE_S3_BUCKET`) |  |
| SPEC-0967 | current | non-functional |  | `.claude/rules/infrastructure-gotchas.md:31` | `ci/release_smoke.sh` passes placeholders. |  |
| SPEC-0968 | current | non-functional |  | `.claude/rules/infrastructure-gotchas.md:32` | Default 1024 is too low for concurrent `Task.async_stream` fan-out. |  |
| SPEC-0969 | current | non-functional |  | `.claude/rules/infrastructure-gotchas.md:33` | `limactl` accumulates CLOSED socket FDs. |  |
| SPEC-0970 | current | non-functional |  | `.claude/rules/infrastructure-gotchas.md:34` | `portForwarder: ssh` saturates under burst traffic. |  |
| SPEC-0971 | current | non-functional |  | `.claude/rules/infrastructure-gotchas.md:35` | Heavy virtiofs I/O through the mount is slow. |  |
| SPEC-0972 | current | non-functional |  | `.claude/rules/infrastructure-gotchas.md:39` | the session-start hook (`.claude/hooks/session-start.sh`) installs the toolchain the gates run on: the Erlang/OTP and Elixir that `.tool-versions` pins |  |
| SPEC-0973 | current | non-functional |  | `.claude/rules/infrastructure-gotchas.md:39` | It prints `!! toolchain:` if it could not |  |
| SPEC-0974 | current | non-functional |  | `.claude/rules/infrastructure-gotchas.md:39` | To move Cake to another OTP or Elixir, change `.tool-versions` (with the `Dockerfile`, `Dockerfile.release` and `quality.yml`), never the hook. |  |
| SPEC-0975 | current | non-functional |  | `.claude/rules/infrastructure-gotchas.md:41` | `mix precommit`'s test step expects the Postgres role `postgres` to have the password `postgres` (config/{dev,test}.exs) |  |
| SPEC-0976 | current | non-functional |  | `.claude/rules/infrastructure-gotchas.md:41` | the test alias runs `ecto.create --quiet` and `ecto.migrate --quiet` first |  |
| SPEC-0977 | current | non-functional |  | `.claude/rules/infrastructure-gotchas.md:41` | the hook sets that password and prints `!! postgres:` if it could not |  |
| SPEC-0978 | current | non-functional |  | `.claude/rules/integration-tests.md:22` | The `integration` job in `quality.yml` runs `mix test --only integration --include network` |  |
| SPEC-0979 | current | non-functional |  | `.claude/rules/integration-tests.md:22` | a real single-node OpenSearch service container (`opensearchproject/opensearch`, security plugin disabled, mirroring the `opensearch` service in `docker-compose.yml`) |  |
| SPEC-0980 | current | non-functional |  | `.claude/rules/integration-tests.md:22` | an S3-compatible object store (`motoserver/moto`, mirroring the `moto` service there |  |
| SPEC-0981 | current | non-functional |  | `.claude/rules/integration-tests.md:22` | the backend conformance suite (`Cake.Search.BackendConformance`, instantiated for `Backend.OpenSearch` — collection lifecycle and search modes) |  |
| SPEC-0982 | current | non-functional |  | `.claude/rules/integration-tests.md:22` | `build_mapping/1` accepted by the server for both GDS schemas |  |
| SPEC-0983 | current | non-functional |  | `.claude/rules/integration-tests.md:22` | `Deployment.create_collections_unless_exist/2`, and the body of the boot child, `Cake.Search.CollectionSetup.run/1`, creating a listed collection |  |
| SPEC-0984 | current | non-functional |  | `.claude/rules/integration-tests.md:22` | the GDS round-trip tests (`Pipelines.add_to_search_backend/3` → search → `load_from_hits/1` → `expand_with_neighbors/2`) |  |
| SPEC-0985 | current | behaviour |  | `.claude/rules/integration-tests.md:22` | `Cake.ParseBooksTest` + `Cake.ParseBooksPropertyTest` (the `Cake.ParseBooks.extract_pdf/1` contract: page text and order, struct decoding, skipped pages, `{:error, _}` never a crash) |  |
| SPEC-0986 | current | behaviour |  | `.claude/rules/integration-tests.md:22` | `Cake.Books.Pdf.PipelineIntegrationTest` (`Pdf.Pipeline.parse/1`: dense `chunk_index` after blank-page rejection, the title fallback chain, book metadata) |  |
| SPEC-0987 | current | behaviour |  | `.claude/rules/integration-tests.md:22` | `Cake.ConversationIntegrationTest` (`autoask/2` over real hits — dense prompt indices, citation resolution and renumbering against the real chunk map, the PubSub events |  |
| SPEC-0988 | current | behaviour |  | `.claude/rules/integration-tests.md:22` | the manual `manualask/2` → `select_docs/2` flow; cache reuse across turns pinned by the collection's search request count; the cache of an empty retrieval; hallucinated-marker filtering) |  |
| SPEC-0989 | current | behaviour |  | `.claude/rules/integration-tests.md:22` | `Cake.ConversationDecompositionIntegrationTest` (a Mox decomposition collaborator against the real index for all four strategies — flat fan-out, sequential least-to-most, self-ask and IRCoT — with generation scripted, never asserted as prose) |  |
| SPEC-0990 | current | non-functional |  | `.claude/rules/integration-tests.md:22` | `CakeWeb.ChatLiveIntegrationTest` (mount → submit → real retrieval → PubSub round trip → citations rendered) |  |
| SPEC-0991 | current | non-functional |  | `.claude/rules/integration-tests.md:22` | The helpers seed a `Cake.Books.Chunk` corpus with unit-vector embeddings into the test's own collection |  |
| SPEC-0992 | current | non-functional |  | `.claude/rules/integration-tests.md:22` | the reason those suites are `async: false`, together with the shared Ecto sandbox the turn task needs |  |
| SPEC-0993 | current | non-functional |  | `.claude/rules/integration-tests.md:22` | script generation through `Req.Test` and the real `Cake.Generation.OpenAI` transport |  |
| SPEC-0994 | current | behaviour |  | `.claude/rules/integration-tests.md:22` | allow the conversation pid on every collaborator so the turn tasks under `Cake.TaskSupervisor` inherit access |  |
| SPEC-0995 | current | non-functional |  | `.claude/rules/integration-tests.md:22` | where only the embedding provider is substituted — `Cake.Embeddings.Mock` answers with `deterministic_embedding/1`, the unit vector on the axis the input text hashes to |  |
| SPEC-0996 | current | behaviour |  | `.claude/rules/integration-tests.md:22` | `Cake.Books.PipelineIntegrationTest` (a fixture PDF staged through the Disk adapter → `Books.Pipeline.ingest/4` → NIF → `ParsedBook` + `Chunk` rows → the real `chunks_of_books` collection → `Cake.Search.search_chunks/4` |  |
| SPEC-0997 | current | behaviour |  | `.claude/rules/integration-tests.md:22` | then the contracts: `file_hash` dedup, honest partial and all-fail summaries, `embedding_status` transitions, the pipeline-fatal `FailedIngest` row |  |
| SPEC-0998 | current | behaviour |  | `.claude/rules/integration-tests.md:22` | then `ingest_with_sweep/5`, run-scoped: `retry_from_chunk` re-embedding and re-indexing into the real index, unresolvable failures remaining with their counts, another run's rows untouched) |  |
| SPEC-0999 | current | behaviour |  | `.claude/rules/integration-tests.md:22` | `Cake.Documents.Hexdocs.PipelineIntegrationTest` (a real `git clone` of one small tagged Elixir release → `Documents.Pipeline.ingest/4` → `Hexdoc` + `ParsedDocument` rows → the real `docs` collection; `retry_from_raw/2` from the persisted raw row alone) |  |
| SPEC-1000 | current | non-functional |  | `.claude/rules/integration-tests.md:22` | `Cake.Jobs.DocumentIngestionJobIntegrationTest` (`DocumentIngestionJob` drained with the real Hexdocs pipeline — the five older `:integration` Oban tests only ever drive `Cake.TestPipeline`) |  |
| SPEC-1001 | current | behaviour |  | `.claude/rules/integration-tests.md:22` | These three are `async: false` — the pipelines index into the GDS's fixed collection name and the storage adapter is application config |  |
| SPEC-1002 | current | non-functional |  | `.claude/rules/integration-tests.md:22` | the helpers create that collection in the namespace with the production mapping and empty it before and after each test |  |
| SPEC-1003 | current | behaviour |  | `.claude/rules/integration-tests.md:22` | `Cake.Books.Adapters.S3IntegrationTest` (the four callbacks and the ExAws error shapes: `{:http_error, status, response}`, the transport error, `false` from `exists?/1`, `ArgumentError` without `:book_storage_s3_bucket`) |  |
| SPEC-1004 | current | behaviour |  | `.claude/rules/integration-tests.md:22` | `Cake.Books.Pdf.PipelineS3IntegrationTest` (`load_binary/1` with the S3 adapter configured: the `{:ok, {key, binary}}` shape and the `{:error, {key, message}}` wrap) |  |
| SPEC-1005 | current | non-functional |  | `.claude/rules/integration-tests.md:22` | the template's own contract (`Cake.S3IntegrationCaseTest`) |  |
| SPEC-1006 | current | constraint |  | `.claude/rules/integration-tests.md:22` | gives each test a collection of its own inside the `cake_test` Snap index namespace and drops it afterwards, so a developer's real `docs`/`chunks_of_books` indices are never touched |  |
| SPEC-1007 | current | non-functional |  | `.claude/rules/integration-tests.md:22` | points ExAws's `:s3` service at `S3_ENDPOINT_URL` with a fixed key pair for each test |  |
| SPEC-1008 | current | non-functional |  | `.claude/rules/integration-tests.md:22` | `config/config.exs` sets ExAws's HTTP client to Req for every env |  |
| SPEC-1009 | current | non-functional |  | `.claude/rules/integration-tests.md:22` | gives the test a bucket of its own in `:book_storage_s3_bucket`, and drops every bucket under that prefix afterwards; it refuses `async: true` because both keys are global to the VM |  |
| SPEC-1010 | current | non-functional |  | `.claude/rules/integration-tests.md:22` | The NIF suite needs only the compiled `parsebooks` crate (every CI job installs the Rust toolchain) |  |
| SPEC-1011 | current | non-functional |  | `.claude/rules/integration-tests.md:22` | it is tagged `:integration` all the same so the pre-push hot path never runs it |  |
| SPEC-1012 | current | constraint |  | `.claude/rules/integration-tests.md:22` | A new `Cake.Search.Backend` implementation instantiates the suite with `use Cake.Search.BackendConformance, backend: ..., mapping: ...` and must pass it unchanged. |  |
| SPEC-1013 | current | constraint |  | `.claude/rules/integration-tests.md:22` | Unit and integration tests cannot share one run (the skip flag and the Deployment config are global) |  |
| SPEC-1014 | current | behaviour |  | `.claude/rules/integration-tests.md:22` | `test_helper.exs` refuses a mixed `--include integration` run with an error pointing at `--only integration` |  |
| SPEC-1015 | current | non-functional |  | `.claude/rules/integration-tests.md:24` | publishes http://localhost:9200 and http://localhost:9000 |  |
| SPEC-1016 | current | non-functional |  | `.claude/rules/integration-tests.md:25` | OPENSEARCH_URL and S3_ENDPOINT_URL override those defaults |  |
| SPEC-1017 | current | constraint |  | `.claude/rules/integration-tests.md:29` | `OPENSEARCH_URL` and `S3_ENDPOINT_URL` are read by the integration test setup only |  |
| SPEC-1018 | current | non-functional |  | `.claude/rules/integration-tests.md:29` | set them to `http://opensearch:9200` and `http://moto:9000` when running inside the `cake_app` container (the compose file already does) |  |
| SPEC-1019 | current | non-functional |  | `.claude/rules/integration-tests.md:29` | The `moto` service is the S3-compatible object store for the `Cake.Books.Adapters.S3` suite |  |
| SPEC-1020 | current | non-functional |  | `.claude/rules/integration-tests.md:29` | Only the integration run needs it; dev uses the Disk adapter. |  |
| SPEC-1021 | current | non-functional |  | `.claude/rules/integration-tests.md:31` | are tagged `:network` *instead of* `:integration` |  |
| SPEC-1022 | current | behaviour |  | `.claude/rules/integration-tests.md:31` | `Hexdocs.Pipeline.download/1` really clones elixir-lang/elixir (v1.0.0, the smallest tag, ~27 MB) |  |
| SPEC-1023 | current | non-functional |  | `.claude/rules/integration-tests.md:31` | the `integration` job runs both, and a `:network` failure turns it red |  |
| SPEC-1024 | current | constraint |  | `.claude/rules/integration-tests.md:31` | without `--only integration` it is a unit-mode run (no real cluster), and the tests refuse it |  |
| SPEC-1025 | current | non-functional |  | `.claude/rules/live-llm-tests.md:15` | The `llm` job in `quality.yml` runs `mix test --only llm` with `OPENAI_KEY` from repository secrets |  |
| SPEC-1026 | current | non-functional |  | `.claude/rules/live-llm-tests.md:15` | plus the same pinned OpenSearch service as the `integration` job and Postgres |  |
| SPEC-1027 | current | non-functional |  | `.claude/rules/live-llm-tests.md:15` | guarded by `github.event.pull_request.head.repo.full_name == github.repository`: fork PRs never receive secrets |  |
| SPEC-1028 | current | non-functional |  | `.claude/rules/live-llm-tests.md:15` | the guard *skips* the job rather than soft-failing it, so on an internal PR a missing or broken key turns the gate red while on a fork PR the skipped job satisfies the required check |  |
| SPEC-1029 | current | constraint |  | `.claude/rules/live-llm-tests.md:15` | Assertions pin shapes and invariants (vector length, schema validity, marker parseability, loop termination) — never generated content or reasoning text |  |
| SPEC-1030 | current | non-functional |  | `.claude/rules/live-llm-tests.md:17` | The template tags the module `:llm`, reads the key with `api_key!/0` (unset or blank raises — a live test never skips) |  |
| SPEC-1031 | current | non-functional |  | `.claude/rules/live-llm-tests.md:17` | points `Cake.Embeddings` and `Cake.Generation.OpenAI` at the real endpoints with no `Req.Test` hook for the duration of each test (`configure_live!/1` |  |
| SPEC-1032 | current | non-functional |  | `.claude/rules/live-llm-tests.md:17` | restores the previous config in `on_exit` |  |
| SPEC-1033 | current | non-functional |  | `.claude/rules/live-llm-tests.md:17` | It refuses `async: true` at compile time |  |
| SPEC-1034 | current | non-functional |  | `.claude/rules/live-llm-tests.md:17` | every generation-driven suite takes its model from `production_response_model/0`, which is `Cake.Conversation`'s `:response_model` |  |
| SPEC-1035 | current | behaviour |  | `.claude/rules/live-llm-tests.md:17` | the key `ChatLive` starts conversations from |  |
| SPEC-1036 | current | constraint |  | `.claude/rules/live-llm-tests.md:17` | `:default_response_model` in `config.exs` is read by nothing in `lib/` |  |
| SPEC-1037 | current | behaviour |  | `.claude/rules/live-llm-tests.md:17` | the embeddings suite reads `:default_embedding_model`/`:default_embedding_dimension`, the keys the ingestion and search LiveViews and the OpenSearch mapping use |  |
| SPEC-1038 | current | non-functional |  | `.claude/rules/live-llm-tests.md:19` | the template's own network-free smoke test (`Cake.LiveLLMCaseTest.Tagged`) |  |
| SPEC-1039 | current | behaviour |  | `.claude/rules/live-llm-tests.md:19` | `Cake.EmbeddingsLiveTest` (`embed/3`: configured vector dimension, usage shape, struct passthrough, 401 as an error tuple) |  |
| SPEC-1040 | current | behaviour |  | `.claude/rules/live-llm-tests.md:19` | `Cake.Generation.OpenAILiveTest` (`complete/3` against the Responses API: success parse, `finish_reason` mapping, usage normalization, `{:auth, _}`) |  |
| SPEC-1041 | current | behaviour |  | `.claude/rules/live-llm-tests.md:19` | `Cake.Generation.OpenAIJSONLiveTest` (`complete_json/3` round-tripped through ExJsonSchema with the two schemas production sends — `Cake.Decomposition.LLM.schema/0` and `Cake.Prompt.ircot_schema/0`) |  |
| SPEC-1042 | current | behaviour |  | `.claude/rules/live-llm-tests.md:19` | `Cake.Decomposition.LLMLiveTest` (`decompose/2` with its production defaults: atomic → `:none`, compound → dependency-free `:flat` entries that survive `Result.new/2`) |  |
| SPEC-1043 | planned | behaviour |  | `.claude/rules/live-llm-tests.md:19` | full interleaved live turns in #271 once a production emitter marks a `Result` `:self_ask`/`:ircot` |  |
| SPEC-1044 | current | behaviour |  | `.claude/rules/live-llm-tests.md:19` | every driver reply must carry "Follow up:" or "So the final answer is:" |  |
| SPEC-1045 | current | behaviour |  | `.claude/rules/live-llm-tests.md:19` | a trivial question must reach the final marker within `:max_self_ask_iterations` |  |
| SPEC-1046 | current | behaviour |  | `.claude/rules/live-llm-tests.md:19` | every step must validate and classify via `parse_ircot_response/1`, and a trivial question must terminate with a null `retrieval_query` within `:max_ircot_iterations` |  |
| SPEC-1047 | current | behaviour |  | `.claude/rules/live-llm-tests.md:19` | Both mirror the `Conversation` loops' at-most-cap accounting |  |
| SPEC-1048 | current | non-functional |  | `.claude/rules/live-llm-tests.md:19` | `Cake.ConversationLiveTest` runs the whole loop with every production collaborator live |  |
| SPEC-1049 | current | behaviour |  | `.claude/rules/live-llm-tests.md:19` | It pins that the turn's citations are non-empty, that each resolves to a chunk the turn retrieved from the corpus, and that every `[N]` left in the text is one of them |  |
| SPEC-1050 | current | constraint |  | `.claude/rules/live-llm-tests.md:19` | (no production strategy emits dependency edges yet) |  |
| SPEC-1051 | planned | non-functional |  | `.claude/rules/live-llm-tests.md:19` | self-ask and IRCoT live turns are deferred |  |
| SPEC-1052 | planned | non-functional |  | `.claude/rules/live-llm-tests.md:19` | the seed of the future staging-branch merge gate |  |
| SPEC-1053 | current | non-functional |  | `.claude/rules/live-llm-tests.md:19` | It is tagged `:llm` only |  |
| SPEC-1054 | current | non-functional |  | `.claude/rules/live-llm-tests.md:19` | repoints `Cake.Search.Deployment` at `OPENSEARCH_URL` itself in `setup_all` (`Cake.ConversationIntegrationHelpers.start_live_deployment!/0`, which refuses any run shape but an exclusive `--only llm`) |  |
| SPEC-1055 | current | behaviour |  | `.claude/rules/live-llm-tests.md:21` | `Cake.Generation.Anthropic` is a stub today |  |
| SPEC-1056 | planned | non-functional |  | `.claude/rules/live-llm-tests.md:21` | when it is implemented it gets the same generation and structured-output suites, parameterized on the module |  |
| SPEC-1057 | current | non-functional |  | `.claude/rules/security-gate.md:15` | The `security` job, every step blocking: `mix deps.unlock --check-unused`, `mix hex.audit` and `mix deps.audit` |  |
| SPEC-1058 | current | non-functional |  | `.claude/rules/security-gate.md:15` | `mix sobelow --config --exit` — static security analysis of the Phoenix app |  |
| SPEC-1059 | current | non-functional |  | `.claude/rules/security-gate.md:15` | Its baseline is clean |  |
| SPEC-1060 | current | non-functional |  | `.claude/rules/security-gate.md:15` | triaged false-positives are suppressed in `.sobelow-conf` (`:ignore` for deployment-level Config findings, `:ignore_files` for internal file-I/O modules) and via inline `# sobelow_skip` annotations at request-facing call sites |  |
| SPEC-1061 | current | non-functional |  | `.claude/rules/security-gate.md:15` | so the gate fails only on **new** findings |  |
| SPEC-1062 | current | non-functional |  | `.claude/rules/security-gate.md:19` | `mix hex.audit` fails on any retired package or any package under a security advisory |  |
| SPEC-1063 | current | non-functional |  | `.claude/rules/security-gate.md:19` | `mix deps.audit` checks the same lock against the mix_audit database |  |
| SPEC-1064 | current | non-functional |  | `.claude/rules/security-gate.md:19` | Both are at zero, and nothing is ignored. |  |
| SPEC-1065 | current | non-functional |  | `.claude/rules/security-gate.md:25` | It pins the versions in Cake's lock for the packages it shares |  |
| SPEC-1066 | current | non-functional |  | `.claude/rules/security-gate.md:26` | Finch 0.22 introduced `Finch.TransportError`, which Req translates into `Req.TransportError` only from 0.5.18. |  |
| SPEC-1067 | current | non-functional |  | `.claude/rules/security-gate.md:26` | An older Req over a newer Finch changes the error `Cake.Books.Adapters.S3` returns, and only the integration suite notices, because the unit suite stubs the transport. |  |
| SPEC-1068 | current | non-functional | X | `.claude/rules/security-gate.md:27` | Tests run the endpoint with `server: false`, so no suite sends a request through Bandit itself (the HTTP smoke test that would is #252) |  |
| SPEC-1069 | current | constraint |  | `.claude/rules/security-gate.md:29` | `req` is held at `~> 0.6.3` on purpose |  |
| SPEC-1070 | retired | non-functional |  | `.claude/rules/test-conventions.md:13` | Each context has a `test/support/fixtures/<context>_fixtures.ex` module (e.g. `Cake.BooksFixtures`, `Cake.AccountsFixtures`) exposing `*_fixture/1` helpers that insert through the context. | quote no longer in source |
| SPEC-1071 | current | non-functional |  | `.claude/rules/test-conventions.md:14` | `test/support/factory.ex` defines factories built with `build/1,2` (currently `build(:convo_chunk)` for `Cake.Test.ConvoChunk`) |  |
| SPEC-1072 | current | non-functional |  | `.claude/rules/test-conventions.md:15` | `test/support/pdf_fixtures.ex` loads the hand-built PDFs under `test/support/fixtures/pdfs/` by name (`fixture_binary/1`, `fixture_path/1` for staging through a storage adapter, `parse_fixture/1` for the bare `Pdf.Pipeline.parse/1` result) |  |
| SPEC-1073 | current | non-functional |  | `.claude/rules/test-conventions.md:15` | Edit the generator script there, never a PDF, and regenerate. |  |
| SPEC-1074 | current | non-functional |  | `.claude/rules/test-conventions.md:15` | Tests that go through the real NIF are tagged `:integration`. |  |
| SPEC-1075 | current | non-functional |  | `.claude/rules/test-conventions.md:16` | `stage_book_storage!/1` (setup callback: Disk adapter under a temp root) |  |
| SPEC-1076 | current | non-functional |  | `.claude/rules/test-conventions.md:16` | `ensure_collection!/1` for the GDS's fixed collection on the real node (created with the production mapping, emptied before and after the test) |  |
| SPEC-1077 | current | non-functional |  | `.claude/rules/test-conventions.md:16` | `once_then_deterministic/1` for a first-call failure |  |
| SPEC-1078 | current | non-functional |  | `.claude/rules/test-conventions.md:16` | Tests that clone a real repository `use Cake.SearchIntegrationCase, async: false, network: true`, which tags them `:network` instead of `:integration` |  |
| SPEC-1079 | current | non-functional |  | `.claude/rules/test-conventions.md:17` | `test/support/s3_integration_case.ex` tags the module `:integration` |  |
| SPEC-1080 | current | behaviour |  | `.claude/rules/test-conventions.md:17` | hands it a bucket of its own as `:bucket` (also set as `:book_storage_s3_bucket`, so `Cake.Books.Adapters.S3` needs no config of its own) |  |
| SPEC-1081 | current | non-functional |  | `.claude/rules/test-conventions.md:17` | exposes `bucket_exists?/1` / `object_keys!/2` / `unique_bucket_name/1` |  |
| SPEC-1082 | current | non-functional |  | `.claude/rules/test-conventions.md:17` | `configure_s3!/1` with overrides (a closed port, `retries: [max_attempts: 1]`) provokes a request error |  |
| SPEC-1083 | current | non-functional |  | `.claude/rules/test-conventions.md:17` | Unit tests keep using `Cake.Books.Adapters.Mock`. |  |
| SPEC-1084 | current | non-functional |  | `.claude/rules/test-conventions.md:18` | tags the module `:llm` (excluded by default |  |
| SPEC-1085 | current | non-functional |  | `.claude/rules/test-conventions.md:19` | `seed_standard_corpus/1` as a named setup, or `seed_corpus!/2` |  |
| SPEC-1086 | current | non-functional |  | `.claude/rules/test-conventions.md:19` | scripts generation through `Req.Test` and the real OpenAI transport (`script_generation!/1`) |  |
| SPEC-1087 | current | non-functional |  | `.claude/rules/test-conventions.md:19` | the live tier (`Cake.ConversationLiveTest`) sits on `Cake.LiveLLMCase` with `setup :integration_collection` |  |
| SPEC-1088 | current | non-functional |  | `.claude/rules/test-conventions.md:20` | `unboxed/1` runs database calls outside the sandbox, on a connection of their own, and commits |  |
| SPEC-1089 | current | non-functional |  | `.claude/rules/test-conventions.md:20` | `change_and_hold/2` makes a first change and keeps its transaction open until it is sent `:commit` |  |
| SPEC-1090 | current | non-functional |  | `.claude/rules/test-conventions.md:20` | `await_blocked_or_done/2` returns once the database reports a session waiting on a lock |  |
| SPEC-1091 | current | non-functional |  | `.claude/rules/test-conventions.md:20` | Together they fix one interleaving of two requests, the same on every run, without sleeping. |  |
| SPEC-1092 | current | non-functional |  | `.claude/rules/test-conventions.md:20` | A module that uses them deletes what it committed, before and after each test. |  |
| SPEC-1093 | retired | non-functional |  | `.claude/rules/test-conventions.md:20` | `Cake.AccountsConcurrencyPropertyTest` and `CakeWeb.UserSessionControllerConcurrencyTest` are the two. | quote no longer in source |
| SPEC-1094 | current | non-functional |  | `.claude/rules/test-conventions.md:21` | `Cake.TestPipeline` and `Cake.FailingTestPipeline` (`test_pipeline.ex`) are stand-in `Cake.Documents.Pipeline` implementations |  |
| SPEC-1095 | current | non-functional |  | `.claude/rules/test-conventions.md:21` | `Cake.TestBooksPipeline` a stand-in `Cake.Books.Pipeline` |  |
| SPEC-1096 | current | non-functional |  | `.claude/rules/test-conventions.md:21` | `Cake.Support.FixtureGDS` is a test GDS for search and conversation tests |  |
| SPEC-1097 | current | non-functional |  | `.claude/rules/test-conventions.md:21` | `Cake.Support.ExpandingGDS` one with a real `expand_with_neighbors/2` over a per-process corpus of ordered records |  |
| SPEC-1098 | current | non-functional |  | `.claude/rules/test-conventions.md:21` | `Cake.Test.StubChunk` is a minimal chunk stub |  |
| SPEC-1099 | current | non-functional |  | `.claude/rules/test-conventions.md:21` | `Cake.QueryGenerators`, `Cake.DecompositionGenerators` and `Cake.HexdocGenerators` |  |
| SPEC-1100 | current | non-functional |  | `.claude/rules/test-conventions.md:21` | so `Hexdoc.to_parsed_docs/1` is checked against a model |  |
| SPEC-1101 | current | non-functional |  | `.claude/rules/test-conventions.md:21` | `Cake.ZipFixtures` (`zip_fixtures.ex`) builds ZIP archives in memory |  |
| SPEC-1102 | current | constraint |  | `.claude/rules/test-conventions.md:21` | forgeries of an entry's declared size, CRC or compression method |  |
| SPEC-1103 | current | non-functional |  | `.claude/rules/test-conventions.md:21` | Mox mocks are defined in `mocks.ex`. |  |
| SPEC-1104 | current | non-functional |  | `.claude/rules/test-conventions.md:22` | These are **not** auto-imported by `DataCase`/`ConnCase`/`ObanCase` |  |
| SPEC-1105 | current | constraint |  | `.claude/rules/test-conventions.md:26` | **A crash inside an ingestion task is an item-level failure** |  |
| SPEC-1106 | current | non-functional |  | `.claude/rules/test-conventions.md:26` | Each fan-out stage pins it in its unit suite: `Cake.PipelinesSearchBackendTest` and its property test, `Cake.Books.PipelineTest`, `Cake.Documents.PipelineTest`, `Cake.Documents.Hexdocs.PipelineTest`. |  |
| SPEC-1107 | current | non-functional |  | `.claude/rules/test-conventions.md:27` | `test_helper.exs` sets `Application.put_env(:cake, :skip_search_backend, true)` in every run mode. |  |
| SPEC-1108 | current | non-functional |  | `.claude/rules/test-conventions.md:27` | `Cake.SearchIntegrationCase` turns it off, in its own setup |  |
| SPEC-1109 | current | non-functional |  | `.claude/rules/test-conventions.md:27` | the two `pipelines_search_backend` suites (examples and properties) turn it off, and restore it, to drive indexing through the Mox backend |  |
| SPEC-1110 | current | non-functional |  | `.claude/rules/test-conventions.md:27` | An integration run (`mix test --only integration`) additionally repoints `Cake.Search.Deployment` at a real cluster. |  |
| SPEC-1111 | current | non-functional |  | `.claude/rules/test-conventions.md:27` | (`Cake.Search.Backend.Mock`) |  |
| SPEC-1112 | current | non-functional |  | `.claude/rules/test-conventions.md:27` | the `Cake.Search.HTTPClientStub` adapter (a `Snap.HTTPClient` adapter under `test/support/` that the test env configures on `Cake.Search.Deployment`; it answers with canned replies |  |
| SPEC-1113 | current | non-functional |  | `.claude/rules/test-conventions.md:27` | A pre-existing `:integration`-tagged test that runs a pipeline but is not about search (the Oban job tests) pins the flag on in its own setup. |  |
| SPEC-1114 | current | non-functional |  | `lawspec/README.md:4-5` | LawSpec states the laws a module must obey, with pinned examples, and compiles them into native property tests. |  |
| SPEC-1115 | current | non-functional |  | `lawspec/README.md:5-6` | For Elixir these are StreamData properties inside ExUnit. |  |
| SPEC-1116 | current | behaviour |  | `lawspec/README.md:10` | string normalization, the dense positional `question_index`, the strategy derivation |  |
| SPEC-1117 | current | constraint |  | `lawspec/README.md:10` | rejection of cycles and of out-of-range or self dependencies |  |
| SPEC-1118 | current | behaviour |  | `lawspec/README.md:10` | the resolution order (every index once, dependencies first, and the smallest ready index next) |  |
| SPEC-1119 | current | behaviour |  | `lawspec/README.md:11` | `Cake.Citations.extract/2`: valid citations and hallucinated indices, each in first-appearance order against a reference model |  |
| SPEC-1120 | current | behaviour |  | `lawspec/README.md:11` | totality; leading zeros |  |
| SPEC-1121 | current | constraint |  | `lawspec/README.md:11` | `[0]`, which is always hallucinated because `Cake.Prompt` numbers from 1 |  |
| SPEC-1122 | current | behaviour |  | `lawspec/README.md:12` | the chunk map; one citation per retrieval unit, numbered `1..K` by first appearance |  |
| SPEC-1123 | current | behaviour |  | `lawspec/README.md:12` | the final text against a reference model of marker rewriting and whitespace tidying |  |
| SPEC-1124 | current | behaviour |  | `lawspec/README.md:12` | warnings, download actions, and the untouched `raw_text` and empty `media` |  |
| SPEC-1125 | current | behaviour |  | `lawspec/README.md:13` | `group_by_document/1` against a reference model (one group per document id, in first-seen order, candidates in input order, text keys) and as a permutation of its input |  |
| SPEC-1126 | current | behaviour |  | `lawspec/README.md:13` | `all_chunk_ids/1` and `expand_to_chunk_ids/2` against a reference model of a selection, with expansion distributing over appended selections |  |
| SPEC-1127 | current | behaviour |  | `lawspec/README.md:13` | `document_metadata/1`'s title, 100-character preview and page label, which counts distinct pages |  |
| SPEC-1128 | current | constraint |  | `lawspec/README.md:13` | a group for every candidate whatever its `Cake.Citable` id |  |
| SPEC-1129 | current | behaviour |  | `lawspec/README.md:14` | `prepare_context/2` against a reference model (the first `max_chunks` results at or above the relevance floor, in input order, numbered from 1) |  |
| SPEC-1130 | current | constraint |  | `lawspec/README.md:14` | its defaults (ten chunks, a floor of 0.30), and a result with no relevance score, which never passes the floor |  |
| SPEC-1131 | current | behaviour |  | `lawspec/README.md:14` | `history_messages/1` as the last five complete exchanges |  |
| SPEC-1132 | current | behaviour |  | `lawspec/README.md:14` | `build/4` as the system message, the recent history, then the question |  |
| SPEC-1133 | current | behaviour |  | `lawspec/README.md:14` | the context block that ends `system_message_with_context/1` |  |
| SPEC-1134 | current | behaviour |  | `lawspec/README.md:15` | `estimate_tokens/1` as the length over four, rounded up |  |
| SPEC-1135 | current | behaviour |  | `lawspec/README.md:15` | `fit_answer_pairs/2` against a reference model (the longest run of the newest pairs that fits the budget, and none on a budget of zero) |  |
| SPEC-1136 | current | behaviour |  | `lawspec/README.md:15` | `build_with_prior_answers/5`, which is `build/4` when no pair survives and otherwise folds in the survivors and no others |  |
| SPEC-1137 | current | behaviour |  | `lawspec/README.md:15` | `self_ask_prompt/3` and `ircot_prompt/3`, which fold in the pairs or steps that survive the same eviction, the IRCoT context without a `[N]` marker |  |
| SPEC-1138 | current | behaviour |  | `lawspec/README.md:15` | `parse_self_ask_response/1` against a reference model of replies built from lines (the final-answer marker wins, then the last follow-up) |  |
| SPEC-1139 | current | behaviour |  | `lawspec/README.md:15` | `parse_ircot_response/1`, where a null or blank retrieval query means done |  |
| SPEC-1140 | current | behaviour |  | `lawspec/README.md:16` | clause builders are additive, a clause equal to one the query already holds included |  |
| SPEC-1141 | current | behaviour |  | `lawspec/README.md:16` | `size` and `min_score` are last-write-wins over `new/2`'s options, and `nil` clears a minimum score |  |
| SPEC-1142 | current | behaviour |  | `lawspec/README.md:16` | calls in any other order build the same clauses |  |
| SPEC-1143 | current | constraint |  | `lawspec/README.md:16` | a knn clause carries `method_parameters.ef_search` only when the call gives one |  |
| SPEC-1144 | current | behaviour |  | `lawspec/README.md:16` | the query map keeps the query's size, clauses and `min_score`, with a `:min_score` key exactly when it is not `nil` |  |
| SPEC-1145 | current | behaviour |  | `lawspec/README.md:16` | the map lists each clause list in call order |  |
| SPEC-1146 | current | behaviour |  | `lawspec/README.md:16` | the struct, which holds each list newest first |  |
| SPEC-1147 | current | constraint |  | `lawspec/README.md:17` | a successful completion never has empty text, its token counts are never negative, its finish reason is one of the four documented ones, and the parsed JSON of a successful `complete_json/3` fits the schema asked for |  |
| SPEC-1148 | current | non-functional |  | `lawspec/README.md:17` | The laws run under `Cake.Generation.OpenAI` and under `scripted`, the fake other specifications import |  |
| SPEC-1149 | current | non-functional |  | `lawspec/README.md:18` | it carries generated data through `Cake.Citable` and `Cake.Promptable` unchanged, and meets the five-key `Citable` contract |  |
| SPEC-1150 | current | non-functional |  | `lawspec/README.md:19` | no laws: types and checked definitions other specifications import |  |
| SPEC-1151 | current | non-functional |  | `lawspec/README.md:23-24` | LawSpec's BEAM targets require Erlang/OTP 29: `lawspec doctor` and `lawspec generate` refuse any other release. |  |
| SPEC-1152 | current | non-functional |  | `lawspec/README.md:24` | Cake itself runs on OTP 28. |  |
| SPEC-1153 | current | non-functional |  | `lawspec/README.md:25-26` | `lawspec generate` writes about 6,000 lines of runtime |  |
| SPEC-1154 | current | non-functional |  | `lawspec/README.md:27-28` | That code is not written to Cake's `--warnings-as-errors`, credo, boundary, dialyzer or coverage gates, and it should not be. |  |
| SPEC-1155 | current | constraint |  | `lawspec/README.md:30-31` | So this project compiles only the Cake source files listed in `@cake_sources` in `mix.exs`, never the application |  |
| SPEC-1156 | current | non-functional |  | `lawspec/README.md:32-33` | It runs in the `laws` job of `.github/workflows/quality.yml`. |  |
| SPEC-1157 | current | constraint |  | `lawspec/README.md:33-34` | A covered module that gains a dependency on another Cake module needs that module added to `@cake_sources`. |  |
| SPEC-1158 | current | non-functional |  | `lawspec/README.md:37-38` | This project is not built with `--warnings-as-errors`, so those warnings are expected |  |
| SPEC-1159 | current | non-functional |  | `lawspec/README.md:38-40` | a law that reaches such a call fails with `UndefinedFunctionError`, which says which module to add. |  |
| SPEC-1160 | current | constraint |  | `lawspec/README.md:44-45` | Cake's own dependencies that covered modules need are pinned in `mix.exs` to the exact versions in Cake's `mix.lock` |  |
| SPEC-1161 | current | non-functional |  | `lawspec/README.md:49` | Its compiler is not enabled here; the boundary gate is Cake's. |  |
| SPEC-1162 | current | constraint |  | `lawspec/README.md:50-51` | No Repo and no database. |  |
| SPEC-1163 | current | constraint |  | `lawspec/README.md:55-56` | No cluster and no HTTP: the laws call only `to_query_map/1`, which is pure. |  |
| SPEC-1164 | current | constraint |  | `lawspec/README.md:62-63` | No request leaves the machine: `test/test_helper.exs` points the module at a plug. |  |
| SPEC-1165 | current | non-functional |  | `lawspec/README.md:65-66` | `stream_data` is the exception: it is pinned to the version LawSpec's Elixir target requires. |  |
| SPEC-1166 | current | non-functional |  | `lawspec/README.md:68-70` | Cake's audits are blocking (`.claude/rules/security-gate.md`), and this project, which is test-only and never deployed, has no audit of its own. |  |
| SPEC-1167 | current | behaviour |  | `lawspec/README.md:75-78` | The struct holds each clause list newest first, and the order anything outside can observe is the order in the map OpenSearch is sent, which comes from the builders prepending and `to_query_map/1` reversing together. |  |
| SPEC-1168 | current | non-functional |  | `lawspec/README.md:80-81` | With `open_search.ex` compiled, the order law is about the map, and no law depends on the order the struct holds. |  |
| SPEC-1169 | current | non-functional |  | `lawspec/README.md:90-91` | With `Cake.Generation.OpenAI` bound as the native handler, each law runs against that module too |  |
| SPEC-1170 | current | non-functional |  | `lawspec/README.md:98-100` | `decomposition.ex` and `decomposition/llm.ex`, for `Cake.Decomposition.LLM.schema/0`, so the laws send the schema production sends and not a copy of it |  |
| SPEC-1171 | current | non-functional |  | `lawspec/README.md:105` | It does not pin OpenAI's wire format. |  |
| SPEC-1172 | current | non-functional |  | `lawspec/README.md:106-107` | the live suites stay the authority on what the real endpoint sends |  |
| SPEC-1173 | current | behaviour | X | `lawspec/README.md:109-110` | a 429 is retried, and a content filter is never reported. |  |
| SPEC-1174 | current | non-functional |  | `lawspec/README.md:110-112` | The laws are about successful completions, and the native handler asks with `max_retries: 0` to keep Req's backoff out of the tests. |  |
| SPEC-1175 | current | non-functional |  | `lawspec/README.md:121` | `Cake.Laws.Quiet`, which silences the warnings Cake logs on generated input |  |
| SPEC-1176 | current | non-functional |  | `lawspec/README.md:122` | The test helper also sets the application config a covered module reads (`Cake.Generation.OpenAI`'s endpoint, key and plug) |  |
| SPEC-1177 | current | non-functional |  | `lawspec/README.md:123` | the ownership manifest; commit it |  |
| SPEC-1178 | current | constraint |  | `lawspec/README.md:124` | generated; never edit by hand |  |
| SPEC-1179 | current | behaviour |  | `lawspec/README.md:126` | `Result.new/2` raises `ArgumentError` for an invalid graph. |  |
| SPEC-1180 | current | non-functional |  | `lawspec/README.md:127-129` | `lawspec.edn` maps that exception to the spec's `InvalidDecomposition` failure under `:native-bindings :failures`, so the adapter lets it propagate instead of rescuing it. |  |
| SPEC-1181 | current | behaviour |  | `lawspec/README.md:167-169` | Cake code that dispatches through `Cake.Citable` or `Cake.Promptable` (`Citations`, `Responses`, `Candidates`, `Prompt`, `Conversation`) |  |
| SPEC-1182 | current | non-functional |  | `lawspec/README.md:172-174` | `laws/fakes.lawspec` pins that the fake returns exactly what it was given, so a specification that uses it tests Cake's code, not the fake. |  |
| SPEC-1183 | current | non-functional |  | `lawspec/README.md:189-191` | Each ability law is one obligation per handler, so the generated test file has every law twice, marked `[native]` and `[scripted]`. |  |
| SPEC-1184 | current | non-functional |  | `lawspec/README.md:190-191` | A fake that drifts from the contract fails the same law the real module would. |  |
| SPEC-1185 | current | non-functional |  | `lawspec/README.md:198-200` | The laws generate that reply and make it hostile: a completion with empty text, negative token counts or an undocumented finish reason, JSON of the wrong shape, or a failure. |  |
| SPEC-1186 | current | behaviour |  | `lawspec/README.md:202-204` | queues the reply for the plug that `Cake.Generation.OpenAI` is configured to call, and the plug serves it as a Responses API body. |  |
| SPEC-1187 | current | non-functional |  | `lawspec/README.md:209-210` | The native handler repairs nothing on the way back, so a value that breaks the contract reaches the law as it left Cake. |  |
| SPEC-1188 | current | behaviour |  | `lawspec/README.md:226-227` | one with no text is `EmptyResponse`, as the `Cake.Generation` moduledoc says of empty completions |  |
| SPEC-1189 | current | non-functional |  | `lawspec/README.md:227-228` | one with a negative count or an undocumented finish reason is `MalformedResponse` |  |
| SPEC-1190 | current | non-functional |  | `lawspec/README.md:233` | \| text \| the vetted completion \| `MalformedJson`, whatever the completion \| |  |
| SPEC-1191 | current | non-functional |  | `lawspec/README.md:234` | the vetted completion with its JSON if the JSON fits the schema asked for, `MalformedJson` if it does not |  |
| SPEC-1192 | current | non-functional |  | `lawspec/README.md:235` | \| a failure \| the failure \| the failure \| |  |
| SPEC-1193 | current | non-functional |  | `lawspec/README.md:240` | a lawful completion comes back from `complete` unchanged; |  |
| SPEC-1194 | current | non-functional |  | `lawspec/README.md:241-242` | lawful JSON comes back from `completeJson` unchanged when it fits the schema, and is `MalformedJson` when it does not; |  |
| SPEC-1195 | current | non-functional |  | `lawspec/README.md:243` | a failure comes back from either operation as that failure; |  |
| SPEC-1196 | current | non-functional |  | `lawspec/README.md:244` | a completion with no text is `EmptyResponse`; |  |
| SPEC-1197 | current | non-functional |  | `lawspec/README.md:245-246` | replies are answered in order, one per request, and then the script has run out; |  |
| SPEC-1198 | current | non-functional |  | `lawspec/README.md:247` | under a recording, each request is one call of the operation asked for. |  |
| SPEC-1199 | current | non-functional |  | `lawspec/README.md:249-250` | Two cells of the table have no law of their own: a text reply to `completeJson`, and a JSON reply whose completion is not lawful. |  |
| SPEC-1200 | current | non-functional |  | `lawspec/README.md:300-301` | The four mutations of `Cake.Generation.OpenAI` still failed their laws |  |
| SPEC-1201 | current | non-functional |  | `lawspec/README.md:338-339` | Run LawSpec through the npm scripts in `package.json`, never through `npx lawspec`. |  |
| SPEC-1202 | current | non-functional |  | `lawspec/README.md:339` | The scripts start node with `--no-turbo-fast-api-calls`. |  |
| SPEC-1203 | current | non-functional |  | `lawspec/README.md:342-344` | Once `.lawspec/cache` is warm, `npx lawspec check` and `generate` then die with a bare `Segmentation fault` (exit 139). |  |
| SPEC-1204 | current | non-functional |  | `lawspec/README.md:344-345` | node rejects it in `NODE_OPTIONS`, so it goes on the command line. |  |
| SPEC-1205 | planned | non-functional |  | `lawspec/README.md:350-352` | The scripts keep the flag until a follow-up drops it from them, from this section and from the `laws` job's comment in `quality.yml` together. |  |
| SPEC-1206 | current | non-functional |  | `lawspec/README.md:356` | \| `npm run check` \| `lawspec check` \| |  |
| SPEC-1207 | current | non-functional |  | `lawspec/README.md:357` | \| `npm run fmt` / `npm run fmt:check` \| `lawspec fmt` / `lawspec fmt --check` \| |  |
| SPEC-1208 | current | non-functional |  | `lawspec/README.md:358` | \| `npm run generate` / `npm run generate:check` \| `lawspec generate` / `lawspec generate --check` \| |  |
| SPEC-1209 | current | non-functional |  | `lawspec/README.md:359` | \| `npm run lawspec -- <args>` \| any other command, such as `explain` or `evidence` \| |  |
| SPEC-1210 | current | non-functional |  | `lawspec/README.md:363-364` | a hook loads the prelude into the session instead |  |
| SPEC-1211 | current | constraint |  | `lawspec/README.md:364-366` | It is read from the compiler installed in `node_modules` each time, never from a copy in the repository |  |
| SPEC-1212 | current | non-functional |  | `lawspec/README.md:366-367` | so it matches the LawSpec version `package.json` pins |  |
| SPEC-1213 | current | non-functional |  | `lawspec/README.md:369-372` | The first tool call of a session that touches LawSpec work: a file under `lawspec/` or any `.lawspec` file, a call made from inside `lawspec/`, or a shell command or search that names `lawspec`. |  |
| SPEC-1214 | current | non-functional |  | `lawspec/README.md:371-372` | It loads once per session, and once more for each subagent. |  |
| SPEC-1215 | current | non-functional |  | `lawspec/README.md:372-373` | A session that is cleared or compacted loads it again on its next such call |  |
| SPEC-1216 | current | non-functional |  | `lawspec/README.md:374-375` | a resumed session gets its transcript back and does not. |  |
| SPEC-1217 | current | non-functional |  | `lawspec/README.md:376-377` | Every prelude operation name, and every prelude law with its parameters, constraints and definition, from `lawspec prelude --json`. |  |
| SPEC-1218 | current | non-functional |  | `lawspec/README.md:379-381` | descriptions and rationales are left out; the hook writes the full source to a temporary file and gives its path. |  |
| SPEC-1219 | current | non-functional |  | `lawspec/README.md:382-384` | `.claude/hooks/lawspec-prelude.sh` is registered in `.claude/settings.json` for `PreToolUse` (Read, Edit, Write, Grep, Glob, Bash) and `SessionStart`. |  |
| SPEC-1220 | current | non-functional |  | `lawspec/README.md:384-385` | It is a cheap gate that runs before every one of those calls and starts node only for a call that mentions `lawspec` |  |
| SPEC-1221 | current | constraint |  | `lawspec/README.md:386-387` | Neither can block or fail a tool call. |  |
| SPEC-1222 | current | non-functional |  | `lawspec/README.md:388-390` | Without `node_modules/lawspec` the hook says so once, with the `npm ci` to run, and loads the prelude on the next call after that. |  |
| SPEC-1223 | current | non-functional |  | `lawspec/README.md:396` | You need Erlang/OTP 29, Elixir 1.20 and Node 22 or later. |  |
| SPEC-1224 | current | non-functional |  | `lawspec/README.md:409-411` | the session-start hook (`.claude/hooks/session-start.sh`, section 6) has done the first three steps already. |  |
| SPEC-1225 | current | non-functional |  | `lawspec/README.md:411-413` | It installs Erlang/OTP 29 and Elixir 1.20 in `/opt/lawspec`, beside Cake's own toolchain and never on `PATH`, and gives them a Mix home of their own |  |
| SPEC-1226 | current | non-functional |  | `lawspec/README.md:414-415` | Run each command through the `otp29` wrapper, which sets both for that one command |  |
| SPEC-1227 | current | non-functional |  | `lawspec/README.md:424-425` | A plain `mix` there is Cake's, on the OTP 28 release that the repository's `.tool-versions` pins |  |
| SPEC-1228 | current | non-functional |  | `lawspec/README.md:426-427` | The hook prints `!! lawspec:` at session start if it could not install the LawSpec toolchain. |  |
| SPEC-1229 | current | non-functional |  | `lawspec/README.md:429-430` | `npm run lawspec -- explain` words every law in plain English. |  |
| SPEC-1230 | current | non-functional |  | `lawspec/README.md:431` | `npm run lawspec -- evidence` lists each obligation and its status. |  |
| SPEC-1231 | current | non-functional |  | `lawspec/README.md:435` | Laws are tests, and Cake's ordering rule applies |  |
| SPEC-1232 | current | non-functional |  | `lawspec/README.md:438-439` | the generated tests cite source line numbers, so formatting after generating leaves them stale. |  |
| SPEC-1233 | current | non-functional |  | `lawspec/README.md:440-441` | Commit the specification, the regenerated files and `.lawspec/generated.json` together. |  |
| SPEC-1234 | current | non-functional |  | `lawspec/README.md:441-442` | CI fails on an unformatted specification (`lawspec fmt --check`) and on stale generated files (`lawspec generate --check`). |  |
| SPEC-1235 | current | constraint |  | `lawspec/README.md:526-527` | The `cake.laws.` prefix keeps the adapter module (`Cake.Laws.<Name>`) out of Cake's own namespace. |  |
| SPEC-1236 | current | behaviour | S | `feature_roadmap.md:5` | Checked items exist on `master`, verified against the commit history and current code as of 2026-08-13 (through #241) |  |
| SPEC-1237 | current | behaviour |  | `feature_roadmap.md:5` | Unchecked items are not yet built. |  |
| SPEC-1238 | current | behaviour | V | `feature_roadmap.md:25` | Cake treats retrieval as configurable, composable, observable pipeline stages. |  |
| SPEC-1239 | retired | behaviour | X | `feature_roadmap.md:29` | Keyword, vector, and hybrid search modes, with hybrid as the default (`Cake.Search`; #31, #54) | quote no longer in source |
| SPEC-1240 | current | behaviour |  | `feature_roadmap.md:30` | Configurable hybrid weighting and per-field caret boosts (`Search.Query` `:boost`, `Cake.GDS.search_fields/0`) |  |
| SPEC-1241 | current | behaviour |  | `feature_roadmap.md:31` | Score normalisation and combination across retrieval signals (`Search.normalize_and_combine/1`, `score_results/2`) |  |
| SPEC-1242 | current | behaviour |  | `feature_roadmap.md:32` | Pluggable search-backend behaviour with OpenSearch implementation, Mox-substitutable (`Search.Backend`; #192) |  |
| SPEC-1243 | current | behaviour |  | `feature_roadmap.md:33` | LLM query decomposition into atomic sub-questions, as an opt-in collaborator (`Cake.Decomposition` behaviour + `.LLM` implementation; #235–#237) |  |
| SPEC-1244 | current | non-functional |  | `feature_roadmap.md:34` | Concurrent sub-question search fan-out with bounded concurrency and timeouts (#241) |  |
| SPEC-1245 | planned | behaviour |  | `feature_roadmap.md:35` | Cross-encoder re-ranking stage over a widened candidate pool (top-50/100 → top-k) |  |
| SPEC-1246 | planned | behaviour |  | `feature_roadmap.md:36` | HyDE-style query expansion (generate hypothetical answer → embed), optional per query, with a no-expansion A/B path |  |
| SPEC-1247 | planned | non-functional |  | `feature_roadmap.md:37` | Re-ranker score caching for repeated or canonical queries |  |
| SPEC-1248 | planned | behaviour |  | `feature_roadmap.md:38` | Adaptive candidate-pool sizing by query type (short vs. multi-hop) |  |
| SPEC-1249 | planned | behaviour |  | `feature_roadmap.md:39` | Retrieval configuration presets per corpus shape (documentation KB, code, FAQ-heavy) |  |
| SPEC-1250 | planned | non-functional | V | `feature_roadmap.md:40` | Evaluate OpenSearch neural sparse + dense against BM25 + dense on target corpora |  |
| SPEC-1251 | planned | behaviour |  | `feature_roadmap.md:44` | Chunkers should be pluggable strategies with per-domain presets. |  |
| SPEC-1252 | current | behaviour |  | `feature_roadmap.md:48` | Chunk-level metadata: page number, section title, chunk index, word/char counts (`Cake.Books.Chunk` schema; #62) |  |
| SPEC-1253 | current | behaviour |  | `feature_roadmap.md:49` | Structure-derived retrieval units for documentation: one retrievable per documentation entry (`ParsedDocument`; #27) |  |
| SPEC-1254 | planned | behaviour |  | `feature_roadmap.md:50` | Semantic chunking for books using headings/paragraph/list cues |  |
| SPEC-1255 | current | behaviour |  | `feature_roadmap.md:50` | current PDF chunking is one chunk per page (`Cake.Books.Pdf.Pipeline`) |  |
| SPEC-1256 | planned | behaviour |  | `feature_roadmap.md:51` | Configurable overlapping windows per index |  |
| SPEC-1257 | planned | behaviour |  | `feature_roadmap.md:52` | Chunking profiles per document type (long-form policy vs. code/API docs) |  |
| SPEC-1258 | planned | behaviour |  | `feature_roadmap.md:53` | LLM-fallback chunker for unstructured documents, with aggressive caching |  |
| SPEC-1259 | planned | behaviour |  | `feature_roadmap.md:54` | Multi-representation chunks: multiple embeddings per chunk (raw text + summary/entities) with query-time weighting |  |
| SPEC-1260 | current | behaviour | V | `feature_roadmap.md:58` | Cake makes it a pipeline stage. |  |
| SPEC-1261 | current | behaviour |  | `feature_roadmap.md:60` | Relevance-floor and chunk-ceiling filtering with dense 1..N prompt indices (`Prompt.prepare_context/2`) |  |
| SPEC-1262 | current | behaviour |  | `feature_roadmap.md:61` | Neighbor expansion around direct hits, with merged ranges and per-book deduplication (`Books.Retrieval`, `Cake.GDS.expand_with_neighbors/2`) |  |
| SPEC-1263 | current | behaviour |  | `feature_roadmap.md:62` | Cross-sub-question result deduplication when merging decomposed searches into one context (#239) |  |
| SPEC-1264 | current | behaviour |  | `feature_roadmap.md:63` | Struct-rendered prompt context via protocol, per retrievable type (`Cake.Promptable`) |  |
| SPEC-1265 | planned | behaviour |  | `feature_roadmap.md:64` | Formal `ContextBuilder` stage: near-duplicate removal by similarity, grouping by document, metadata/role attachment |  |
| SPEC-1266 | planned | behaviour |  | `feature_roadmap.md:65` | Per-document consolidation via extractive summarisation, with citation back-links to source chunks, plus a strict mode (exact chunks only) for high-risk queries |  |
| SPEC-1267 | planned | behaviour |  | `feature_roadmap.md:66` | Section-aware assembly: labelled buckets (definitions/procedures/examples) in the prompt scaffold |  |
| SPEC-1268 | planned | behaviour |  | `feature_roadmap.md:67` | Role annotation of chunks (facts, constraints, examples, history) with conflict-priority instructions |  |
| SPEC-1269 | current | behaviour |  | `feature_roadmap.md:75` | The per-turn flow is an explicit staged pipeline: decompose → search → select → prompt → generate → cite (`Conversation.run_turn/2`; #140, #141) |  |
| SPEC-1270 | current | behaviour |  | `feature_roadmap.md:76` | Structured JSON completion callback for machine-readable LLM outputs (`Generation.complete_json/3`; #234) |  |
| SPEC-1271 | planned | behaviour |  | `feature_roadmap.md:77` | Stock reasoning templates (evidence extraction, compare-and-contrast) with intermediate steps logged for analysis, hidden from end users |  |
| SPEC-1272 | planned | behaviour |  | `feature_roadmap.md:78` | Multi-stage retrieval planning with the plan as an explicit data structure and iterative retrieval |  |
| SPEC-1273 | current | constraint |  | `feature_roadmap.md:78` | decomposition today is single-shot, one fan-out per turn |  |
| SPEC-1274 | current | behaviour |  | `feature_roadmap.md:86` | Inline `[N]` citations parsed from responses, resolved against the chunk map, deduplicated, ordered (`Cake.Citations`, `Cake.Responses`; #67) |  |
| SPEC-1275 | current | constraint |  | `feature_roadmap.md:87` | Hallucinated citation markers (indices with no backing chunk) filtered out in post-processing (`Cake.Citations`) |  |
| SPEC-1276 | current | constraint |  | `feature_roadmap.md:88` | Generic citation data model — exactly `id`, `label`, `source_ref`, `preview`, `extras` — per retrievable type (`Cake.Citable` protocol) |  |
| SPEC-1277 | planned | non-functional |  | `feature_roadmap.md:89` | Basic answer/citation logging for offline inspection: which chunks retrieved, which cited, per turn |  |
| SPEC-1278 | planned | behaviour |  | `feature_roadmap.md:90` | LLM-as-judge faithfulness scorer over answer + retrieved context, binary safe/unsafe thresholds |  |
| SPEC-1279 | planned | behaviour |  | `feature_roadmap.md:91` | Citation-correctness evaluation and repair (CiteFix-style post-processing) |  |
| SPEC-1280 | planned | non-functional |  | `feature_roadmap.md:92` | Metamorphic tests in the evaluation suite |  |
| SPEC-1281 | planned | behaviour |  | `feature_roadmap.md:100` | Schema ingestion interface: metadata-aware filters from a table/API definition, joining structured results with text context |  |
| SPEC-1282 | planned | behaviour |  | `feature_roadmap.md:101` | Graph hooks for tenants with existing knowledge graphs |  |
| SPEC-1283 | planned | behaviour |  | `feature_roadmap.md:102` | Basic document-derived entity graph (entities + document IDs + links) |  |
| SPEC-1284 | planned | behaviour |  | `feature_roadmap.md:103` | Preferred-vocabulary configuration (logit bias over a small curated term list) |  |
| SPEC-1285 | current | behaviour |  | `feature_roadmap.md:107` | A conversation is a stateful process |  |
| SPEC-1286 | current | behaviour |  | `feature_roadmap.md:111` | Conversation as a stateful process: GenServer with a turn state machine, message history, accumulated citations and errors (`Cake.Conversation` + `Conversation.State`; #138–#141) |  |
| SPEC-1287 | current | behaviour |  | `feature_roadmap.md:112` | Follow-up turns reuse cached retrieval results instead of re-searching (`Cake.Conversation`) |  |
| SPEC-1288 | current | behaviour |  | `feature_roadmap.md:113` | Manual-selection mode: retrieve candidates, let the user choose documents, then generate (`manualask/2` + `select_docs/2`; #143) |  |
| SPEC-1289 | planned | behaviour |  | `feature_roadmap.md:114` | Conversation memory store and retrieval hook separate from the main KB, bounded (last N turns + summary) |  |
| SPEC-1290 | planned | behaviour |  | `feature_roadmap.md:115` | Long-term memory interface: timestamped, confidence-scored facts with cautious LLM-mediated updates |  |
| SPEC-1291 | planned | behaviour |  | `feature_roadmap.md:116` | Reference-resolution pipeline step: rewrite the raw query into a de-referenced query before retrieval |  |
| SPEC-1292 | current | behaviour |  | `feature_roadmap.md:124` | Item-level ingestion failures persisted with pipeline provenance and retried via sweep (`FailedIngest`, `Pipelines.detuple_with_logging/3`, `sweep/3`; #72, #76, #77). |  |
| SPEC-1293 | current | constraint |  | `feature_roadmap.md:124` | Failures are tagged with a per-run `run_id` so concurrent runs of the same source never count or retry each other's rows (#258/#265). |  |
| SPEC-1294 | current | behaviour |  | `feature_roadmap.md:125` | Per-result retrieval provenance: search conditions, backend and CAKE scores, decomposition traceability (`Search.Result`, `Search.Provenance`; #154, #238) |  |
| SPEC-1295 | planned | non-functional |  | `feature_roadmap.md:126` | Synthetic evaluation kit: generate queries + answers from a corpus, run them through pipelines, report recall/precision/faithfulness |  |
| SPEC-1296 | planned | non-functional |  | `feature_roadmap.md:127` | Human-validated subset mixed into synthetic eval sets |  |
| SPEC-1297 | planned | non-functional |  | `feature_roadmap.md:128` | Drift KPIs with alerting on deltas: context recall, answer faithfulness, user feedback rates |  |
| SPEC-1298 | planned | non-functional |  | `feature_roadmap.md:129` | Multi-turn evaluation (MTRAG-style) over conversation flows |  |
| SPEC-1299 | current | constraint | X | `feature_roadmap.md:135` | Pipelines are first-class: behaviour contracts per GDS, result tuples at every step, shared error-handling infrastructure (`Cake.Pipelines`, `Books.Pipeline`, `Documents.Pipeline`) |  |
| SPEC-1300 | current | constraint |  | `feature_roadmap.md:136` | Search layer decoupled from ingestion contexts via `:search_collections` config; boundaries compiler-enforced (#192, #214) |  |
| SPEC-1301 | current | non-functional |  | `feature_roadmap.md:137` | Collaborator modules injected as opts/config for Mox substitution throughout (embeddings, generation, responses, decomposition, backend) |  |
| SPEC-1302 | planned | behaviour |  | `feature_roadmap.md:138` | Declarative pipeline configuration (YAML/JSON) so retrieval recipes are config, not code |  |
| SPEC-1303 | planned | behaviour |  | `feature_roadmap.md:139` | OpenSearch document schema extended for multiple vector fields per chunk (raw, summary, entities) |  |
| SPEC-1304 | planned | constraint |  | `feature_roadmap.md:140` | Conversation memory split into its own index/store with a clean API boundary to corpus retrieval |  |
| SPEC-1305 | planned | behaviour |  | `feature_roadmap.md:141` | Tenant concept: per-tenant indices, retrieval recipes, and configuration |  |
| SPEC-1306 | current | constraint |  | `feature_roadmap.md:141` | today the app is single-endpoint with fixed collection names |  |
| SPEC-1307 | planned | behaviour | V | `feature_roadmap.md:147` | Learn per-tenant hybrid fusion weights from minimal user feedback (clicks, ratings) |  |
| SPEC-1308 | planned | behaviour | V | `feature_roadmap.md:148` | Re-rank chunk groups (whole documents/sections) rather than individual chunks |  |
| SPEC-1309 | planned | behaviour | V | `feature_roadmap.md:148` | multi-objective re-ranking (relevance + recency + access control) |  |
| SPEC-1310 | planned | behaviour | V | `feature_roadmap.md:149` | Graph-aware re-rankers that treat a document and its graph neighbours as one unit |  |
| SPEC-1311 | planned | behaviour | V | `feature_roadmap.md:150` | Multi-embedding query expansion in a learned semantic space |  |
| SPEC-1312 | planned | behaviour | V | `feature_roadmap.md:150` | retrieval-grounded expansion re-scoring |  |
| SPEC-1313 | planned | behaviour | V | `feature_roadmap.md:151` | A customer-facing chunking evaluation lab: upload a corpus, compare chunking configurations side by side with metrics |  |
| SPEC-1314 | planned | non-functional | V | `feature_roadmap.md:152` | Published research artifacts: a "Cake Retrieval Study" (neural sparse vs. BM25 hybrids on enterprise corpora) and "Multi-Representation Chunking for Enterprise RAG with OpenSearch" |  |
| SPEC-1315 | planned | behaviour | V | `feature_roadmap.md:153` | Evolve from RAG framework toward a RAG substrate for enterprise systems, plugging into existing schemas and graphs |  |
| SPEC-1316 | planned | non-functional | V | `feature_roadmap.md:154` | Position conversation-aware RAG and built-in evaluation as the core product story |  |
| SPEC-1317 | planned | behaviour | V | `feature_roadmap.md:155` | Auto-suggest preferred-vocabulary lists from a tenant's corpus |  |
| SPEC-1318 | planned | non-functional | V | `feature_roadmap.md:156` | Framework-level drift dashboards per corpus, tenant, and model version |  |
| SPEC-1319 | current | behaviour |  | `cake_security_overview.pdf:6` | CAKE is a document Q&A system. |  |
| SPEC-1320 | current | behaviour |  | `cake_security_overview.pdf:6` | Your team uploads PDF manuals, CAKE indexes them, and |  |
| SPEC-1321 | current | behaviour |  | `cake_security_overview.pdf:7` | your technicians ask questions and get answers with citations back to the source material. |  |
| SPEC-1322 | current | behaviour |  | `cake_security_overview.pdf:10` | Your team uploads documents through CAKE's web interface. |  |
| SPEC-1323 | current | constraint |  | `cake_security_overview.pdf:10-11` | Thoth Software does not access your network — no VPN, no drive mounts, no admin credentials. You push to us; we don't pull. |  |
| SPEC-1324 | current | behaviour |  | `cake_security_overview.pdf:12-13` | During upload, document text is sent to the OpenAI Embeddings API to generate searchable representations, then stored in CAKE's search index. |  |
| SPEC-1325 | current | behaviour |  | `cake_security_overview.pdf:13-14` | When a user asks a question, the question and relevant passages are sent to OpenAI's API to generate an answer. |  |
| SPEC-1326 | current | non-functional |  | `cake_security_overview.pdf:14-15` | All transmission is over HTTPS/TLS. |  |
| SPEC-1327 | rejected | constraint | X | `cake_security_overview.pdf:15` | Original PDF files are not retained after processing. | spec owner, 2026-12-08: wrong — uploaded PDFs are persisted (README "raw data first") |
| SPEC-1328 | current | non-functional | X | `cake_security_overview.pdf:16-17` | CAKE is single-tenant. Your data is isolated in its own database and search index. No other customer can query against it. |  |
| SPEC-1329 | current | non-functional |  | `cake_security_overview.pdf:20` | CAKE uses the OpenAI API (the enterprise tier, not consumer ChatGPT). |  |
| SPEC-1330 | current | non-functional | X | `cake_security_overview.pdf:26` | CAKE runs on Fly.io (US data centers, SOC 2 Type II certified). |  |
| SPEC-1331 | current | non-functional | X | `cake_security_overview.pdf:26-27` | Three components: a Phoenix web application, PostgreSQL database, and OpenSearch index |  |
| SPEC-1332 | current | non-functional | V | `cake_security_overview.pdf:27-28` | all encrypted at rest and in transit. |  |
| SPEC-1333 | current | non-functional | V | `cake_security_overview.pdf:31-32` | Contract termination: All stored data exported in standard format and permanently deleted within 30 days. |  |
| SPEC-1334 | current | non-functional |  | `cake_security_overview.pdf:33-34` | Compensating controls: single-tenant architecture, encryption in transit and at rest |  |
| SPEC-1335 | retired | behaviour | S | `investigation-log.md:15` | a supervisor child spec with `restart: :temporary` | source file removed |
| SPEC-1336 | retired | constraint | S | `investigation-log.md:16` | `{:ok, pid}` or `{:error, %KeyError{key: :gds, term: opts}}` \| validates `:gds` before spawning | source file removed |
| SPEC-1337 | retired | behaviour | S | `investigation-log.md:17` | same as `start_link/1` \| non-linked variant | source file removed |
| SPEC-1338 | retired | behaviour | S | `investigation-log.md:18` | asserts `{:ok, gds}` via `fetch_gds/1` | source file removed |
| SPEC-1339 | retired | behaviour | SX | `investigation-log.md:19` | `ask/2` \| `(pid(), String.t()) :: :ok` \| `:ok` (always, synchronously) \| `GenServer.cast` — fire-and-forget | source file removed |
| SPEC-1340 | retired | behaviour | S | `investigation-log.md:20` | logging-only helper, not part of the turn flow | source file removed |
| SPEC-1341 | retired | behaviour | S | `investigation-log.md:24` | `handle_call(:search_results, ...)` — returns the list of scored results. | source file removed |
| SPEC-1342 | retired | behaviour | S | `investigation-log.md:25` | non-empty: logs `"search_results requested by <pid>, returning N chunks"` and returns them. | source file removed |
| SPEC-1343 | retired | behaviour | S | `investigation-log.md:26` | empty: logs `"search_results requested but none available yet"` and returns `[]`. | source file removed |
| SPEC-1344 | retired | behaviour | S | `investigation-log.md:27` | `handle_call(:chunk_map, ...)` — returns `state.chunk_map`. | source file removed |
| SPEC-1345 | retired | behaviour | S | `investigation-log.md:28` | `handle_call(:citations, ...)` — returns `state.citations`. | source file removed |
| SPEC-1346 | retired | behaviour | S | `investigation-log.md:29` | `handle_call(:inspect, ...)` — returns the full state map. | source file removed |
| SPEC-1347 | retired | constraint | S | `investigation-log.md:31` | None of these are currently consumed by production code | source file removed |
| SPEC-1348 | retired | behaviour | SX | `investigation-log.md:38` | `[]` — first turn. Runs `run_first_turn/2` (embed + search + LLM + responses). | source file removed |
| SPEC-1349 | retired | behaviour | S | `investigation-log.md:39` | non-empty — subsequent turn. Runs `run_subsequent_turn/3` (skips embed + search, reuses prior `search_results`). | source file removed |
| SPEC-1350 | retired | behaviour | SX | `investigation-log.md:41` | Both clauses, on success, `send(state.reply_to, {:convo_response, response, citations})`; on failure, `send(state.reply_to, {:convo_error, error})` and push the error onto `state.errors`. | source file removed |
| SPEC-1351 | retired | behaviour | SX | `investigation-log.md:47` | Every field is a map key (no struct). | source file removed |
| SPEC-1352 | retired | behaviour | S | `investigation-log.md:51` | `search` \| module \| **required** via `opts.search` \| injected collaborator | source file removed |
| SPEC-1353 | retired | behaviour | SX | `investigation-log.md:52` | `reply_to` \| pid \| **required** via `opts.reply_to` | source file removed |
| SPEC-1354 | retired | behaviour | S | `investigation-log.md:53` | `embedder` \| String.t() (model name) \| **required** via `opts.embedder` \| passed to `Cake.Embeddings.embed/3` | source file removed |
| SPEC-1355 | retired | behaviour | S | `investigation-log.md:54` | `response_model` \| String.t() (model name) \| **required** via `opts.response_model` | source file removed |
| SPEC-1356 | retired | behaviour | S | `investigation-log.md:55` | `provider` \| atom \| **required** via `opts.provider` \| passed to `Cake.Embeddings.embed/3` | source file removed |
| SPEC-1357 | retired | behaviour | S | `investigation-log.md:56` | `responses` \| module \| `Cake.Responses` \| injected collaborator | source file removed |
| SPEC-1358 | retired | behaviour | S | `investigation-log.md:57` | `generation` \| module \| `Cake.Generation.OpenAI` \| injected collaborator | source file removed |
| SPEC-1359 | retired | constraint | S | `investigation-log.md:58` | `gds` \| module \| **required** (KeyError otherwise) \| validated by `fetch_gds/1` | source file removed |
| SPEC-1360 | retired | behaviour | SX | `investigation-log.md:59` | `search_results` \| list of `{struct, scores}` tuples \| `[]` \| populated on first successful turn | source file removed |
| SPEC-1361 | retired | behaviour | S | `investigation-log.md:60` | `message_history` \| list of alternating `[question, response, question, response, ...]` strings | source file removed |
| SPEC-1362 | retired | behaviour | S | `investigation-log.md:61` | `chunk_map` \| `%{pos_integer() => Cake.Citable.metadata()}` \| `%{}` \| populated by `Cake.Responses.process/3` (via `Result`) | source file removed |
| SPEC-1363 | retired | behaviour | S | `investigation-log.md:62` | `citations` \| `[Cake.Responses.Result.citation()]` \| `[]` \| populated by `Cake.Responses.process/3` | source file removed |
| SPEC-1364 | retired | behaviour | S | `investigation-log.md:63` | `errors` \| list of error tuples \| `[]` \| prepended on failed turns | source file removed |
| SPEC-1365 | retired | behaviour | S | `investigation-log.md:71` | `ask(pid, question)` → `GenServer.cast(pid, {:question, question})` → returns `:ok` immediately. | source file removed |
| SPEC-1366 | retired | behaviour | SX | `investigation-log.md:74` | `Cake.Embeddings.embed(state.provider, %{input: question}, state.embedder)` — **direct module call**, not via an injected module. | source file removed |
| SPEC-1367 | retired | behaviour | S | `investigation-log.md:75` | `state.search.search_chunks_with_context(:hybrid, question, embedding, Cake.Search.OpenSearch.default_expand_offset(), gds: state.gds)` — via the injected `:search` opt. | source file removed |
| SPEC-1368 | retired | behaviour | S | `investigation-log.md:76` | `Cake.Search.score_results/2` → `Cake.Search.normalize_and_combine/1` → `Cake.Search.sort_by_relevance/1`. Pure. | source file removed |
| SPEC-1369 | retired | behaviour | S | `investigation-log.md:78` | `Cake.Prompt.prepare_context(scored_results)` → `{indexed_chunks, _context_quality}`. Pure. | source file removed |
| SPEC-1370 | retired | behaviour | S | `investigation-log.md:79` | History is the empty list on turn 1. | source file removed |
| SPEC-1371 | retired | behaviour | SX | `investigation-log.md:80` | `state.generation.complete(messages, state.response_model)` — **2-arg call** | source file removed |
| SPEC-1372 | retired | behaviour | S | `investigation-log.md:81` | `state.responses.process(response, indexed_chunks, [])` produces a `Cake.Responses.Result`. | source file removed |
| SPEC-1373 | retired | behaviour | S | `investigation-log.md:82` | Updates state: `search_results: scored_results`, `message_history: [question, response]`, `chunk_map: result.chunk_map`, `citations: result.citations`. | source file removed |
| SPEC-1374 | retired | behaviour | S | `investigation-log.md:90` | **No embedding, no search.** Reuses `state.search_results` as-is. | source file removed |
| SPEC-1375 | retired | behaviour | S | `investigation-log.md:92` | `Cake.Prompt.build(indexed_chunks, question, state.message_history)` — history now threaded in. | source file removed |
| SPEC-1376 | retired | behaviour | S | `investigation-log.md:94` | state update is `message_history: state.message_history ++ [question, response]` (append, not prepend), and `chunk_map`/`citations` are overwritten with the new turn's values. | source file removed |
| SPEC-1377 | retired | behaviour | S | `investigation-log.md:99` | The inner reason is forwarded as-is — no double wrap. | source file removed |
| SPEC-1378 | retired | behaviour | S | `investigation-log.md:100` | `generation.complete/2` returning `{:error, _}`: returned from the `case` in `run_first_turn/2` / `run_subsequent_turn/3`. Same downstream handling. | source file removed |
| SPEC-1379 | retired | behaviour | S | `investigation-log.md:101` | If `Cake.Responses.process/3` raises, it will crash the GenServer (no catch). | source file removed |
| SPEC-1380 | retired | behaviour | S | `investigation-log.md:109` | `response` — the `Result.final_text` string (post-renumbering, post-formatting). | source file removed |
| SPEC-1381 | retired | behaviour | S | `investigation-log.md:110` | `citations` — a list of citation maps per `Cake.Responses.Result.citation/0`: | source file removed |
| SPEC-1382 | retired | behaviour | S | `investigation-log.md:113` | old_index: pos_integer(), | source file removed |
| SPEC-1383 | retired | behaviour | S | `investigation-log.md:114` | # first-appearance-renumbered, 1-based | source file removed |
| SPEC-1384 | retired | behaviour | S | `investigation-log.md:115` | # stable unique id from Citable | source file removed |
| SPEC-1385 | retired | behaviour | S | `investigation-log.md:118` | source_ref: String.t() \| nil, | source file removed |
| SPEC-1386 | retired | behaviour | S | `investigation-log.md:119` | # GDS-specific: for Chunk it's %{book_title, page_number, section_title, chunk_index} | source file removed |
| SPEC-1387 | retired | behaviour | S | `investigation-log.md:123` | The `chunk_preview` / preview length is **200 characters** per `Cake.Citable` impl for `Cake.Books.Chunk` (`@preview_length 200`). | source file removed |
| SPEC-1388 | retired | behaviour | SX | `investigation-log.md:125` | Citation list is sorted by `new_index` ascending (per `Cake.Responses.renumber_citations/1`). | source file removed |
| SPEC-1389 | retired | behaviour | S | `investigation-log.md:129` | `book_title`, `page_number`, `section_title`, `chunk_index` live under `extras`. | source file removed |
| SPEC-1390 | retired | behaviour | S | `investigation-log.md:130` | `chunk_preview` is **not** a separate field — it is the top-level `preview` field. | source file removed |
| SPEC-1391 | retired | constraint | S | `investigation-log.md:136` | There is no polling. | source file removed |
| SPEC-1392 | retired | behaviour | SX | `investigation-log.md:138` | `CakeWeb.ChatLive` calls `Cake.Conversation.start(opts)` with `reply_to: self()` | source file removed |
| SPEC-1393 | retired | behaviour | SX | `investigation-log.md:139` | No `Process.send_after`, no timer, no periodic poll. It's a push model via `send/2`. | source file removed |
| SPEC-1394 | retired | constraint | S | `investigation-log.md:141` | but **no production consumer calls them**. | source file removed |
| SPEC-1395 | retired | behaviour | S | `investigation-log.md:157` | `search.search_chunks_with_context/5` returns `{:error, reason}`: | source file removed |
| SPEC-1396 | retired | behaviour | S | `investigation-log.md:159` | `handle_cast/2` first-turn error branch: `send(reply_to, {:convo_error, error})`, push onto `state.errors`. | source file removed |
| SPEC-1397 | retired | behaviour | S | `investigation-log.md:163` | `Cake.Embeddings.embed/3` returns `{:error, String.t()}`. | source file removed |
| SPEC-1398 | retired | non-functional | SX | `investigation-log.md:165` | **But this flow is currently impossible to exercise in tests without a production change** | source file removed |
| SPEC-1399 | retired | behaviour | S | `investigation-log.md:170` | Returned from `case` → bubbles out of `run_first_turn/2` / `run_subsequent_turn/3` as `{:error, reason}`. | source file removed |
| SPEC-1400 | retired | behaviour | S | `investigation-log.md:175` | `scored_results == []` is a valid success. | source file removed |
| SPEC-1401 | retired | behaviour | S | `investigation-log.md:175` | `Cake.Prompt.prepare_context([])` returns `{[], :none}`. | source file removed |
| SPEC-1402 | retired | behaviour | S | `investigation-log.md:175` | `Cake.Prompt.build([], question, history)` dispatches to a different clause that uses `system_message_no_context()` (a no-context prompt). | source file removed |
| SPEC-1403 | retired | behaviour | S | `investigation-log.md:175` | LLM is still called. Result is still processed. No short-circuit. | source file removed |
| SPEC-1404 | retired | behaviour | S | `investigation-log.md:179` | If the LLM returns text with no `[N]` markers, `Cake.Responses.process/3` returns a `Result` with `citations: []`. | source file removed |
| SPEC-1405 | retired | behaviour | S | `investigation-log.md:183` | Given `restart: :temporary`, the supervisor does **not** restart. | source file removed |
| SPEC-1406 | retired | behaviour | S | `investigation-log.md:189` | `state.message_history` is a flat list of alternating `[question_1, response_1, question_2, response_2, ...]` strings (not structs). | source file removed |
| SPEC-1407 | retired | behaviour | S | `investigation-log.md:190` | On first turn, history initialized to `[question, response]`. | source file removed |
| SPEC-1408 | retired | behaviour | S | `investigation-log.md:191` | On subsequent turns, history is **appended**: `state.message_history ++ [question, response]`. | source file removed |
| SPEC-1409 | retired | behaviour | S | `investigation-log.md:192` | which chunks it pairwise (`Enum.chunk_every(2, 2, :discard)`) and keeps the most recent 5 exchanges (`Enum.take(-5)`). | source file removed |
| SPEC-1410 | retired | constraint | S | `investigation-log.md:193` | History is threaded **only to the prompt**. It is not passed to the cluster / search. | source file removed |
| SPEC-1411 | retired | behaviour | SX | `investigation-log.md:200` | a second `ask/2` arriving while the first is in progress queues in the GenServer's mailbox and does not start until the first `handle_cast/2` returns. | source file removed |
| SPEC-1412 | retired | behaviour | SX | `investigation-log.md:201` | No tasks are spawned. No async pattern. `handle_call` reads are blocked for the duration of an in-flight `handle_cast`. | source file removed |
| SPEC-1413 | retired | behaviour | S | `investigation-log.md:202` | the eventual result arrives as a message to `reply_to`. | source file removed |
| SPEC-1414 | retired | behaviour | S | `investigation-log.md:212` | `Cake.Generation.Behaviour` declares the callback as 3-arity: `complete(messages, model, opts)`. | source file removed |
| SPEC-1415 | retired | behaviour | S | `investigation-log.md:212` | so both `complete/2` and `complete/3` exist on the impl. | source file removed |
| SPEC-1416 | retired | non-functional | S | `investigation-log.md:212` | `Cake.Generation.Mock` (defined via `Mox.defmock(..., for: Cake.Generation)`) only exposes the arity the behaviour declares — `complete/3`. | source file removed |
| SPEC-1417 | retired | behaviour | SX | `investigation-log.md:214` | `Cake.Conversation` calls `state.generation.complete(messages, state.response_model)` — **2 args, not 3**. | source file removed |
| SPEC-1418 | retired | behaviour | SX | `investigation-log.md:226` | `Cake.Conversation` calls `Cake.Embeddings.embed(provider, %{input: question}, embedder)` **directly** — not via an injected module. | source file removed |
| SPEC-1419 | retired | behaviour | S | `investigation-log.md:226` | `Cake.Embeddings` in turn calls `Req.post/1` directly (no `:plug` option). | source file removed |
| SPEC-1420 | retired | behaviour | S | `investigation-log.md:250` | `Cake.Books.Chunk` has a `chunk_index` integer field and `Cake.Citable` surfaces it under `extras`. | source file removed |
| SPEC-1421 | retired | non-functional | S | `investigation-log.md:256` | `mix.exs` has `mox ~> 1.2.0` and `ex_machina ~> 2.8`. | source file removed |
| SPEC-1422 | retired | non-functional | S | `investigation-log.md:257` | `test/support/mocks.ex` already defines `Cake.Embeddings.Mock`, `Cake.Search.Mock`, `Cake.Generation.Mock`, `Cake.Responses.Mock`. | source file removed |
| SPEC-1423 | retired | non-functional | S | `investigation-log.md:258` | `test/support/fixture_gds.ex` — in-memory `Cake.GDS` impl with call recording. | source file removed |
| SPEC-1424 | retired | non-functional | S | `investigation-log.md:258` | `FixtureGDS.Record` does NOT implement `Cake.Promptable`. | source file removed |
| SPEC-1425 | retired | non-functional | S | `investigation-log.md:259` | `Cake.Test.StubChunk` has `Citable` only, not `Promptable`. | source file removed |
| SPEC-1426 | retired | non-functional | S | `investigation-log.md:260` | `test/test_helper.exs` sets `skip_opensearch: true` and runs `ExUnit.start()`. | source file removed |
| SPEC-1427 | retired | non-functional | S | `investigation-log.md:261` | `Cake.DataCase` sets up SQL sandbox; use with `async: true` is supported. | source file removed |
| SPEC-1428 | retired | non-functional | S | `investigation-log.md:262` | Existing `test/cake/conversation_test.exs` exercises `start_link/1` validation only — `:gds` opt. | source file removed |
| SPEC-3117 | current | behaviour |  | `feature_roadmap.md:29` | `Cake.Search` takes the mode as a required argument, and both callers in `lib/` pass `:hybrid` | added 2026-12-08 with the #436 corrections |
| SPEC-3118 | current | behaviour |  | `docs/architecture/ingestion.md:31` | only `ingest/4`'s stages write it, so a book whose last failing chunk a sweep's `retry/4` later embeds and indexes still reads `failed` | added 2026-12-08 with the #436 corrections |
| SPEC-3119 | current | non-functional |  | `.claude/rules/test-conventions.md:13` | exposing `*_fixture/1` helpers that insert through the context, or through the schema's changeset where the context has no create function (`Cake.BooksFixtures`, `Cake.ParsedDocumentFixtures`) | added 2026-12-08 with the #436 corrections |
| SPEC-3121 | current | non-functional |  | `CLAUDE.md:59` | It runs compile `--force --warnings-as-errors`, `format --check-formatted`, `credo --strict` and `cake.trace` in the dev env (where the `boundary` compiler runs), then `test --exclude integration` in the test env, and stops at the first failure. | added 2026-12-08, replaces SPEC-0080 |
| SPEC-3122 | current | behaviour |  | `docs/architecture/inventories.md:14` | `Mix.Tasks.Precommit`, `Mix.Tasks.Hooks.Install` and `Mix.Tasks.Cake.Trace` with no deps, `Mix.Tasks.Cake.Nif.Check` depending on `Cake`. | added 2026-12-08, replaces SPEC-0135 |
| SPEC-3124 | current | constraint |  | `README.md:122` | Every module under `lib/`, and every public function written in its source, names the spec fragments it implements, in its doc metadata: `@moduledoc trace: [...]` and `@doc trace: [...]`. | added 2026-12-08 |
| SPEC-3125 | current | constraint |  | `README.md:122` | The IDs are rows of `docs/spec/fragments.md`, the register. | added 2026-12-08 |
| SPEC-3126 | current | constraint |  | `README.md:122` | An ID is never reused; a fragment whose source is gone is `retired`, and one the spec owner overruled is `rejected`. | added 2026-12-08 |
| SPEC-3127 | current | constraint |  | `README.md:122` | Code may trace only to `current` and `planned` fragments. | added 2026-12-08 |
| SPEC-3128 | current | behaviour |  | `README.md:122` | `mix cake.trace` checks all of this (CLAUDE.md, "Quality Gates"), and its moduledoc defines the exemptions: generated functions, framework callbacks, derived protocol implementations, and items marked `trace_exempt: :scaffolding` or `trace_exempt: :needs_spec`. | added 2026-12-08 |
| SPEC-3129 | current | constraint |  | `README.md:126` | These seven public functions have no fragment, and are exempt with `@doc trace_exempt: :needs_spec` until they get one. | added 2026-12-08 |
| SPEC-3130 | current | non-functional |  | `CLAUDE.md:67` | \| `mix cake.trace` (in `mix precommit` too) \| | added 2026-12-08 |
| SPEC-3151 | retired | constraint |  | `README.md:122` | It also checks that each current or planned fragment still quotes its source: the quote must be on the lines its `path:line` cites, whitespace aside. | 2026-12-09: the quote check reads the whole file now; see SPEC-3178 |
| SPEC-3152 | retired | constraint |  | `README.md:122` | The security overview PDF's 15 current fragments are the exception, counted as unchecked, because their line numbers are those of `pdftotext`. | 2026-12-09: reworded when the quote check stopped reading line numbers; see SPEC-3181 |
| SPEC-3153 | retired | non-functional |  | `CLAUDE.md:67` | and every such fragment's quote is on the line it cites | 2026-12-09: reworded when the quote check stopped reading line numbers; see SPEC-3180 |
| SPEC-3165 | retired | behaviour |  | `README.md:122` | When an edit only moves quoted lines, `mix cake.trace --reanchor` rewrites each such fragment's `path:line` where exactly one run of lines in the same file holds its quote, and lists the fragments it cannot place. | 2026-12-09: `mix cake.trace --reanchor` removed: the quote check no longer reads line numbers, so nothing needs moving |
| SPEC-3166 | retired | non-functional |  | `CLAUDE.md:67` | run `mix cake.trace --reanchor`, which moves the fragment's `path:line` where exactly one place in the file holds its quote | 2026-12-09: `mix cake.trace --reanchor` removed: the quote check no longer reads line numbers, so nothing needs moving |
| SPEC-3178 | current | constraint |  | `README.md:122` | It also checks that each current or planned fragment still quotes its source: the quote must be somewhere in the file its source names, whitespace aside. | added 2026-12-09, replaces SPEC-3151 |
| SPEC-3179 | current | constraint |  | `README.md:122` | The line number is where the quote was when the fragment was registered, a hint for the reader that the check does not read, so an edit that only moves a quoted line needs no change to the register. | added 2026-12-09 |
| SPEC-3180 | current | non-functional |  | `CLAUDE.md:67` | and every such fragment's quote is still in the file it cites | added 2026-12-09, replaces SPEC-3153 |
| SPEC-3181 | current | constraint |  | `README.md:122` | The security overview PDF's 15 current fragments are the exception, counted as unchecked, because the check reads text files and does not run `pdftotext`. | added 2026-12-09, replaces SPEC-3152 |
| SPEC-3197 | current | non-functional |  | `.claude/rules/test-conventions.md:20` | `deadlock_with/3` closes a deadlock cycle around the request under test, by taking one value, waiting (in a task of its own, since its connection is busy holding that value) until the request is blocked on it, and then taking one the request holds, so that Postgres ends the request and not it | added 2026-12-18 |
| SPEC-3198 | current | non-functional |  | `.claude/rules/test-conventions.md:20` | `Cake.AccountsConcurrencyPropertyTest`, `CakeWeb.UserSessionControllerConcurrencyTest` and `CakeWeb.UserFormsConcurrencyTest` are the three. | added 2026-12-18, replaces SPEC-1093 |
| SPEC-3199 | current | behaviour |  | `docs/architecture/web.md:27` | `:password` at `/admin/users/:id/password` (a new password and nothing else; `Cake.Accounts.set_user_password/2`) | added 2026-12-19, replaces SPEC-0619 |
| SPEC-3200 | current | behaviour |  | `docs/architecture/web.md:45` | The token from the reset mail, which the form hands back to `Cake.Accounts.reset_user_password/3` when it is submitted: a link another change has ended by then is refused, as one that was never good is. | added 2026-12-19 |
| SPEC-3202 | current | behaviour |  | `docs/architecture/web.md:33` | `end_other_live_sessions/1` is the same but for the page that calls it, which is what a user changing their own password on the settings page needs, that page having to stay to post its form to the log-in action | added 2026-12-20, replaces SPEC-0645 |
| SPEC-3203 | current | behaviour |  | `docs/architecture/web.md:33` | a password reset by the mailed link ends the sessions without either, the user having no page of their own open to keep | added 2026-12-20, replaces SPEC-0645 |

## LawSpec laws

| ID | Status | Kind | Flags | Source | Quote |
|---|---|---|---|---|---|
| SPEC-1429 | current | behaviour |  | `lawspec/laws/candidates.lawspec:325` | \|candidates are grouped by document, in first-seen order\| |
| SPEC-1430 | current | behaviour |  | `lawspec/laws/candidates.lawspec:367` | \|every group is one document's candidates\| |
| SPEC-1431 | current | behaviour |  | `lawspec/laws/candidates.lawspec:380` | \|flattening the groups gives a permutation of the input\| |
| SPEC-1432 | current | behaviour |  | `lawspec/laws/candidates.lawspec:395` | \|all chunk ids are every candidate's id, group after group\| |
| SPEC-1433 | current | behaviour |  | `lawspec/laws/candidates.lawspec:428` | \|a selection expands to its documents' chunk ids, in selection order\| |
| SPEC-1434 | current | behaviour |  | `lawspec/laws/candidates.lawspec:473` | \|selecting every document gives every chunk id\| |
| SPEC-1435 | current | behaviour |  | `lawspec/laws/candidates.lawspec:486` | \|an empty selection gives no chunk ids\| |
| SPEC-1436 | current | behaviour |  | `lawspec/laws/candidates.lawspec:497` | \|expansion distributes over appending selections\| |
| SPEC-1437 | current | behaviour |  | `lawspec/laws/candidates.lawspec:521` | \|the summary's title is the first candidate's book title, or its label\| |
| SPEC-1438 | current | behaviour |  | `lawspec/laws/candidates.lawspec:556` | \|the summary's preview is the first candidate's, cut to 100 characters\| |
| SPEC-1439 | current | behaviour |  | `lawspec/laws/candidates.lawspec:593` | \|the page label spans the group's page numbers\| |
| SPEC-1440 | current | behaviour |  | `lawspec/laws/candidates.lawspec:676` | \|candidates on one page share a single-page label\| |
| SPEC-1441 | current | behaviour |  | `lawspec/laws/candidates.lawspec:701` | \|every candidate has a document, whatever its id\| |
| SPEC-1442 | current | behaviour |  | `lawspec/laws/citations.lawspec:167` | \|valid citations come in first-appearance order with their metadata\| |
| SPEC-1443 | current | behaviour |  | `lawspec/laws/citations.lawspec:202` | \|hallucinated indices come in first-appearance order\| |
| SPEC-1444 | current | behaviour |  | `lawspec/laws/citations.lawspec:221` | \|extract is total and deterministic\| |
| SPEC-1445 | current | behaviour |  | `lawspec/laws/citations.lawspec:233` | \|leading zeros do not change the index\| |
| SPEC-1446 | current | behaviour |  | `lawspec/laws/citations.lawspec:268` | \|[0] is always hallucinated against a prompt map\| |
| SPEC-1447 | current | behaviour |  | `lawspec/laws/decomposition.lawspec:201` | \|plain sub-questions become dependency-free entries\| |
| SPEC-1448 | current | behaviour |  | `lawspec/laws/decomposition.lawspec:229` | \|the question index is dense and positional\| |
| SPEC-1449 | current | behaviour |  | `lawspec/laws/decomposition.lawspec:243` | \|the strategy is sequential exactly when a dependency exists\| |
| SPEC-1450 | current | behaviour |  | `lawspec/laws/decomposition.lawspec:274` | \|dependency cycles are rejected\| |
| SPEC-1451 | current | behaviour |  | `lawspec/laws/decomposition.lawspec:293` | \|dependencies outside the sub-questions are rejected\| |
| SPEC-1452 | current | behaviour |  | `lawspec/laws/decomposition.lawspec:322` | \|a sub-question cannot depend on itself\| |
| SPEC-1453 | current | behaviour |  | `lawspec/laws/decomposition.lawspec:336` | \|every sub-question resolves exactly once\| |
| SPEC-1454 | current | behaviour |  | `lawspec/laws/decomposition.lawspec:348` | \|dependencies resolve first\| |
| SPEC-1455 | current | behaviour |  | `lawspec/laws/decomposition.lawspec:359` | \|the smallest ready sub-question resolves next\| |
| SPEC-1456 | current | behaviour |  | `lawspec/laws/decomposition.lawspec:389` | \|flat decompositions resolve in positional order\| |
| SPEC-1457 | current | behaviour |  | `lawspec/laws/fakes.lawspec:21` | \|metadata survives protocol dispatch\| |
| SPEC-1458 | current | behaviour |  | `lawspec/laws/fakes.lawspec:44` | \|metadata has exactly the five contract keys\| |
| SPEC-1459 | current | behaviour |  | `lawspec/laws/fakes.lawspec:56` | \|prompt context is the text the fake was given\| |
| SPEC-1460 | current | behaviour |  | `lawspec/laws/generation.lawspec:206` | \|a successful completion never has empty text\| |
| SPEC-1461 | current | behaviour |  | `lawspec/laws/generation.lawspec:237` | \|usage token counts are never negative\| |
| SPEC-1462 | current | behaviour |  | `lawspec/laws/generation.lawspec:275` | \|the finish reason is a documented one\| |
| SPEC-1463 | current | behaviour |  | `lawspec/laws/generation.lawspec:313` | \|parsed JSON fits the schema that was asked for\| |
| SPEC-1464 | current | behaviour |  | `lawspec/laws/generation.lawspec:625` | \|a lawful scripted completion comes back unchanged\| |
| SPEC-1465 | current | behaviour |  | `lawspec/laws/generation.lawspec:664` | \|lawful scripted JSON comes back when it fits the schema\| |
| SPEC-1466 | current | behaviour |  | `lawspec/laws/generation.lawspec:700` | \|a scripted failure comes back as the failure\| |
| SPEC-1467 | current | behaviour |  | `lawspec/laws/generation.lawspec:718` | \|a scripted completion with no text is an empty response\| |
| SPEC-1468 | current | behaviour |  | `lawspec/laws/generation.lawspec:738` | \|scripted replies are answered in order, one per request\| |
| SPEC-1469 | current | behaviour |  | `lawspec/laws/generation.lawspec:757` | \|each request is one call of the operation asked for\| |
| SPEC-1470 | current | behaviour |  | `lawspec/laws/prompt_context.lawspec:250` | \|prepared context is bounded, numbered from 1, and none only when empty\| |
| SPEC-1471 | current | behaviour |  | `lawspec/laws/prompt_context.lawspec:282` | \|prepared context is the first max_chunks results at or above the floor\| |
| SPEC-1472 | current | behaviour |  | `lawspec/laws/prompt_context.lawspec:361` | \|a result with no relevance score never passes the floor\| |
| SPEC-1473 | current | behaviour |  | `lawspec/laws/prompt_context.lawspec:415` | \|with no options the ceiling is ten chunks and the floor is 0.30\| |
| SPEC-1474 | current | behaviour |  | `lawspec/laws/prompt_context.lawspec:442` | \|a formatted chunk is its index in brackets, then its prompt context\| |
| SPEC-1475 | current | behaviour |  | `lawspec/laws/prompt_context.lawspec:464` | \|history is the last five complete exchanges, oldest first\| |
| SPEC-1476 | current | behaviour |  | `lawspec/laws/prompt_context.lawspec:515` | \|a prompt with context is the context, the recent history, the question\| |
| SPEC-1477 | current | behaviour |  | `lawspec/laws/prompt_context.lawspec:547` | \|a prompt with no context says so, then the recent history, the question\| |
| SPEC-1478 | current | behaviour |  | `lawspec/laws/prompt_context.lawspec:573` | \|the context block lists the formatted chunks in order\| |
| SPEC-1479 | current | behaviour |  | `lawspec/laws/prompt_drivers.lawspec:760` | \|a token estimate is the length over four, rounded up\| |
| SPEC-1480 | current | behaviour |  | `lawspec/laws/prompt_drivers.lawspec:805` | \|the surviving pairs are the newest that fit the budget\| |
| SPEC-1481 | current | behaviour |  | `lawspec/laws/prompt_drivers.lawspec:858` | \|no longer run of the newest pairs would fit\| |
| SPEC-1482 | current | behaviour |  | `lawspec/laws/prompt_drivers.lawspec:881` | \|a budget of zero keeps no pair\| |
| SPEC-1483 | current | behaviour |  | `lawspec/laws/prompt_drivers.lawspec:901` | \|with no surviving pair, the prompt is build/4's\| |
| SPEC-1484 | current | behaviour |  | `lawspec/laws/prompt_drivers.lawspec:940` | \|the prompt folds in the surviving pairs and no others\| |
| SPEC-1485 | current | behaviour |  | `lawspec/laws/prompt_drivers.lawspec:1019` | \|the self-ask prompt is its instructions, the surviving pairs, the question\| |
| SPEC-1486 | current | behaviour |  | `lawspec/laws/prompt_drivers.lawspec:1095` | \|a self-ask reply is its last final answer, or else its last follow-up\| |
| SPEC-1487 | current | behaviour |  | `lawspec/laws/prompt_drivers.lawspec:1186` | \|the final-answer marker wins over a follow-up\| |
| SPEC-1488 | current | behaviour |  | `lawspec/laws/prompt_drivers.lawspec:1211` | \|the last follow-up wins when there are several\| |
| SPEC-1489 | current | behaviour |  | `lawspec/laws/prompt_drivers.lawspec:1251` | \|every reply is a final answer or a follow-up, taken from the reply\| |
| SPEC-1490 | current | behaviour |  | `lawspec/laws/prompt_drivers.lawspec:1276` | \|the IRCoT prompt folds in the newest steps that fit the budget\| |
| SPEC-1491 | current | behaviour |  | `lawspec/laws/prompt_drivers.lawspec:1372` | \|with no surviving step, the IRCoT prompt is its instructions alone\| |
| SPEC-1492 | current | behaviour |  | `lawspec/laws/prompt_drivers.lawspec:1406` | \|the IRCoT context folded into the prompt has no [N] marker\| |
| SPEC-1493 | current | behaviour |  | `lawspec/laws/prompt_drivers.lawspec:1446` | \|a null or blank retrieval query means done, any other continues\| |
| SPEC-1494 | current | behaviour |  | `lawspec/laws/prompt_drivers.lawspec:1506` | \|every IRCoT step is done or continues with a query it was given\| |
| SPEC-1495 | current | behaviour |  | `lawspec/laws/responses.lawspec:433` | \|the chunk map holds each chunk's metadata at its prompt index\| |
| SPEC-1496 | current | behaviour |  | `lawspec/laws/responses.lawspec:477` | \|raw text is never modified\| |
| SPEC-1497 | current | behaviour |  | `lawspec/laws/responses.lawspec:500` | \|media is always empty\| |
| SPEC-1498 | current | behaviour |  | `lawspec/laws/responses.lawspec:516` | \|warnings are the hallucinated indices, in order\| |
| SPEC-1499 | current | behaviour |  | `lawspec/laws/responses.lawspec:544` | \|every citation resolves through the chunk map\| |
| SPEC-1500 | current | behaviour |  | `lawspec/laws/responses.lawspec:563` | \|new indices count from 1 in citation order\| |
| SPEC-1501 | current | behaviour |  | `lawspec/laws/responses.lawspec:605` | \|one citation per retrieval unit, in first-appearance order\| |
| SPEC-1502 | current | behaviour |  | `lawspec/laws/responses.lawspec:663` | \|final text shows each marker as its citation's new index\| |
| SPEC-1503 | current | behaviour |  | `lawspec/laws/responses.lawspec:705` | \|final text is tidy for any input\| |
| SPEC-1504 | current | behaviour |  | `lawspec/laws/responses.lawspec:728` | \|one download per cited source, in first-citation order\| |
| SPEC-1505 | current | behaviour |  | `lawspec/laws/search_query.lawspec:401` | \|clause builders are additive\| |
| SPEC-1506 | current | behaviour |  | `lawspec/laws/search_query.lawspec:487` | \|scalar fields are last-write-wins\| |
| SPEC-1507 | current | behaviour |  | `lawspec/laws/search_query.lawspec:549` | \|reordering the calls keeps each list's clauses\| |
| SPEC-1508 | current | behaviour |  | `lawspec/laws/search_query.lawspec:579` | \|a knn clause carries ef_search only when the call gives one\| |
| SPEC-1509 | current | behaviour |  | `lawspec/laws/search_query.lawspec:622` | \|the query map keeps the query's size, min_score and clauses\| |
| SPEC-1510 | current | behaviour |  | `lawspec/laws/search_query.lawspec:678` | \|the query map lists clauses in insertion order\| |

## Test and property names

| ID | Status | Kind | Flags | Source | Quote | Note |
|---|---|---|---|---|---|---|
| SPEC-1511 | current | behaviour |  | `test/cake/accounts/user_property_test.exs:158` | a username of allowed characters is refused exactly when it is shorter than 3 or longer than 32 |  |
| SPEC-1512 | current | behaviour |  | `test/cake/accounts/user_property_test.exs:175` | a well-formed username makes a valid registration, and the username is kept as typed |  |
| SPEC-1513 | current | behaviour |  | `test/cake/accounts/user_property_test.exs:184` | a username with any character outside the set is a validation error, a NUL byte included |  |
| SPEC-1514 | current | behaviour |  | `test/cake/accounts/user_property_test.exs:197` | a username that differs from a registered one only in letter case is already taken |  |
| SPEC-1515 | current | behaviour |  | `test/cake/accounts/user_property_test.exs:213` | register_user/1 refuses a username with any character outside the set, and inserts nothing |  |
| SPEC-1516 | current | behaviour |  | `test/cake/accounts/user_property_test.exs:229` | a registered user is found by their username in any letter case, with the username as registered, and only with their password |  |
| SPEC-1517 | current | behaviour |  | `test/cake/accounts/user_property_test.exs:249` | a NUL byte anywhere in a registered username finds nobody, and raises nothing |  |
| SPEC-1518 | current | behaviour |  | `test/cake/accounts/user_property_test.exs:270` | the table holds two usernames exactly when they differ by more than letter case |  |
| SPEC-1519 | current | behaviour |  | `test/cake/accounts/user_property_test.exs:285` | the table refuses a row with no email, whatever its username |  |
| SPEC-1520 | current | behaviour |  | `test/cake/accounts/user_property_test.exs:295` | the table still holds one row per email, whatever its letter case |  |
| SPEC-1521 | current | behaviour | V | `test/cake/accounts_concurrency_property_test.exs:331` | a #{name} that arrives while the same user's promotion is uncommitted is refused once it commits |  |
| SPEC-1522 | current | behaviour | V | `test/cake/accounts_concurrency_property_test.exs:434` | a #{name} that arrives while the same admin's confirmation #{way} is uncommitted is refused once it commits |  |
| SPEC-1523 | current | behaviour | V | `test/cake/accounts_concurrency_property_test.exs:488` | a #{name} that arrives while the other admin's confirmation is being taken back is refused once that commits |  |
| SPEC-1524 | current | behaviour | V | `test/cake/accounts_concurrency_property_test.exs:516` | a confirmation taken back while the other admin's #{name} is uncommitted is refused once that commits |  |
| SPEC-1525 | current | behaviour | V | `test/cake/accounts_concurrency_property_test.exs:639` | #{name} that waits on the same user's deletion answers as for a user who is gone |  |
| SPEC-1526 | current | behaviour | V | `test/cake/accounts_concurrency_property_test.exs:683` | #{Keyword.fetch!(@requests_about_a_user, request)} that waits on the same admin's demotion answers with the role the demotion left |  |
| SPEC-1527 | current | behaviour |  | `test/cake/accounts_concurrency_property_test.exs:706` | of requests made at once, exactly those that would leave no confirmed admin are refused |  |
| SPEC-1528 | current | behaviour |  | `test/cake/accounts_concurrency_property_test.exs:722` | with members promoted and admins confirmed in the same instant, a confirmed admin still remains and each spares at most one refusal |  |
| SPEC-1529 | current | behaviour |  | `test/cake/accounts_concurrency_property_test.exs:750` | from no admins, whatever promotions and demotions of the same users race, an admin is left exactly when one was promoted |  |
| SPEC-1530 | current | behaviour |  | `test/cake/accounts_concurrency_property_test.exs:784` | whatever is asked about a user in the instant they are deleted, each request is answered as for a user who exists or one who is gone |  |
| SPEC-1531 | current | behaviour |  | `test/cake/accounts_property_test.exs:189` | a demotion, a deletion or a confirmation taken back is refused exactly when it would leave no admin, or no confirmed admin, where there was one, whatever came before |  |
| SPEC-1532 | current | behaviour |  | `test/cake/accounts_property_test.exs:232` | create_user/1 takes the roles member and admin, as atoms or strings, and no other name |  |
| SPEC-1533 | current | behaviour | V | `test/cake/accounts_test.exs:16` | requires a username |  |
| SPEC-1534 | current | behaviour | V | `test/cake/accounts_test.exs:32` | requires an email |  |
| SPEC-1535 | current | behaviour |  | `test/cake/accounts_test.exs:51` | gives a row with no role the member role |  |
| SPEC-1536 | current | behaviour |  | `test/cake/accounts_test.exs:69` | does not return the user if the email does not exist |  |
| SPEC-1537 | current | behaviour |  | `test/cake/accounts_test.exs:73` | returns the user if the email exists |  |
| SPEC-1538 | current | behaviour |  | `test/cake/accounts_test.exs:80` | does not return the user if the email does not exist |  |
| SPEC-1539 | current | behaviour |  | `test/cake/accounts_test.exs:84` | does not return the user if the password is not valid |  |
| SPEC-1540 | current | behaviour |  | `test/cake/accounts_test.exs:89` | returns the user if the email and password are valid |  |
| SPEC-1541 | current | behaviour |  | `test/cake/accounts_test.exs:98` | does not return the user if the username does not exist |  |
| SPEC-1542 | current | behaviour |  | `test/cake/accounts_test.exs:102` | does not return the user if the password is not valid |  |
| SPEC-1543 | current | behaviour |  | `test/cake/accounts_test.exs:107` | returns the user if the username and password are valid |  |
| SPEC-1544 | current | behaviour |  | `test/cake/accounts_test.exs:114` | does not take the user's email in place of the username |  |
| SPEC-1545 | current | behaviour |  | `test/cake/accounts_test.exs:121` | raises if id is invalid |  |
| SPEC-1546 | current | behaviour |  | `test/cake/accounts_test.exs:127` | returns the user with the given id |  |
| SPEC-1547 | current | behaviour |  | `test/cake/accounts_test.exs:134` | returns the user with the given id |  |
| SPEC-1548 | current | behaviour |  | `test/cake/accounts_test.exs:139` | returns nil for an id no user has, and for what is not an id at all |  |
| SPEC-1549 | current | behaviour |  | `test/cake/accounts_test.exs:147` | requires a username, an email and a password |  |
| SPEC-1550 | current | behaviour |  | `test/cake/accounts_test.exs:157` | validates the username when given |  |
| SPEC-1551 | current | behaviour |  | `test/cake/accounts_test.exs:175` | refuses a username with a character outside the set |  |
| SPEC-1552 | current | behaviour |  | `test/cake/accounts_test.exs:194` | refuses a username with a NUL byte, and inserts nothing |  |
| SPEC-1553 | current | behaviour |  | `test/cake/accounts_test.exs:205` | refuses a user with no email, and inserts nothing |  |
| SPEC-1554 | current | behaviour | V | `test/cake/accounts_test.exs:216` | registers a member |  |
| SPEC-1555 | current | behaviour |  | `test/cake/accounts_test.exs:224` | ignores a role in the attributes, as an atom key or a string key |  |
| SPEC-1556 | current | behaviour |  | `test/cake/accounts_test.exs:233` | validates email and password when given |  |
| SPEC-1557 | current | behaviour |  | `test/cake/accounts_test.exs:242` | validates maximum values for email and password for security |  |
| SPEC-1558 | current | behaviour | V | `test/cake/accounts_test.exs:249` | validates email uniqueness |  |
| SPEC-1559 | current | behaviour |  | `test/cake/accounts_test.exs:259` | registers users with a hashed password |  |
| SPEC-1560 | current | behaviour |  | `test/cake/accounts_test.exs:278` | creates an admin who is confirmed, and so can log in at once |  |
| SPEC-1561 | current | behaviour |  | `test/cake/accounts_test.exs:306` | requires an email, as registration does, and inserts nothing without one |  |
| SPEC-1562 | current | behaviour |  | `test/cake/accounts_test.exs:317` | creates a member when the role says so |  |
| SPEC-1563 | current | behaviour |  | `test/cake/accounts_test.exs:324` | requires a role, and inserts nothing without one |  |
| SPEC-1564 | current | behaviour |  | `test/cake/accounts_test.exs:335` | takes the role as a string, as a form or a shell sends it |  |
| SPEC-1565 | current | behaviour |  | `test/cake/accounts_test.exs:347` | requires a username, an email and a password |  |
| SPEC-1566 | current | behaviour |  | `test/cake/accounts_test.exs:360` | holds the username and the password to the rules registration holds them to |  |
| SPEC-1567 | current | behaviour |  | `test/cake/accounts_test.exs:370` | refuses a taken username, whatever its letter case |  |
| SPEC-1568 | current | behaviour |  | `test/cake/accounts_test.exs:382` | refuses a role that is neither member nor admin, and inserts nothing |  |
| SPEC-1569 | current | behaviour |  | `test/cake/accounts_test.exs:399` | confirms a user who has not followed the mailed link, and drops the link |  |
| SPEC-1570 | current | behaviour |  | `test/cake/accounts_test.exs:412` | takes the confirmation back |  |
| SPEC-1571 | current | behaviour |  | `test/cake/accounts_test.exs:419` | leaves a user who is already as asked as they are |  |
| SPEC-1572 | current | behaviour |  | `test/cake/accounts_test.exs:433` | refuses to take the confirmation back from oneself |  |
| SPEC-1573 | current | behaviour |  | `test/cake/accounts_test.exs:444` | lets a user confirm themselves again, which changes nothing |  |
| SPEC-1574 | current | behaviour |  | `test/cake/accounts_test.exs:451` | lets a confirmed admin take the confirmation back from the only other admin |  |
| SPEC-1575 | current | behaviour |  | `test/cake/accounts_test.exs:466` | refuses to take the confirmation back from the last confirmed admin, and changes nothing |  |
| SPEC-1576 | current | behaviour |  | `test/cake/accounts_test.exs:479` | refuses it whoever else there is, short of another confirmed admin |  |
| SPEC-1577 | current | behaviour |  | `test/cake/accounts_test.exs:488` | goes by the role in the database, not the role on the struct it is given |  |
| SPEC-1578 | current | behaviour |  | `test/cake/accounts_test.exs:504` | lets the operator confirm anyone, and take it back from anyone but the last confirmed admin |  |
| SPEC-1579 | current | behaviour |  | `test/cake/accounts_test.exs:527` | where no admin is confirmed, the operator confirms one, and taking back what is not there is still no change |  |
| SPEC-1580 | current | behaviour | V | `test/cake/accounts_test.exs:553` | #{name} refuses to take away the last confirmed admin while only unconfirmed admins would remain, and changes nothing |  |
| SPEC-1581 | current | behaviour | V | `test/cake/accounts_test.exs:562` | #{name} goes by the confirmation in the database, not the one on the struct it is given |  |
| SPEC-1582 | current | behaviour | V | `test/cake/accounts_test.exs:573` | #{name} takes away an unconfirmed admin while another admin remains, confirmed or not |  |
| SPEC-1583 | current | behaviour | V | `test/cake/accounts_test.exs:585` | #{name} refuses to take away the only admin there is when they are unconfirmed, as the last admin |  |
| SPEC-1584 | current | behaviour | V | `test/cake/accounts_test.exs:596` | promotes a member |  |
| SPEC-1585 | current | behaviour |  | `test/cake/accounts_test.exs:605` | demotes an admin while another admin remains |  |
| SPEC-1586 | current | behaviour |  | `test/cake/accounts_test.exs:615` | refuses to demote the last admin, and changes nothing |  |
| SPEC-1587 | current | behaviour |  | `test/cake/accounts_test.exs:623` | leaves the last admin an admin when asked to make them one again |  |
| SPEC-1588 | current | behaviour |  | `test/cake/accounts_test.exs:631` | goes by the role in the database, not the role on the struct it is given |  |
| SPEC-1589 | current | behaviour |  | `test/cake/accounts_test.exs:639` | refuses a role that is neither member nor admin, and changes nothing |  |
| SPEC-1590 | current | behaviour | V | `test/cake/accounts_test.exs:649` | deletes a member |  |
| SPEC-1591 | current | behaviour |  | `test/cake/accounts_test.exs:657` | deletes an admin while another admin remains |  |
| SPEC-1592 | current | behaviour |  | `test/cake/accounts_test.exs:666` | refuses to delete the last admin, and deletes nothing |  |
| SPEC-1593 | current | behaviour |  | `test/cake/accounts_test.exs:674` | goes by the role in the database, not the role on the struct it is given |  |
| SPEC-1594 | current | behaviour |  | `test/cake/accounts_test.exs:682` | ends the deleted user's sessions |  |
| SPEC-1595 | current | behaviour | V | `test/cake/accounts_test.exs:694` | returns a changeset |  |
| SPEC-1596 | current | behaviour |  | `test/cake/accounts_test.exs:699` | allows fields to be set |  |
| SPEC-1597 | current | behaviour |  | `test/cake/accounts_test.exs:719` | returns a user changeset |  |
| SPEC-1598 | current | behaviour |  | `test/cake/accounts_test.exs:730` | requires email to change |  |
| SPEC-1599 | current | behaviour | V | `test/cake/accounts_test.exs:735` | validates email |  |
| SPEC-1600 | current | behaviour |  | `test/cake/accounts_test.exs:742` | validates maximum value for email for security |  |
| SPEC-1601 | current | behaviour | V | `test/cake/accounts_test.exs:751` | validates email uniqueness |  |
| SPEC-1602 | current | behaviour | V | `test/cake/accounts_test.exs:760` | validates current password |  |
| SPEC-1603 | current | behaviour |  | `test/cake/accounts_test.exs:767` | applies the email without persisting it |  |
| SPEC-1604 | current | behaviour |  | `test/cake/accounts_test.exs:780` | sends token through notification |  |
| SPEC-1605 | current | behaviour |  | `test/cake/accounts_test.exs:808` | updates the email with a valid token |  |
| SPEC-1606 | current | behaviour |  | `test/cake/accounts_test.exs:818` | does not update email with invalid token |  |
| SPEC-1607 | current | behaviour |  | `test/cake/accounts_test.exs:824` | does not update email if user email changed |  |
| SPEC-1608 | current | behaviour |  | `test/cake/accounts_test.exs:830` | does not update email if token expired |  |
| SPEC-1609 | current | behaviour |  | `test/cake/accounts_test.exs:839` | returns a user changeset |  |
| SPEC-1610 | current | behaviour |  | `test/cake/accounts_test.exs:844` | allows fields to be set |  |
| SPEC-1611 | current | behaviour | V | `test/cake/accounts_test.exs:861` | validates password |  |
| SPEC-1612 | current | behaviour |  | `test/cake/accounts_test.exs:874` | validates maximum values for password for security |  |
| SPEC-1613 | current | behaviour | V | `test/cake/accounts_test.exs:883` | validates current password |  |
| SPEC-1614 | current | behaviour | V | `test/cake/accounts_test.exs:890` | updates the password |  |
| SPEC-1615 | current | behaviour |  | `test/cake/accounts_test.exs:900` | deletes all tokens for the given user |  |
| SPEC-1616 | current | behaviour | V | `test/cake/accounts_test.exs:919` | generates a token |  |
| SPEC-1617 | current | behaviour |  | `test/cake/accounts_test.exs:942` | returns user by token |  |
| SPEC-1618 | current | behaviour |  | `test/cake/accounts_test.exs:947` | does not return user for invalid token |  |
| SPEC-1619 | current | behaviour |  | `test/cake/accounts_test.exs:951` | does not return user for expired token |  |
| SPEC-1620 | current | behaviour | V | `test/cake/accounts_test.exs:958` | deletes the token |  |
| SPEC-1621 | current | behaviour |  | `test/cake/accounts_test.exs:971` | sends token through notification |  |
| SPEC-1622 | current | behaviour |  | `test/cake/accounts_test.exs:997` | confirms the email with a valid token |  |
| SPEC-1623 | current | behaviour |  | `test/cake/accounts_test.exs:1005` | does not confirm with invalid token |  |
| SPEC-1624 | current | behaviour |  | `test/cake/accounts_test.exs:1011` | does not confirm email if token expired |  |
| SPEC-1625 | current | behaviour |  | `test/cake/accounts_test.exs:1024` | sends token through notification |  |
| SPEC-1626 | current | behaviour |  | `test/cake/accounts_test.exs:1050` | returns the user with valid token |  |
| SPEC-1627 | current | behaviour |  | `test/cake/accounts_test.exs:1055` | does not return the user with invalid token |  |
| SPEC-1628 | current | behaviour |  | `test/cake/accounts_test.exs:1060` | does not return the user if token expired |  |
| SPEC-1629 | current | behaviour | V | `test/cake/accounts_test.exs:1072` | validates password |  |
| SPEC-1630 | current | behaviour |  | `test/cake/accounts_test.exs:1085` | validates maximum values for password for security |  |
| SPEC-1631 | current | behaviour | V | `test/cake/accounts_test.exs:1091` | updates the password |  |
| SPEC-1632 | current | behaviour |  | `test/cake/accounts_test.exs:1097` | deletes all tokens for the given user |  |
| SPEC-1633 | current | behaviour | V | `test/cake/accounts_test.exs:1202` | #{name} answers as for a user who no longer exists, and leaves nothing behind |  |
| SPEC-1634 | current | behaviour |  | `test/cake/accounts_test.exs:1225` | does not include password |  |
| SPEC-1635 | current | behaviour |  | `test/cake/accounts_test.exs:1233` | returns every user, ordered by username whatever its letter case |  |
| SPEC-1636 | current | behaviour |  | `test/cake/accounts_test.exs:1243` | returns users as get_user!/1 does |  |
| SPEC-1637 | current | behaviour |  | `test/cake/accounts_test.exs:1252` | changes the username, the email and the role |  |
| SPEC-1638 | current | behaviour |  | `test/cake/accounts_test.exs:1266` | takes the attributes a form sends: string keys and a role as a string |  |
| SPEC-1639 | current | behaviour |  | `test/cake/accounts_test.exs:1276` | changes nothing else: a password or a confirmation among the attributes is ignored |  |
| SPEC-1640 | current | behaviour |  | `test/cake/accounts_test.exs:1292` | holds the username to the rules registration holds it to, and changes nothing when it breaks one |  |
| SPEC-1641 | current | behaviour |  | `test/cake/accounts_test.exs:1305` | refuses a username another user has, whatever its letter case |  |
| SPEC-1642 | current | behaviour |  | `test/cake/accounts_test.exs:1315` | keeps a user's own username, in another letter case too |  |
| SPEC-1643 | current | behaviour |  | `test/cake/accounts_test.exs:1324` | holds the email to the rules registration holds it to, and refuses one another user has |  |
| SPEC-1644 | current | behaviour |  | `test/cake/accounts_test.exs:1343` | leaves the confirmation as it was when the email changes |  |
| SPEC-1645 | current | behaviour |  | `test/cake/accounts_test.exs:1354` | refuses a role that is neither member nor admin |  |
| SPEC-1646 | current | behaviour |  | `test/cake/accounts_test.exs:1362` | refuses to demote the last admin, and changes nothing, the username included |  |
| SPEC-1647 | current | behaviour |  | `test/cake/accounts_test.exs:1372` | renames the last admin, who stays an admin |  |
| SPEC-1648 | current | behaviour |  | `test/cake/accounts_test.exs:1380` | demotes an admin while another admin remains |  |
| SPEC-1649 | current | behaviour |  | `test/cake/accounts_test.exs:1388` | goes by the role in the database, not the role on the struct it is given |  |
| SPEC-1650 | current | behaviour |  | `test/cake/accounts_test.exs:1398` | returns a changeset for the username, the email and the role, and nothing else |  |
| SPEC-1651 | current | behaviour |  | `test/cake/accounts_test.exs:1419` | validates as update_user/2 does, without asking the database whether the username or the email is taken |  |
| SPEC-1652 | current | behaviour |  | `test/cake/accounts_test.exs:1434` | returns a changeset for a new login: username, email, password and role |  |
| SPEC-1653 | current | behaviour |  | `test/cake/accounts_test.exs:1439` | validates as create_user/1 does, without hashing the password or asking whether the username is taken |  |
| SPEC-1654 | current | behaviour |  | `test/cake/books/adapters/disk_test.exs:26` | round-trips a binary under the root |  |
| SPEC-1655 | current | behaviour |  | `test/cake/books/adapters/disk_test.exs:37` | refuses to read, write, probe, or delete a key with a .. segment |  |
| SPEC-1656 | current | behaviour |  | `test/cake/books/adapters/s3_integration_test.exs:51` | round-trips the exact bytes of a fixture PDF |  |
| SPEC-1657 | current | behaviour |  | `test/cake/books/adapters/s3_integration_test.exs:59` | carries arbitrary binaries, NUL bytes included |  |
| SPEC-1658 | current | behaviour |  | `test/cake/books/adapters/s3_integration_test.exs:66` | write/2 overwrites an existing object |  |
| SPEC-1659 | current | behaviour |  | `test/cake/books/adapters/s3_integration_test.exs:74` | is true after a write |  |
| SPEC-1660 | current | behaviour |  | `test/cake/books/adapters/s3_integration_test.exs:79` | is false for a key never written |  |
| SPEC-1661 | current | behaviour |  | `test/cake/books/adapters/s3_integration_test.exs:83` | is false, not a crash, when the configured bucket does not exist |  |
| SPEC-1662 | current | behaviour |  | `test/cake/books/adapters/s3_integration_test.exs:88` | is false, not a crash, when the store cannot be reached |  |
| SPEC-1663 | current | behaviour | V | `test/cake/books/adapters/s3_integration_test.exs:94` | removes the object |  |
| SPEC-1664 | current | behaviour |  | `test/cake/books/adapters/s3_integration_test.exs:102` | is :ok for a key that was never written — S3 DeleteObject is idempotent |  |
| SPEC-1665 | current | behaviour |  | `test/cake/books/adapters/s3_integration_test.exs:106` | returns an error tuple, not a crash, when the store cannot be reached |  |
| SPEC-1666 | current | behaviour |  | `test/cake/books/adapters/s3_integration_test.exs:114` | returns ExAws's HTTP error for a key never written, never raises |  |
| SPEC-1667 | current | behaviour |  | `test/cake/books/adapters/s3_integration_test.exs:118` | returns ExAws's HTTP error when the configured bucket does not exist |  |
| SPEC-1668 | current | behaviour |  | `test/cake/books/adapters/s3_integration_test.exs:123` | returns the transport error when the store cannot be reached |  |
| SPEC-1669 | current | behaviour |  | `test/cake/books/adapters/s3_integration_test.exs:131` | returns an error tuple, not a crash, when the store cannot be reached |  |
| SPEC-1670 | current | behaviour |  | `test/cake/books/adapters/s3_integration_test.exs:139` | every callback raises ArgumentError when :book_storage_s3_bucket is unset |  |
| SPEC-1671 | current | behaviour |  | `test/cake/books/adapters_test.exs:7` | accepts the keys build_key/3 produces |  |
| SPEC-1672 | current | behaviour |  | `test/cake/books/adapters_test.exs:12` | accepts legacy path-shaped keys that stay under the root once joined |  |
| SPEC-1673 | current | behaviour |  | `test/cake/books/adapters_test.exs:17` | rejects keys with a .. segment anywhere |  |
| SPEC-1674 | current | behaviour |  | `test/cake/books/adapters_test.exs:23` | rejects empty, blank, NUL-bearing, and non-binary keys |  |
| SPEC-1675 | current | behaviour |  | `test/cake/books/adapters_test.exs:31` | does not treat a .. inside a segment as traversal |  |
| SPEC-1676 | current | behaviour |  | `test/cake/books/chunk_promptable_test.exs:29` | returns the current format_chunk/1 output minus the [N] index prefix |  |
| SPEC-1677 | current | behaviour |  | `test/cake/books/chunk_promptable_test.exs:43` | handles nil page_number (matches current format_chunk behavior) |  |
| SPEC-1678 | current | behaviour |  | `test/cake/books/chunk_promptable_test.exs:57` | renders nil section_title as (none) (matches current format_chunk behavior) |  |
| SPEC-1679 | current | behaviour | V | `test/cake/books/chunk_promptable_test.exs:71` | returns a String |  |
| SPEC-1680 | current | behaviour |  | `test/cake/books/page_content_test.exs:13` | can be constructed with the documented fields |  |
| SPEC-1681 | current | behaviour |  | `test/cake/books/page_content_test.exs:20` | field defaults are nil |  |
| SPEC-1682 | current | behaviour | V | `test/cake/books/parsed_book_test.exs:9` | declares @behaviour Cake.GDS |  |
| SPEC-1683 | current | behaviour |  | `test/cake/books/parsed_book_test.exs:14` | collection_name/0 returns the chunks_of_books collection name |  |
| SPEC-1684 | current | behaviour |  | `test/cake/books/parsed_book_test.exs:18` | search_fields/0 returns section_title (boost 2) and text |  |
| SPEC-1685 | current | behaviour |  | `test/cake/books/parsed_book_test.exs:22` | load_from_hits/1 hydrates chunks from hit IDs in the same order as the hits |  |
| SPEC-1686 | current | behaviour |  | `test/cake/books/parsed_book_test.exs:53` | expand_with_neighbors/2 returns chunks within offset window |  |
| SPEC-1687 | current | behaviour |  | `test/cake/books/parsed_book_test.exs:76` | expand_with_neighbors/2 does not return negative-index chunks at the low boundary |  |
| SPEC-1688 | current | behaviour |  | `test/cake/books/parsed_book_test.exs:101` | valid with all required fields |  |
| SPEC-1689 | current | behaviour |  | `test/cake/books/parsed_book_test.exs:117` | invalid when required fields are missing |  |
| SPEC-1690 | current | behaviour |  | `test/cake/books/parsed_book_test.exs:134` | sanitizes NUL bytes in string fields |  |
| SPEC-1691 | current | behaviour |  | `test/cake/books/parsed_book_test.exs:169` | base_query/0 returns a queryable for parsed_books |  |
| SPEC-1692 | current | behaviour |  | `test/cake/books/parsed_book_test.exs:174` | by_title/2 filters by exact title |  |
| SPEC-1693 | current | behaviour |  | `test/cake/books/parsed_book_test.exs:180` | by_title/2 returns empty for non-matching title |  |
| SPEC-1694 | current | behaviour |  | `test/cake/books/parsed_book_test.exs:185` | by_language/2 filters by language |  |
| SPEC-1695 | current | behaviour |  | `test/cake/books/parsed_book_test.exs:190` | by_file_path/2 filters by source_file_path |  |
| SPEC-1696 | current | behaviour |  | `test/cake/books/parsed_book_test.exs:198` | by_author/2 filters by a member of the authors array |  |
| SPEC-1697 | current | behaviour |  | `test/cake/books/parsed_book_test.exs:204` | by_author/2 returns empty for non-matching author |  |
| SPEC-1698 | current | behaviour |  | `test/cake/books/parsed_book_test.exs:209` | by_format/2 filters by source_format |  |
| SPEC-1699 | current | behaviour |  | `test/cake/books/parsed_book_test.exs:214` | by_isbn/2 filters by isbn |  |
| SPEC-1700 | current | behaviour |  | `test/cake/books/parsed_book_test.exs:220` | by_publisher/2 filters by publisher |  |
| SPEC-1701 | current | behaviour |  | `test/cake/books/parsed_book_test.exs:226` | published_on/2 filters by exact publication_date |  |
| SPEC-1702 | current | behaviour |  | `test/cake/books/parsed_book_test.exs:232` | published_before/2 filters books published before the given date |  |
| SPEC-1703 | current | behaviour |  | `test/cake/books/parsed_book_test.exs:239` | published_before/2 excludes books published after the given date |  |
| SPEC-1704 | current | behaviour |  | `test/cake/books/parsed_book_test.exs:246` | published_after/2 filters books published after the given date |  |
| SPEC-1705 | current | behaviour |  | `test/cake/books/parsed_book_test.exs:253` | parsed_on/2 filters by exact parsed_at |  |
| SPEC-1706 | current | behaviour |  | `test/cake/books/parsed_book_test.exs:263` | parsed_before/2 filters books parsed before the given datetime |  |
| SPEC-1707 | current | behaviour |  | `test/cake/books/parsed_book_test.exs:272` | parsed_after/2 filters books parsed after the given datetime |  |
| SPEC-1708 | current | behaviour |  | `test/cake/books/parsed_book_test.exs:281` | queries compose: by_format + by_language |  |
| SPEC-1709 | current | behaviour |  | `test/cake/books/pdf/pipeline_integration_test.exs:27` | one chunk per page, indexed densely from 0 in page order |  |
| SPEC-1710 | current | behaviour |  | `test/cake/books/pdf/pipeline_integration_test.exs:44` | rejects blank pages before assigning chunk_index, so indices stay dense |  |
| SPEC-1711 | current | behaviour |  | `test/cake/books/pdf/pipeline_integration_test.exs:56` | counts each chunk's words and characters from its page text |  |
| SPEC-1712 | current | behaviour |  | `test/cake/books/pdf/pipeline_integration_test.exs:62` | chunks the pages around a skipped page, densely, and warns about the skip |  |
| SPEC-1713 | current | behaviour |  | `test/cake/books/pdf/pipeline_integration_test.exs:81` | uses the metadata title when the PDF has one |  |
| SPEC-1714 | current | behaviour |  | `test/cake/books/pdf/pipeline_integration_test.exs:85` | falls back to the first line of the first page without a metadata title |  |
| SPEC-1715 | current | behaviour |  | `test/cake/books/pdf/pipeline_integration_test.exs:89` | falls back to the filename when the first page has no text either |  |
| SPEC-1716 | current | behaviour |  | `test/cake/books/pdf/pipeline_integration_test.exs:93` | honours a junk metadata title over the first-page heading (#86) |  |
| SPEC-1717 | current | behaviour |  | `test/cake/books/pdf/pipeline_integration_test.exs:104` | records the source key, format, hash, size, page and word counts |  |
| SPEC-1718 | current | behaviour |  | `test/cake/books/pdf/pipeline_integration_test.exs:118` | counts blank pages in total_pages but not in word_count |  |
| SPEC-1719 | current | behaviour |  | `test/cake/books/pdf/pipeline_integration_test.exs:125` | counts a page that failed extraction in total_pages |  |
| SPEC-1720 | current | behaviour |  | `test/cake/books/pdf/pipeline_s3_integration_test.exs:51` | resolves the S3 adapter from config at call time |  |
| SPEC-1721 | current | behaviour |  | `test/cake/books/pdf/pipeline_s3_integration_test.exs:56` | returns {:ok, {key, binary}} with the exact bytes the adapter stored |  |
| SPEC-1722 | current | behaviour |  | `test/cake/books/pdf/pipeline_s3_integration_test.exs:63` | wraps a missing object as {:error, {key, message}} naming the HTTP error |  |
| SPEC-1723 | current | behaviour |  | `test/cake/books/pdf/pipeline_s3_integration_test.exs:70` | wraps an unreachable store the same way, naming the transport error |  |
| SPEC-1724 | current | behaviour |  | `test/cake/books/pdf/pipeline_s3_integration_test.exs:83` | what it loads parses through parse/1 exactly as the fixture does from disk |  |
| SPEC-1725 | current | behaviour |  | `test/cake/books/persistence_property_test.exs:74` | stored chunk_index is exactly 0..N-1 in input order, whatever the incoming indices |  |
| SPEC-1726 | current | behaviour |  | `test/cake/books/persistence_property_test.exs:87` | the row count matches the incoming chunk count and every row belongs to the book |  |
| SPEC-1727 | current | behaviour |  | `test/cake/books/persistence_property_test.exs:100` | a file_hash hit is a duplicate iff the book is :completed and every chunk carries the requested model |  |
| SPEC-1728 | current | behaviour |  | `test/cake/books/persistence_test.exs:76` | densifies chunk_index even when incoming chunks have gaps |  |
| SPEC-1729 | current | behaviour |  | `test/cake/books/persistence_test.exs:88` | returns {:error, :invalid_input, _} for non-ParsedBook inputs |  |
| SPEC-1730 | current | behaviour |  | `test/cake/books/persistence_test.exs:99` | reports a duplicate file_hash of a :completed book as {:duplicate, existing} and writes nothing |  |
| SPEC-1731 | current | behaviour |  | `test/cake/books/persistence_test.exs:118` | a :processing book with the same file_hash is resumed: nothing proves another run still owns it |  |
| SPEC-1732 | current | behaviour |  | `test/cake/books/persistence_test.exs:137` | a :failed book with the same file_hash is resumed: the existing rows come back as {:ok, _} |  |
| SPEC-1733 | current | behaviour |  | `test/cake/books/persistence_test.exs:157` | a :pending book with the same file_hash is resumed as well |  |
| SPEC-1734 | current | behaviour |  | `test/cake/books/persistence_test.exs:183` | to a winner still in flight is a {:concurrent_ingest, winner_id} persist error, never a silent duplicate |  |
| SPEC-1735 | current | behaviour |  | `test/cake/books/persistence_test.exs:198` | to a winner :completed under the requested model is a duplicate |  |
| SPEC-1736 | current | behaviour |  | `test/cake/books/persistence_test.exs:212` | to a winner :completed under another model is a {:concurrent_ingest, winner_id} persist error |  |
| SPEC-1737 | current | behaviour |  | `test/cake/books/persistence_test.exs:227` | returns error for chunks missing required fields |  |
| SPEC-1738 | current | behaviour |  | `test/cake/books/persistence_test.exs:234` | a :completed book whose every chunk carries the requested model is a duplicate |  |
| SPEC-1739 | current | behaviour |  | `test/cake/books/persistence_test.exs:250` | a :completed book embedded under another model is resumed, not dropped |  |
| SPEC-1740 | current | behaviour |  | `test/cake/books/persistence_test.exs:269` | resuming under another model clears the other model's vectors, in the returned rows and the stored ones |  |
| SPEC-1741 | current | behaviour |  | `test/cake/books/persistence_test.exs:290` | resuming keeps the vectors already embedded under the requested model |  |
| SPEC-1742 | current | behaviour |  | `test/cake/books/persistence_test.exs:310` | a :completed book with a chunk of unknown model (nil, pre-#284) is resumed |  |
| SPEC-1743 | current | behaviour |  | `test/cake/books/pipeline_integration_test.exs:51` | a fixture PDF becomes a searchable chunk: NIF → Postgres → OpenSearch → search |  |
| SPEC-1744 | current | behaviour |  | `test/cake/books/pipeline_integration_test.exs:113` | re-ingesting the same PDF under a new key keeps one book and neither re-embeds nor re-indexes it |  |
| SPEC-1745 | current | behaviour |  | `test/cake/books/pipeline_integration_test.exs:158` | the same bytes under another model are not a duplicate: every chunk is re-embedded and re-indexed under it |  |
| SPEC-1746 | current | behaviour |  | `test/cake/books/pipeline_integration_test.exs:222` | re-ingesting the bytes of a book left :failed embeds and indexes it again, to :completed |  |
| SPEC-1747 | current | behaviour |  | `test/cake/books/pipeline_integration_test.exs:259` | a book with a chunk the index rejects is :failed, and re-ingesting the same bytes repairs it |  |
| SPEC-1748 | current | behaviour |  | `test/cake/books/pipeline_integration_test.exs:298` | one good and one unparseable PDF is a partial run: the good book is indexed, the failure persisted |  |
| SPEC-1749 | current | behaviour |  | `test/cake/books/pipeline_integration_test.exs:319` | a run in which every PDF fails is {:error, {:no_items_ingested, summary}} and indexes nothing |  |
| SPEC-1750 | current | behaviour |  | `test/cake/books/pipeline_integration_test.exs:347` | a book is :processing while its chunks embed and :completed once they all have |  |
| SPEC-1751 | current | behaviour |  | `test/cake/books/pipeline_integration_test.exs:365` | a book with a chunk that fails to embed is :failed, the failure keyed by the chunk id, the rest indexed |  |
| SPEC-1752 | current | behaviour |  | `test/cake/books/pipeline_integration_test.exs:393` | an empty key list is fatal: a pipeline_fatal FailedIngest row carries the run's run_id, nothing runs |  |
| SPEC-1753 | current | behaviour |  | `test/cake/books/pipeline_integration_test.exs:412` | an invalid key among valid ones is fatal before any valid key is loaded |  |
| SPEC-1754 | current | behaviour |  | `test/cake/books/pipeline_integration_test.exs:430` | a chunk whose embed failed once is re-embedded and re-indexed by the sweep, its failure deleted |  |
| SPEC-1755 | current | behaviour |  | `test/cake/books/pipeline_integration_test.exs:459` | a chunk the index rejected once (wrong-dimension vector) is re-embedded and re-indexed by the sweep |  |
| SPEC-1756 | current | behaviour |  | `test/cake/books/pipeline_integration_test.exs:478` | an unresolvable failure remains after max_sweeps with its run-scoped count intact; resolvable ones are deleted |  |
| SPEC-1757 | current | behaviour |  | `test/cake/books/pipeline_integration_test.exs:506` | failures recorded by another run of the same pipeline are untouched by this run's sweep |  |
| SPEC-1758 | current | behaviour |  | `test/cake/books/pipeline_test.exs:22` | unwraps {:ok, {:ok, value}} into {:ok, value} |  |
| SPEC-1759 | current | behaviour |  | `test/cake/books/pipeline_test.exs:30` | unwraps {:ok, {:error, {path, reason}}} into {:error, {path, stringified}} |  |
| SPEC-1760 | current | behaviour |  | `test/cake/books/pipeline_test.exs:37` | unwraps {:ok, {:error, reason}} into {:error, reason} |  |
| SPEC-1761 | current | behaviour |  | `test/cake/books/pipeline_test.exs:41` | handles {:exit, {input_with_book, reason}} |  |
| SPEC-1762 | current | behaviour |  | `test/cake/books/pipeline_test.exs:49` | handles {:exit, {non_book_input, reason}} |  |
| SPEC-1763 | current | behaviour |  | `test/cake/books/pipeline_test.exs:126` | sets :completed when all chunks embed successfully |  |
| SPEC-1764 | current | behaviour |  | `test/cake/books/pipeline_test.exs:144` | sets :failed when any chunk fails to embed |  |
| SPEC-1765 | current | behaviour |  | `test/cake/books/pipeline_test.exs:166` | sets :processing before embedding begins |  |
| SPEC-1766 | current | behaviour |  | `test/cake/books/pipeline_test.exs:186` | handles multiple books with mixed outcomes independently |  |
| SPEC-1767 | current | behaviour |  | `test/cake/books/pipeline_test.exs:225` | records the chunk under books.embed, keeps the rest, and marks the book :failed |  |
| SPEC-1768 | current | behaviour |  | `test/cake/books/pipeline_test.exs:258` | records the book under books.persist and keeps persisting the rest |  |
| SPEC-1769 | current | behaviour |  | `test/cake/books/pipeline_test.exs:285` | records the book under books.persist instead of exiting the consumer |  |
| SPEC-1770 | current | behaviour |  | `test/cake/books/pipeline_test.exs:318` | returns {:ok, paths} for a non-empty list of non-blank string keys |  |
| SPEC-1771 | current | behaviour |  | `test/cake/books/pipeline_test.exs:324` | rejects an empty list as :no_paths |  |
| SPEC-1772 | current | behaviour |  | `test/cake/books/pipeline_test.exs:328` | rejects blank and non-string keys, reporting every invalid key |  |
| SPEC-1773 | current | behaviour |  | `test/cake/books/pipeline_test.exs:335` | rejects non-UTF-8 keys byte-for-byte, in input order |  |
| SPEC-1774 | current | behaviour |  | `test/cake/books/pipeline_test.exs:344` | rejects keys containing a NUL byte, unchanged |  |
| SPEC-1775 | current | behaviour |  | `test/cake/books/pipeline_test.exs:357` | returns {:error, {:validate_paths, reason}} for an empty path list |  |
| SPEC-1776 | current | behaviour |  | `test/cake/books/pipeline_test.exs:363` | returns {:error, {:validate_paths, reason}} when any key is invalid |  |
| SPEC-1777 | current | behaviour |  | `test/cake/books/pipeline_test.exs:370` | rejects a non-UTF-8 key and persists the fatal row |  |
| SPEC-1778 | current | behaviour |  | `test/cake/books/pipeline_test.exs:384` | rejects a NUL-containing key and persists the fatal row unaltered |  |
| SPEC-1779 | current | behaviour |  | `test/cake/books/pipeline_test.exs:400` | logs the fatal error with the pipeline behaviour and step |  |
| SPEC-1780 | current | behaviour |  | `test/cake/books/pipeline_test.exs:407` | persists a pipeline-fatal FailedIngest row tagged with the Context fields |  |
| SPEC-1781 | current | behaviour |  | `test/cake/books/pipeline_test.exs:421` | short-circuits before any valid key is loaded or persisted |  |
| SPEC-1782 | current | behaviour |  | `test/cake/books/pipeline_test.exs:439` | ingest_with_sweep/5 returns the fatal error unchanged |  |
| SPEC-1783 | current | behaviour |  | `test/cake/books/pipeline_test.exs:452` | persists an item-level failure keyed by the embedding model |  |
| SPEC-1784 | current | behaviour |  | `test/cake/books/pipeline_test.exs:467` | does not count a concurrent run's failures in its own summary |  |
| SPEC-1785 | current | behaviour |  | `test/cake/books/pipeline_test.exs:485` | ingest_with_sweep/5 leaves another run's failures alone |  |
| SPEC-1786 | current | behaviour |  | `test/cake/books/pipeline_test.exs:513` | reports a run in which every item failed as :no_items_ingested |  |
| SPEC-1787 | current | behaviour |  | `test/cake/books/pipeline_test.exs:520` | retry/4 resolves a file that is a duplicate of an ingested book without embedding |  |
| SPEC-1788 | current | behaviour |  | `test/cake/books/pipeline_test.exs:560` | ingest_with_sweep/5 finds and resolves a failure recorded during the run |  |
| SPEC-1789 | current | behaviour |  | `test/cake/books/pipeline_test.exs:580` | rejects a books.embed row with an error tuple instead of crashing |  |
| SPEC-1790 | current | behaviour |  | `test/cake/books/pipeline_test.exs:644` | ingest/4 records the run's model on each chunk, with its vector |  |
| SPEC-1791 | current | behaviour |  | `test/cake/books/pipeline_test.exs:659` | a chunk that failed to embed records no model |  |
| SPEC-1792 | current | behaviour |  | `test/cake/books/pipeline_test.exs:666` | retry/4 from a chunk re-embeds under the siblings' model and records it |  |
| SPEC-1793 | current | behaviour |  | `test/cake/books/pipeline_test.exs:681` | retry/4 from a chunk refuses a model other than its siblings', embedding nothing |  |
| SPEC-1794 | current | behaviour |  | `test/cake/books/pipeline_test.exs:700` | retry/4 from a chunk refuses when a sibling holds a vector of unknown model (pre-#284 row) |  |
| SPEC-1795 | current | behaviour |  | `test/cake/books/pipeline_test.exs:715` | retry/4 from a chunk refuses a model other than the chunk's own stored one |  |
| SPEC-1796 | current | behaviour |  | `test/cake/books/pipeline_test.exs:746` | ingest_with_sweep/5 never writes a vector under a model different from its siblings' |  |
| SPEC-1797 | current | behaviour |  | `test/cake/books/pipeline_test.exs:774` | retry/4 from a file whose book is :completed under another model re-embeds it under the requested one |  |
| SPEC-1798 | current | behaviour |  | `test/cake/books/retrieval_property_test.exs:87` | returns exactly the chunks within offset of a hit in the same book, once each |  |
| SPEC-1799 | current | behaviour |  | `test/cake/books/retrieval_property_test.exs:98` | every hit is in its own expansion |  |
| SPEC-1800 | current | behaviour |  | `test/cake/books/retrieval_property_test.exs:108` | every returned chunk has its book preloaded |  |
| SPEC-1801 | current | behaviour |  | `test/cake/books/retrieval_property_test.exs:118` | within each book the returned chunks are in ascending chunk_index order |  |
| SPEC-1802 | current | behaviour |  | `test/cake/books/retrieval_property_test.exs:133` | an offset of zero returns exactly the hits |  |
| SPEC-1803 | current | behaviour |  | `test/cake/books/skipped_page_test.exs:13` | can be constructed with the documented fields |  |
| SPEC-1804 | current | behaviour |  | `test/cake/books/skipped_page_test.exs:20` | field defaults are nil |  |
| SPEC-1805 | current | behaviour |  | `test/cake/books/zip_extractor_property_test.exs:80` | extracts exactly the non-fork, non-directory .pdf entries, bytes intact |  |
| SPEC-1806 | current | behaviour |  | `test/cake/books/zip_extractor_property_test.exs:88` | every extracted name is a string, never a charlist |  |
| SPEC-1807 | current | behaviour |  | `test/cake/books/zip_extractor_property_test.exs:96` | bytes that are not a ZIP archive yield an error tuple, never a raise |  |
| SPEC-1808 | current | behaviour |  | `test/cake/books/zip_extractor_property_test.exs:120` | under any cap, yields the exact bytes or rejects the archive as too large |  |
| SPEC-1809 | current | behaviour |  | `test/cake/books/zip_extractor_property_test.exs:144` | an entry whose declared size is forged fails instead of yielding bytes |  |
| SPEC-1810 | current | behaviour |  | `test/cake/books/zip_extractor_test.exs:18` | extracts the PDF entries of a mixed archive as {name, bytes} pairs |  |
| SPEC-1811 | current | behaviour |  | `test/cake/books/zip_extractor_test.exs:35` | returns error for corrupt binary |  |
| SPEC-1812 | current | behaviour |  | `test/cake/books/zip_extractor_test.exs:40` | extracts stored (uncompressed) PDF entries |  |
| SPEC-1813 | current | behaviour |  | `test/cake/books/zip_extractor_test.exs:46` | extracts entries whose CRC and sizes trail the data in a descriptor |  |
| SPEC-1814 | current | behaviour |  | `test/cake/books/zip_extractor_test.exs:52` | finds the end record behind an archive comment that contains its signature |  |
| SPEC-1815 | current | behaviour |  | `test/cake/books/zip_extractor_test.exs:61` | skips a complete end record at the tail of the comment whose span does not fit |  |
| SPEC-1816 | current | behaviour |  | `test/cake/books/zip_extractor_test.exs:72` | rejects a ZIP64 archive whose ZIP64 end record names another disk |  |
| SPEC-1817 | current | behaviour |  | `test/cake/books/zip_extractor_test.exs:82` | decodes an entry name by its UTF-8 flag, as OTP's :zip does |  |
| SPEC-1818 | current | behaviour |  | `test/cake/books/zip_extractor_test.exs:93` | reads a classic end record counting exactly 65 535 entries as that count |  |
| SPEC-1819 | current | behaviour |  | `test/cake/books/zip_extractor_test.exs:106` | rejects an end record that counts fewer entries than its directory holds |  |
| SPEC-1820 | current | behaviour |  | `test/cake/books/zip_extractor_test.exs:117` | rejects an end record that counts more entries than its directory holds |  |
| SPEC-1821 | current | behaviour |  | `test/cake/books/zip_extractor_test.exs:124` | rejects an entry whose central record places it on another disk |  |
| SPEC-1822 | current | behaviour |  | `test/cake/books/zip_extractor_test.exs:130` | reads an entry's disk number from the ZIP64 extra field when marked 0xFFFF |  |
| SPEC-1823 | current | behaviour |  | `test/cake/books/zip_extractor_test.exs:141` | reads ZIP64 end records and ZIP64 extra fields |  |
| SPEC-1824 | current | behaviour |  | `test/cake/books/zip_extractor_test.exs:160` | reads a ZIP64 end record behind a classic end record without markers |  |
| SPEC-1825 | current | behaviour |  | `test/cake/books/zip_extractor_test.exs:172` | rejects an archive whose PDF entries declare more than the cap, before inflating |  |
| SPEC-1826 | current | behaviour |  | `test/cake/books/zip_extractor_test.exs:183` | sums the declared sizes of every PDF entry against the cap |  |
| SPEC-1827 | current | behaviour |  | `test/cake/books/zip_extractor_test.exs:191` | accepts PDF entries whose declared sizes sum to exactly the cap |  |
| SPEC-1828 | current | behaviour |  | `test/cake/books/zip_extractor_test.exs:198` | non-PDF entries do not count against the cap and are never returned |  |
| SPEC-1829 | current | behaviour |  | `test/cake/books/zip_extractor_test.exs:210` | rejects an archive with more entries than the entry limit, PDF or not |  |
| SPEC-1830 | current | behaviour |  | `test/cake/books/zip_extractor_test.exs:217` | checks the entry count the end record declares before reading any entry |  |
| SPEC-1831 | current | behaviour |  | `test/cake/books/zip_extractor_test.exs:227` | lists an archive of long-named entries without expanding the names |  |
| SPEC-1832 | current | behaviour |  | `test/cake/books/zip_extractor_test.exs:235` | stops inflating an entry that expands past the size the archive declares for it |  |
| SPEC-1833 | current | behaviour |  | `test/cake/books/zip_extractor_test.exs:248` | rejects an entry that inflates to less than the size it declares |  |
| SPEC-1834 | current | behaviour |  | `test/cake/books/zip_extractor_test.exs:254` | rejects an entry whose content does not match its CRC |  |
| SPEC-1835 | current | behaviour |  | `test/cake/books/zip_extractor_test.exs:260` | rejects an entry compressed with a method other than store or deflate |  |
| SPEC-1836 | current | behaviour |  | `test/cake/books/zip_extractor_test.exs:267` | rejects an entry whose deflate stream is corrupt |  |
| SPEC-1837 | current | behaviour |  | `test/cake/books/zip_extractor_test.exs:277` | reads its limits from the application environment by default |  |
| SPEC-1838 | current | behaviour |  | `test/cake/books_property_test.exs:39` | is every book, by upload time descending and then by id |  |
| SPEC-1839 | current | behaviour |  | `test/cake/books_property_test.exs:55` | is the number of chunks the book has, whatever other books have |  |
| SPEC-1840 | current | behaviour |  | `test/cake/books_test.exs:30` | list_parsed_books/0 returns all parsed_books |  |
| SPEC-1841 | current | behaviour |  | `test/cake/books_test.exs:45` | list_parsed_books_newest_first/0 returns the books by upload time, newest first |  |
| SPEC-1842 | current | behaviour |  | `test/cake/books_test.exs:57` | list_parsed_books_newest_first/0 returns a listing of each book: the fields the documents list shows, and no others |  |
| SPEC-1843 | current | behaviour |  | `test/cake/books_test.exs:75` | list_parsed_books_newest_first/0 orders books uploaded in the same second by id |  |
| SPEC-1844 | current | behaviour |  | `test/cake/books_test.exs:81` | list_parsed_books_newest_first/0 returns an empty list when there are no books |  |
| SPEC-1845 | current | behaviour |  | `test/cake/books_test.exs:85` | count_chunks/1 counts the chunks of the given book only |  |
| SPEC-1846 | current | behaviour |  | `test/cake/books_test.exs:92` | count_chunks/1 is zero for a book with no chunks |  |
| SPEC-1847 | current | behaviour |  | `test/cake/books_test.exs:96` | get_parsed_book!/1 returns the parsed_book with given id |  |
| SPEC-1848 | retired | behaviour |  | `test/cake/books_test.exs:101` | create_parsed_book/1 with valid data creates a parsed_book | test removed |
| SPEC-1849 | retired | behaviour |  | `test/cake/books_test.exs:140` | create_parsed_book/1 with invalid data returns error changeset | test removed |
| SPEC-1850 | current | behaviour |  | `test/cake/books_test.exs:101` | update_parsed_book/2 with valid data updates the parsed_book |  |
| SPEC-1851 | current | behaviour |  | `test/cake/books_test.exs:144` | update_parsed_book/2 with invalid data returns error changeset |  |
| SPEC-1852 | retired | behaviour |  | `test/cake/books_test.exs:193` | delete_parsed_book/1 deletes the parsed_book | test removed |
| SPEC-1853 | retired | behaviour |  | `test/cake/books_test.exs:199` | change_parsed_book/1 returns a parsed_book changeset | test removed |
| SPEC-1854 | retired | behaviour |  | `test/cake/books_test.exs:219` | list_chunks/0 returns all chunks | test removed |
| SPEC-1855 | retired | behaviour |  | `test/cake/books_test.exs:224` | get_chunk!/1 returns the chunk with given id | test removed |
| SPEC-1856 | retired | behaviour |  | `test/cake/books_test.exs:229` | create_chunk/1 with valid data creates a chunk | test removed |
| SPEC-1857 | retired | behaviour |  | `test/cake/books_test.exs:251` | create_chunk/1 with invalid data returns error changeset | test removed |
| SPEC-1858 | current | behaviour |  | `test/cake/books_test.exs:165` | update_chunk/2 with valid data updates the chunk |  |
| SPEC-1859 | current | behaviour |  | `test/cake/books_test.exs:186` | update_chunk/2 with invalid data returns error changeset |  |
| SPEC-1860 | retired | behaviour |  | `test/cake/books_test.exs:282` | delete_chunk/1 deletes the chunk | test removed |
| SPEC-1861 | retired | behaviour |  | `test/cake/books_test.exs:288` | change_chunk/1 returns a chunk changeset | test removed |
| SPEC-1862 | current | behaviour |  | `test/cake/candidates_property_test.exs:134` | group_by_document/1 is a partition — every input appears in exactly one group |  |
| SPEC-1863 | current | behaviour |  | `test/cake/candidates_property_test.exs:146` | group_by_document/1 within-group order matches input order |  |
| SPEC-1864 | current | behaviour |  | `test/cake/candidates_property_test.exs:157` | group_by_document/1 groups appear in first-appearance order |  |
| SPEC-1865 | current | behaviour |  | `test/cake/candidates_property_test.exs:170` | group_by_document/1 keys are all strings |  |
| SPEC-1866 | current | behaviour |  | `test/cake/candidates_property_test.exs:181` | expand_to_chunk_ids with all doc_ids equals all_chunk_ids |  |
| SPEC-1867 | current | behaviour |  | `test/cake/candidates_property_test.exs:191` | expand_to_chunk_ids with empty selection returns [] |  |
| SPEC-1868 | current | behaviour |  | `test/cake/candidates_property_test.exs:198` | all_chunk_ids/1 count equals total number of results |  |
| SPEC-1869 | current | behaviour |  | `test/cake/candidates_property_test.exs:209` | document_metadata/1 preview is at most 100 characters |  |
| SPEC-1870 | current | behaviour |  | `test/cake/candidates_property_test.exs:216` | document_metadata/1 page_label matches expected format |  |
| SPEC-1871 | current | behaviour |  | `test/cake/candidates_property_test.exs:231` | document_metadata/1 page range spans two different pages: min < max |  |
| SPEC-1872 | current | behaviour |  | `test/cake/candidates_property_test.exs:246` | document_metadata/1 names one page, however many results are on it |  |
| SPEC-1873 | current | behaviour |  | `test/cake/candidates_test.exs:33` | groups Result structs by document (source_ref), preserving order |  |
| SPEC-1874 | current | behaviour |  | `test/cake/candidates_test.exs:47` | falls back to chunk id when source_ref is nil, and keys are strings |  |
| SPEC-1875 | current | behaviour |  | `test/cake/candidates_test.exs:54` | maps selected document ids to their chunk ids |  |
| SPEC-1876 | current | behaviour |  | `test/cake/candidates_test.exs:66` | unknown document ids contribute no chunks |  |
| SPEC-1877 | current | behaviour |  | `test/cake/candidates_test.exs:73` | returns every chunk id across all documents |  |
| SPEC-1878 | current | behaviour |  | `test/cake/candidates_test.exs:85` | summarizes a document's chunks with a page range |  |
| SPEC-1879 | current | behaviour |  | `test/cake/candidates_test.exs:97` | single page renders a single-page label |  |
| SPEC-1880 | current | behaviour |  | `test/cake/candidates_test.exs:102` | several chunks on one page render a single-page label, not a range |  |
| SPEC-1881 | current | behaviour |  | `test/cake/candidates_test.exs:111` | no page numbers renders no page label |  |
| SPEC-1882 | current | behaviour |  | `test/cake/citable_property_test.exs:64` | metadata/1 returns exactly the five contract keys, with the documented types |  |
| SPEC-1883 | current | behaviour | V | `test/cake/citable_property_test.exs:78` | preview is the text's first #{@preview_length} graphemes: a prefix, never longer |  |
| SPEC-1884 | current | behaviour |  | `test/cake/citable_test.exs:22` | returns a map with exactly the five required keys |  |
| SPEC-1885 | current | behaviour |  | `test/cake/citable_test.exs:27` | id is the chunk's UUID |  |
| SPEC-1886 | current | behaviour |  | `test/cake/citable_test.exs:31` | preview is the first 200 characters when text is longer than 200 chars |  |
| SPEC-1887 | current | behaviour |  | `test/cake/citable_test.exs:40` | preview is the full text when text is shorter than 200 chars |  |
| SPEC-1888 | current | behaviour |  | `test/cake/citable_test.exs:46` | source_ref is the parsed_book's source_file_path |  |
| SPEC-1889 | current | behaviour |  | `test/cake/citable_test.exs:50` | extras contains book_title, page_number, section_title, chunk_index |  |
| SPEC-1890 | current | behaviour |  | `test/cake/citable_test.exs:62` | label is just the title when page and section are both nil |  |
| SPEC-1891 | current | behaviour |  | `test/cake/citable_test.exs:72` | label includes page when only page is present |  |
| SPEC-1892 | current | behaviour |  | `test/cake/citable_test.exs:82` | label includes section when only section is present |  |
| SPEC-1893 | current | behaviour |  | `test/cake/citable_test.exs:92` | label includes both page and section when both are present |  |
| SPEC-1894 | current | behaviour |  | `test/cake/citable_test.exs:103` | raises FunctionClauseError when parsed_book is not preloaded |  |
| SPEC-1895 | current | behaviour |  | `test/cake/citations_property_test.exs:57` | valid citations are always a subset of chunk_map keys |  |
| SPEC-1896 | current | behaviour |  | `test/cake/citations_property_test.exs:69` | hallucinated indices are disjoint from chunk_map keys |  |
| SPEC-1897 | current | behaviour |  | `test/cake/citations_property_test.exs:79` | valid ∪ hallucinated equals the unique markers in the text |  |
| SPEC-1898 | current | behaviour |  | `test/cake/citations_property_test.exs:99` | valid citations are returned in first-appearance order |  |
| SPEC-1899 | current | behaviour |  | `test/cake/citations_property_test.exs:117` | extract is deterministic for the same inputs |  |
| SPEC-1900 | current | behaviour |  | `test/cake/citations_property_test.exs:126` | extract is total — never crashes on arbitrary binary text |  |
| SPEC-1901 | current | behaviour |  | `test/cake/citations_property_test.exs:137` | carrier metadata equals the chunk_map value for that index |  |
| SPEC-1902 | current | behaviour |  | `test/cake/citations_test.exs:51` | returns a two-tuple of {citations, hallucinated} |  |
| SPEC-1903 | current | behaviour |  | `test/cake/citations_test.exs:57` | valid citations preserve first-appearance order |  |
| SPEC-1904 | current | behaviour | V | `test/cake/citations_test.exs:63` | deduplicates repeated indices |  |
| SPEC-1905 | current | behaviour |  | `test/cake/citations_test.exs:70` | hallucinated indices are returned in the second element |  |
| SPEC-1906 | current | behaviour |  | `test/cake/citations_test.exs:77` | hallucinated indices are logged at warn level |  |
| SPEC-1907 | current | behaviour |  | `test/cake/citations_test.exs:83` | each citation carries the Citable metadata shape |  |
| SPEC-1908 | current | behaviour |  | `test/cake/citations_test.exs:93` | empty input yields empty citations and empty hallucinations |  |
| SPEC-1909 | current | behaviour |  | `test/cake/citations_test.exs:97` | text with only hallucinated indices yields empty citations |  |
| SPEC-1910 | current | behaviour |  | `test/cake/citations_test.exs:104` | [0] is reported as hallucinated index 0 |  |
| SPEC-1911 | current | behaviour |  | `test/cake/citations_test.exs:108` | text with no citation markers yields empty citations and empty hallucinations |  |
| SPEC-1912 | current | behaviour |  | `test/cake/citations_test.exs:116` | extracts citations through Responses.build_citation_map + Cake.Citable |  |
| SPEC-1913 | current | behaviour |  | `test/cake/conversation/state_test.exs:29` | constructs with every enforced key supplied |  |
| SPEC-1914 | current | behaviour | V | `test/cake/conversation/state_test.exs:37` | raises without :max_context_tokens |  |
| SPEC-1915 | current | behaviour | V | `test/cake/conversation/state_test.exs:43` | raises without :max_self_ask_iterations |  |
| SPEC-1916 | current | behaviour | V | `test/cake/conversation/state_test.exs:49` | raises without :max_ircot_iterations |  |
| SPEC-1917 | current | behaviour |  | `test/cake/conversation_decomposition_integration_test.exs:75` | one real search per sub-question, merged and deduplicated, provenance stamped |  |
| SPEC-1918 | current | behaviour |  | `test/cake/conversation_decomposition_integration_test.exs:137` | resolves in topological order over the real index, folding stripped answers forward |  |
| SPEC-1919 | current | behaviour |  | `test/cake/conversation_decomposition_integration_test.exs:210` | a zero :max_context_tokens budget keeps prior answers out of every prompt |  |
| SPEC-1920 | current | behaviour |  | `test/cake/conversation_decomposition_integration_test.exs:250` | resolves each follow-up against the real index and stops on the final-answer marker |  |
| SPEC-1921 | current | behaviour |  | `test/cake/conversation_decomposition_integration_test.exs:321` | stops at :max_self_ask_iterations and synthesizes over the merged context |  |
| SPEC-1922 | current | behaviour |  | `test/cake/conversation_decomposition_integration_test.exs:392` | retrieves once per reasoning step against the real index and stops on a null query |  |
| SPEC-1923 | current | behaviour |  | `test/cake/conversation_decomposition_integration_test.exs:450` | stops at :max_ircot_iterations and synthesizes over the merged context |  |
| SPEC-1924 | current | behaviour |  | `test/cake/conversation_integration_test.exs:62` | real hits → dense indices → resolved citations → response-ready broadcast |  |
| SPEC-1925 | current | behaviour |  | `test/cake/conversation_integration_test.exs:138` | candidates are the real hits, and generation sees only the chosen docs |  |
| SPEC-1926 | current | behaviour |  | `test/cake/conversation_integration_test.exs:186` | a follow-up turn reuses the first turn's hits without asking the cluster again |  |
| SPEC-1927 | current | behaviour |  | `test/cake/conversation_integration_test.exs:246` | decompose and embed run once across two turns; the second reuses the cached [] |  |
| SPEC-1928 | current | behaviour |  | `test/cake/conversation_integration_test.exs:289` | a marker with no chunk behind it is dropped from the text and the citations |  |
| SPEC-1929 | current | behaviour |  | `test/cake/conversation_ircot_property_test.exs:49` | every retrieval result's provenance names a valid reasoning-step index |  |
| SPEC-1930 | current | behaviour |  | `test/cake/conversation_live_test.exs:123` | answers with resolvable citations into the retrieved set |  |
| SPEC-1931 | current | behaviour |  | `test/cake/conversation_live_test.exs:136` | resolves both steps live and answers with resolvable citations |  |
| SPEC-1932 | current | behaviour |  | `test/cake/conversation_property_test.exs:152` | apply_selection/2 returns {:ok, _} for valid candidate ids |  |
| SPEC-1933 | current | behaviour |  | `test/cake/conversation_property_test.exs:158` | apply_selection/2 output has dense 1..N indices |  |
| SPEC-1934 | current | behaviour |  | `test/cake/conversation_property_test.exs:169` | apply_selection/2 output contains only selected candidates |  |
| SPEC-1935 | current | behaviour |  | `test/cake/conversation_property_test.exs:181` | apply_selection/2 returns error for unknown candidate ids |  |
| SPEC-1936 | current | behaviour |  | `test/cake/conversation_property_test.exs:199` | merge_decomposed_results/1 output has unique retrieval-unit IDs covering every input ID |  |
| SPEC-1937 | current | behaviour |  | `test/cake/conversation_property_test.exs:209` | merge_decomposed_results/1 keeps the highest relevance score per ID |  |
| SPEC-1938 | current | behaviour |  | `test/cake/conversation_property_test.exs:225` | merge_decomposed_results/1 preserves decomposition provenance |  |
| SPEC-1939 | current | behaviour |  | `test/cake/conversation_property_test.exs:235` | merge_decomposed_results/1 sorts by relevance descending |  |
| SPEC-1940 | current | behaviour |  | `test/cake/conversation_queue_property_test.exs:162` | asks during a :generating turn replay exactly once, with the last question |  |
| SPEC-1941 | current | behaviour |  | `test/cake/conversation_self_ask_property_test.exs:47` | follow-up rounds never exceed the :max_self_ask_iterations cap |  |
| SPEC-1942 | current | behaviour |  | `test/cake/conversation_test.exs:141` | start_link/1 rejects opts missing :gds |  |
| SPEC-1943 | current | behaviour |  | `test/cake/conversation_test.exs:159` | start_link/1 rejects opts with gds: nil |  |
| SPEC-1944 | current | behaviour |  | `test/cake/conversation_test.exs:183` | start_link/1 accepts opts with :gds and returns a pid |  |
| SPEC-1945 | current | behaviour |  | `test/cake/conversation_test.exs:194` | an :ok turn broadcasts a {:response_ready, _} message |  |
| SPEC-1946 | current | behaviour |  | `test/cake/conversation_test.exs:233` | {:response_ready, %{response, citations}} — response is a string, citations is a list of maps with the documented keys |  |
| SPEC-1947 | current | behaviour |  | `test/cake/conversation_test.exs:334` | retrieved chunk content is threaded into the LLM prompt |  |
| SPEC-1948 | current | behaviour |  | `test/cake/conversation_test.exs:384` | the five metadata fields and citation indexes thread from chunks to the cited response |  |
| SPEC-1949 | current | behaviour |  | `test/cake/conversation_test.exs:478` | turn 2's prompt contains turn 1's question and response; turn 2 reuses search results |  |
| SPEC-1950 | current | behaviour |  | `test/cake/conversation_test.exs:537` | message_history is stored in reverse chronological order for O(1) prepend |  |
| SPEC-1951 | current | behaviour |  | `test/cake/conversation_test.exs:589` | a first turn that retrieves nothing neither re-embeds nor re-searches on the next turn |  |
| SPEC-1952 | current | behaviour |  | `test/cake/conversation_test.exs:626` | a first turn that retrieves nothing does not re-decompose on the next turn |  |
| SPEC-1953 | current | behaviour |  | `test/cake/conversation_test.exs:667` | second-turn history accumulates after an empty first retrieval |  |
| SPEC-1954 | current | behaviour |  | `test/cake/conversation_test.exs:722` | fresh state marks retrieval as never-run; the accessor still replies with a list |  |
| SPEC-1955 | current | behaviour |  | `test/cake/conversation_test.exs:729` | after an empty retrieval the state caches [] and the accessor replies [] |  |
| SPEC-1956 | current | behaviour |  | `test/cake/conversation_test.exs:762` | every search result's provenance names the embedder the question was embedded with |  |
| SPEC-1957 | current | behaviour |  | `test/cake/conversation_test.exs:795` | child_spec/1 returns a supervisor child spec with restart: :temporary |  |
| SPEC-1958 | current | behaviour |  | `test/cake/conversation_test.exs:806` | start/1 accepts valid opts and returns {:ok, pid} |  |
| SPEC-1959 | current | behaviour |  | `test/cake/conversation_test.exs:813` | start/1 starts the process under ConversationSupervisor |  |
| SPEC-1960 | current | behaviour |  | `test/cake/conversation_test.exs:822` | start/1 process is not restarted after crash (restart: :temporary) |  |
| SPEC-1961 | current | behaviour |  | `test/cake/conversation_test.exs:833` | start/1 rejects opts missing :gds with a KeyError |  |
| SPEC-1962 | current | behaviour |  | `test/cake/conversation_test.exs:842` | ask/2 returns :ok synchronously (fire-and-forget cast) |  |
| SPEC-1963 | current | behaviour |  | `test/cake/conversation_test.exs:873` | stops with :normal when the owner process exits |  |
| SPEC-1964 | current | behaviour |  | `test/cake/conversation_test.exs:912` | owner exit also terminates an in-flight retrieval task |  |
| SPEC-1965 | current | behaviour |  | `test/cake/conversation_test.exs:939` | stays alive when no owner is given |  |
| SPEC-1966 | current | behaviour |  | `test/cake/conversation_test.exs:949` | cluster {:error, _} broadcasts {:error, reason} without crashing the GenServer |  |
| SPEC-1967 | current | behaviour |  | `test/cake/conversation_test.exs:977` | generation {:error, _} broadcasts {:error, reason} without crashing |  |
| SPEC-1968 | current | behaviour |  | `test/cake/conversation_test.exs:1011` | empty cluster results: LLM is still called (no short-circuit), Responses receives empty indexed_chunks, turn completes |  |
| SPEC-1969 | current | behaviour |  | `test/cake/conversation_test.exs:1067` | an auto turn's payload carries the processed result's actions and warnings |  |
| SPEC-1970 | current | behaviour |  | `test/cake/conversation_test.exs:1100` | a manual turn's payload carries them too |  |
| SPEC-1971 | current | behaviour |  | `test/cake/conversation_test.exs:1133` | a turn with nothing to download and nothing to warn about carries two empty lists |  |
| SPEC-1972 | current | behaviour |  | `test/cake/conversation_test.exs:1160` | a responses collaborator that returns something other than a Result fails the turn, not the conversation |  |
| SPEC-1973 | current | behaviour |  | `test/cake/conversation_test.exs:1196` | with the real Responses, a hallucinated marker arrives as a warning and a cited source_ref as a download action |  |
| SPEC-1974 | current | behaviour |  | `test/cake/conversation_test.exs:1242` | LLM text with no [N] markers yields citations: [] in the response_ready broadcast |  |
| SPEC-1975 | current | behaviour |  | `test/cake/conversation_test.exs:1273` | cluster raising is reported as an error without crashing the GenServer |  |
| SPEC-1976 | current | behaviour |  | `test/cake/conversation_test.exs:1300` | a second autoask during :generating is queued and runs after the first turn completes |  |
| SPEC-1977 | current | behaviour |  | `test/cake/conversation_test.exs:1364` | GenServer remains responsive while a turn is generating |  |
| SPEC-1978 | current | behaviour |  | `test/cake/conversation_test.exs:1425` | resolve_search_results/2 returns cached results when search_results is non-empty |  |
| SPEC-1979 | current | behaviour |  | `test/cake/conversation_test.exs:1443` | resolve_search_results/2 reuses a cached empty retrieval |  |
| SPEC-1980 | current | behaviour |  | `test/cake/conversation_test.exs:1453` | resolve_search_results/2 calls embed_and_search when no retrieval has completed |  |
| SPEC-1981 | current | behaviour |  | `test/cake/conversation_test.exs:1490` | resolve_search_results/2 propagates embed error |  |
| SPEC-1982 | current | behaviour |  | `test/cake/conversation_test.exs:1503` | select/1 returns indexed chunks from scored results |  |
| SPEC-1983 | current | behaviour |  | `test/cake/conversation_test.exs:1514` | select/1 filters below relevance floor |  |
| SPEC-1984 | current | behaviour |  | `test/cake/conversation_test.exs:1520` | select/1 handles empty input |  |
| SPEC-1985 | current | behaviour |  | `test/cake/conversation_test.exs:1524` | build_prompt/3 includes question and chunk content |  |
| SPEC-1986 | current | behaviour | V | `test/cake/conversation_test.exs:1538` | build_prompt/3 includes history |  |
| SPEC-1987 | current | behaviour |  | `test/cake/conversation_test.exs:1547` | generate/2 returns response text on success |  |
| SPEC-1988 | current | behaviour | V | `test/cake/conversation_test.exs:1567` | generate/2 propagates error |  |
| SPEC-1989 | current | behaviour |  | `test/cake/conversation_test.exs:1586` | process_response/3 wraps Responses.process result in :ok tuple |  |
| SPEC-1990 | current | behaviour |  | `test/cake/conversation_test.exs:1608` | search failure short-circuits: generate and responses never called |  |
| SPEC-1991 | current | behaviour |  | `test/cake/conversation_test.exs:1621` | generate failure short-circuits: responses never called |  |
| SPEC-1992 | current | behaviour |  | `test/cake/conversation_test.exs:1646` | zero chunks: pipeline completes without short-circuit |  |
| SPEC-1993 | current | behaviour |  | `test/cake/conversation_test.exs:1676` | filters candidates to selected IDs and assigns 1-based indices |  |
| SPEC-1994 | current | behaviour |  | `test/cake/conversation_test.exs:1694` | selecting all candidates returns all with indices |  |
| SPEC-1995 | current | behaviour |  | `test/cake/conversation_test.exs:1703` | errors on unknown candidate ids |  |
| SPEC-1996 | current | behaviour |  | `test/cake/conversation_test.exs:1714` | errors when no requested id is among the candidates |  |
| SPEC-1997 | current | behaviour |  | `test/cake/conversation_test.exs:1725` | full flow: manualask broadcasts candidates, select completes the turn |  |
| SPEC-1998 | current | behaviour |  | `test/cake/conversation_test.exs:1786` | manualask search error is broadcast and the conversation returns to idle |  |
| SPEC-1999 | current | behaviour |  | `test/cake/conversation_test.exs:1807` | a retrieval task crash is broadcast as an error and the conversation returns to idle |  |
| SPEC-2000 | current | behaviour |  | `test/cake/conversation_test.exs:1827` | manualask replies before retrieval completes and never blocks the caller |  |
| SPEC-2001 | current | behaviour |  | `test/cake/conversation_test.exs:1864` | select_docs replies before generation completes and never blocks the caller |  |
| SPEC-2002 | current | behaviour |  | `test/cake/conversation_test.exs:1914` | select with unknown candidate ids returns error and resets to idle |  |
| SPEC-2003 | current | behaviour |  | `test/cake/conversation_test.exs:1944` | select in idle state crashes the GenServer |  |
| SPEC-2004 | current | behaviour |  | `test/cake/conversation_test.exs:1954` | manualask in awaiting_selection state crashes the GenServer |  |
| SPEC-2005 | current | behaviour |  | `test/cake/conversation_test.exs:1981` | auto turn emits :state_change and :response_ready broadcasts |  |
| SPEC-2006 | current | behaviour |  | `test/cake/conversation_test.exs:2017` | auto turn error emits :error and :state_change broadcasts |  |
| SPEC-2007 | current | behaviour |  | `test/cake/conversation_test.exs:2036` | manual mode emits candidates_ready and state_change broadcasts |  |
| SPEC-2008 | current | behaviour |  | `test/cake/conversation_test.exs:2083` | the :decomposition opt is stored on state, defaulting to nil |  |
| SPEC-2009 | current | behaviour |  | `test/cake/conversation_test.exs:2097` | without :decomposition the original question is searched once (backward compat) |  |
| SPEC-2010 | current | behaviour |  | `test/cake/conversation_test.exs:2144` | an atomic decomposition result flows through the single-search path unchanged |  |
| SPEC-2011 | current | behaviour |  | `test/cake/conversation_test.exs:2196` | a decomposed question merges deduplicated results from every sub-question search |  |
| SPEC-2012 | current | behaviour |  | `test/cake/conversation_test.exs:2282` | a decomposition error fails the turn with that error |  |
| SPEC-2013 | current | behaviour |  | `test/cake/conversation_test.exs:2298` | dedups by retrieval-unit id, keeping the highest-relevance duplicate |  |
| SPEC-2014 | current | behaviour |  | `test/cake/conversation_test.exs:2314` | merges disjoint sub-question results into one relevance-sorted list |  |
| SPEC-2015 | current | behaviour |  | `test/cake/conversation_test.exs:2326` | empty sub-question result lists merge to an empty list |  |
| SPEC-2016 | current | behaviour |  | `test/cake/conversation_test.exs:2333` | sub-question searches run concurrently |  |
| SPEC-2017 | current | behaviour |  | `test/cake/conversation_test.exs:2390` | a timed-out sub-question search fails the turn |  |
| SPEC-2018 | current | behaviour |  | `test/cake/conversation_test.exs:2420` | one failing sub-search fails the turn even when the others succeed |  |
| SPEC-2019 | current | behaviour |  | `test/cake/conversation_test.exs:2452` | when several sub-searches fail, the lowest-index error is reported |  |
| SPEC-2020 | current | behaviour |  | `test/cake/conversation_test.exs:2479` | max_sub_search_concurrency: 1 forces sequential sub-searches |  |
| SPEC-2021 | current | behaviour |  | `test/cake/conversation_test.exs:2545` | defaults from :decomposition_max_context_tokens config, opt wins |  |
| SPEC-2022 | current | behaviour |  | `test/cake/conversation_test.exs:2566` | resolves sub-questions in dependency order, threading prior answers |  |
| SPEC-2023 | current | behaviour |  | `test/cake/conversation_test.exs:2686` | strips citation markers from intermediate answers before threading them forward |  |
| SPEC-2024 | current | behaviour |  | `test/cake/conversation_test.exs:2764` | a zero :max_context_tokens ceiling strips prior answers from every prompt |  |
| SPEC-2025 | current | behaviour |  | `test/cake/conversation_test.exs:2836` | an intermediate generation error fails the turn with that error |  |
| SPEC-2026 | current | behaviour |  | `test/cake/conversation_test.exs:2875` | defaults from :max_self_ask_iterations config, opt wins |  |
| SPEC-2027 | current | behaviour |  | `test/cake/conversation_test.exs:2912` | resolves a follow-up, then terminates on the final-answer marker |  |
| SPEC-2028 | current | behaviour |  | `test/cake/conversation_test.exs:3008` | terminates at the iteration cap and synthesizes over accumulated context |  |
| SPEC-2029 | current | behaviour |  | `test/cake/conversation_test.exs:3102` | strips stale citation markers from the extracted final answer |  |
| SPEC-2030 | current | behaviour |  | `test/cake/conversation_test.exs:3146` | a response without markers is the final answer |  |
| SPEC-2031 | current | behaviour |  | `test/cake/conversation_test.exs:3184` | an intermediate generation error fails the turn with that error |  |
| SPEC-2032 | current | behaviour |  | `test/cake/conversation_test.exs:3223` | defaults from :max_ircot_iterations config, opt wins |  |
| SPEC-2033 | current | behaviour |  | `test/cake/conversation_test.exs:3252` | resolves a retrieval round, then terminates on a null retrieval query |  |
| SPEC-2034 | current | behaviour |  | `test/cake/conversation_test.exs:3345` | terminates at the iteration cap and synthesizes over the accumulated context |  |
| SPEC-2035 | current | behaviour |  | `test/cake/conversation_test.exs:3438` | strips stale citation markers from the terminating reasoning step |  |
| SPEC-2036 | current | behaviour |  | `test/cake/conversation_test.exs:3489` | a blank retrieval query terminates the loop without searching |  |
| SPEC-2037 | current | behaviour |  | `test/cake/conversation_test.exs:3527` | a zero :max_context_tokens ceiling strips accumulated steps from the driver prompt |  |
| SPEC-2038 | current | behaviour |  | `test/cake/conversation_test.exs:3593` | an intermediate reasoning-step error fails the turn with that error |  |
| SPEC-2039 | current | behaviour |  | `test/cake/decomposition/llm_live_test.exs:26` | an obviously atomic question yields an atomic Result |  |
| SPEC-2040 | current | behaviour |  | `test/cake/decomposition/llm_live_test.exs:35` | an obviously compound question yields a dependency-free flat DAG |  |
| SPEC-2041 | current | behaviour |  | `test/cake/decomposition/llm_property_test.exs:44` | any valid JSON map from the mock yields {:ok, Result.t()} or {:error, _} |  |
| SPEC-2042 | current | behaviour |  | `test/cake/decomposition/llm_test.exs:27` | is exactly the JSON schema decompose/2 sends, so the live gate validates what production sends |  |
| SPEC-2043 | current | behaviour |  | `test/cake/decomposition/llm_test.exs:42` | sends the decomposition prompt and a JSON schema to the generation module |  |
| SPEC-2044 | current | behaviour |  | `test/cake/decomposition/llm_test.exs:57` | an atomic response produces strategy :none with no sub-questions |  |
| SPEC-2045 | current | behaviour |  | `test/cake/decomposition/llm_test.exs:69` | a decomposed response produces a dependency-free flat DAG |  |
| SPEC-2046 | current | behaviour |  | `test/cake/decomposition/llm_test.exs:86` | an empty sub-question list collapses to an atomic result |  |
| SPEC-2047 | current | behaviour |  | `test/cake/decomposition/llm_test.exs:96` | a generation error propagates wrapped in {:generation, reason} |  |
| SPEC-2048 | current | behaviour |  | `test/cake/decomposition/llm_test.exs:105` | valid JSON in an unexpected shape returns {:invalid_response, _} |  |
| SPEC-2049 | current | behaviour |  | `test/cake/decomposition/result_property_test.exs:17` | string sub-questions normalize to a degenerate flat DAG |  |
| SPEC-2050 | current | behaviour |  | `test/cake/decomposition/result_property_test.exs:33` | question_index keys are exactly 0..length-1 and map to positional entries |  |
| SPEC-2051 | current | behaviour |  | `test/cake/decomposition/result_property_test.exs:46` | valid DAG entries admit a topological order |  |
| SPEC-2052 | current | behaviour |  | `test/cake/decomposition/result_property_test.exs:62` | strategy is :sequential exactly when a dependency exists |  |
| SPEC-2053 | current | behaviour |  | `test/cake/decomposition/result_property_test.exs:74` | cyclic dependency graphs are rejected |  |
| SPEC-2054 | current | behaviour |  | `test/cake/decomposition/result_property_test.exs:80` | topological_order/1 visits every entry once, dependencies first |  |
| SPEC-2055 | current | behaviour |  | `test/cake/decomposition/result_test.exs:7` | a question with no sub-questions is atomic (strategy :none) |  |
| SPEC-2056 | current | behaviour |  | `test/cake/decomposition/result_test.exs:18` | an explicit empty sub-question list is also atomic |  |
| SPEC-2057 | current | behaviour |  | `test/cake/decomposition/result_test.exs:26` | string sub-questions normalize to a degenerate flat DAG |  |
| SPEC-2058 | current | behaviour |  | `test/cake/decomposition/result_test.exs:41` | entry maps pass through, preserving dependencies (strategy :sequential) |  |
| SPEC-2059 | current | behaviour |  | `test/cake/decomposition/result_test.exs:52` | a dependency-free entry list is strategy :flat |  |
| SPEC-2060 | current | behaviour |  | `test/cake/decomposition/result_test.exs:64` | strings and entry maps can mix, normalizing uniformly |  |
| SPEC-2061 | current | behaviour |  | `test/cake/decomposition/result_test.exs:82` | orders dependencies before their dependents regardless of position |  |
| SPEC-2062 | current | behaviour |  | `test/cake/decomposition/result_test.exs:94` | a flat decomposition resolves in positional order |  |
| SPEC-2063 | current | behaviour |  | `test/cake/decomposition/result_test.exs:103` | resolving an entry lets a lower ready index win the next tie |  |
| SPEC-2064 | current | behaviour |  | `test/cake/decomposition/result_test.exs:119` | independent entries break ties by ascending index |  |
| SPEC-2065 | current | behaviour |  | `test/cake/decomposition/result_test.exs:132` | an atomic result has an empty order |  |
| SPEC-2066 | current | behaviour |  | `test/cake/decomposition/result_test.exs:138` | an out-of-range dependency raises ArgumentError |  |
| SPEC-2067 | current | behaviour |  | `test/cake/decomposition/result_test.exs:144` | a self-dependency raises ArgumentError |  |
| SPEC-2068 | current | behaviour |  | `test/cake/decomposition/result_test.exs:153` | a dependency cycle raises ArgumentError |  |
| SPEC-2069 | current | behaviour |  | `test/cake/decomposition/result_test.exs:162` | a non-integer dependency raises ArgumentError |  |
| SPEC-2070 | current | behaviour |  | `test/cake/decomposition/result_test.exs:168` | a malformed entry raises ArgumentError |  |
| SPEC-2071 | current | behaviour |  | `test/cake/decomposition_traceability_property_test.exs:56` | every citation traces to a sub-question in the decomposition's question_index |  |
| SPEC-2072 | current | behaviour |  | `test/cake/decomposition_traceability_property_test.exs:78` | every sub-question contributing to the merged context surfaces in the chunk_map |  |
| SPEC-2073 | current | behaviour |  | `test/cake/decomposition_traceability_property_test.exs:98` | no citation references a prompt index absent from the chunk_map |  |
| SPEC-2074 | current | behaviour |  | `test/cake/decomposition_traceability_property_test.exs:119` | non-decomposed retrieval carries decomposed: false provenance end to end |  |
| SPEC-2075 | current | behaviour |  | `test/cake/documents/hexdocs/hexdoc_property_test.exs:24` | is true for the (module, version) of any persisted hexdoc |  |
| SPEC-2076 | current | behaviour |  | `test/cake/documents/hexdocs/hexdoc_property_test.exs:47` | emits one entry per def/defp clause, in source order, titled name/arity from the head |  |
| SPEC-2077 | current | behaviour |  | `test/cake/documents/hexdocs/hexdoc_property_test.exs:55` | skips every non-function form: exactly one entry per def/defp clause, however many other forms |  |
| SPEC-2078 | current | behaviour |  | `test/cake/documents/hexdocs/hexdoc_property_test.exs:64` | a string @doc is carried on the clause that follows it, and only there |  |
| SPEC-2079 | current | behaviour |  | `test/cake/documents/hexdocs/hexdoc_property_test.exs:81` | a sigil or keyword @doc is carried on the clause that follows it, like a string @doc |  |
| SPEC-2080 | current | behaviour |  | `test/cake/documents/hexdocs/hexdoc_property_test.exs:101` | every entry's text ends in the clause's own code |  |
| SPEC-2081 | current | behaviour |  | `test/cake/documents/hexdocs/hexdoc_property_test.exs:114` | every entry carries doc_attrs/0 and the row's url, package and version, and nothing else |  |
| SPEC-2082 | current | behaviour |  | `test/cake/documents/hexdocs/hexdoc_property_test.exs:146` | accepts the row bare or as {:ok, row} with the same result |  |
| SPEC-2083 | current | behaviour |  | `test/cake/documents/hexdocs/hexdoc_property_test.exs:153` | is total: any printable content yields a list, never a raise |  |
| SPEC-2084 | current | behaviour |  | `test/cake/documents/hexdocs/hexdoc_test.exs:9` | returns source and language |  |
| SPEC-2085 | current | behaviour |  | `test/cake/documents/hexdocs/hexdoc_test.exs:17` | valid with all required fields |  |
| SPEC-2086 | current | behaviour |  | `test/cake/documents/hexdocs/hexdoc_test.exs:30` | invalid when required fields are missing |  |
| SPEC-2087 | current | behaviour |  | `test/cake/documents/hexdocs/hexdoc_test.exs:42` | by_version/2 filters hexdocs by version |  |
| SPEC-2088 | current | behaviour |  | `test/cake/documents/hexdocs/hexdoc_test.exs:54` | filters hexdocs by module |  |
| SPEC-2089 | current | behaviour |  | `test/cake/documents/hexdocs/hexdoc_test.exs:64` | composes with by_version/2 to select on the (module, version) natural key |  |
| SPEC-2090 | current | behaviour |  | `test/cake/documents/hexdocs/hexdoc_test.exs:96` | extracts function docs and code from a simple module |  |
| SPEC-2091 | current | behaviour |  | `test/cake/documents/hexdocs/hexdoc_test.exs:121` | includes private functions: a defp is retrieval context like a def |  |
| SPEC-2092 | current | behaviour |  | `test/cake/documents/hexdocs/hexdoc_test.exs:134` | handles a sigil @doc (found by the property test) |  |
| SPEC-2093 | current | behaviour |  | `test/cake/documents/hexdocs/hexdoc_test.exs:153` | handles a single-key keyword @doc (found by the property test) |  |
| SPEC-2094 | current | behaviour |  | `test/cake/documents/hexdocs/hexdoc_test.exs:165` | renders a non-string keyword @doc value with inspect/1 instead of raising (review finding) |  |
| SPEC-2095 | current | behaviour |  | `test/cake/documents/hexdocs/hexdoc_test.exs:181` | module with no functions returns empty list |  |
| SPEC-2096 | current | behaviour |  | `test/cake/documents/hexdocs/hexdoc_test.exs:191` | returns empty list for non-module AST |  |
| SPEC-2097 | current | behaviour |  | `test/cake/documents/hexdocs/hexdoc_test.exs:195` | returns empty list for unparseable content |  |
| SPEC-2098 | current | behaviour |  | `test/cake/documents/hexdocs/pipeline_integration_test.exs:54` | clones the tagged release and lists the .ex sources under lib/elixir/lib |  |
| SPEC-2099 | current | behaviour |  | `test/cake/documents/hexdocs/pipeline_integration_test.exs:68` | persists raw hexdocs, parses them into ParsedDocuments, embeds and indexes them; retry_from_raw/2 needs no clone |  |
| SPEC-2100 | current | behaviour |  | `test/cake/documents/hexdocs/pipeline_test.exs:28` | persists a FailedIngest when a raw doc file cannot be read |  |
| SPEC-2101 | current | behaviour |  | `test/cake/documents/hexdocs/pipeline_test.exs:38` | skips rows already present for the same module and version |  |
| SPEC-2102 | current | behaviour |  | `test/cake/documents/hexdocs/pipeline_test.exs:58` | records a raw doc whose insert task crashes and keeps persisting the rest |  |
| SPEC-2103 | current | behaviour |  | `test/cake/documents/hexdocs/pipeline_test.exs:85` | persists a FailedIngest when a raw doc cannot be parsed |  |
| SPEC-2104 | current | behaviour |  | `test/cake/documents/parsed_document_citable_test.exs:8` | returns a map with exactly the five required keys |  |
| SPEC-2105 | current | behaviour |  | `test/cake/documents/parsed_document_citable_test.exs:24` | returns metadata map with id, label, source_ref, preview, extras |  |
| SPEC-2106 | current | behaviour |  | `test/cake/documents/parsed_document_citable_test.exs:54` | preview returns full text when text is shorter than 200 chars |  |
| SPEC-2107 | current | behaviour | V | `test/cake/documents/parsed_document_gds_test.exs:9` | declares @behaviour Cake.GDS |  |
| SPEC-2108 | current | behaviour |  | `test/cake/documents/parsed_document_gds_test.exs:14` | collection_name/0 returns the docs collection name |  |
| SPEC-2109 | current | behaviour |  | `test/cake/documents/parsed_document_gds_test.exs:18` | search_fields/0 returns title (boost 3) and text |  |
| SPEC-2110 | current | behaviour |  | `test/cake/documents/parsed_document_gds_test.exs:22` | load_from_hits/1 hydrates parsed documents from hit IDs in hit order |  |
| SPEC-2111 | current | behaviour |  | `test/cake/documents/parsed_document_gds_test.exs:53` | expand_with_neighbors/2 returns input unchanged (identity default) |  |
| SPEC-2112 | current | behaviour |  | `test/cake/documents/parsed_document_promptable_test.exs:8` | returns template with package, title, url, and text |  |
| SPEC-2113 | current | behaviour |  | `test/cake/documents/parsed_document_promptable_test.exs:22` | applies the same template regardless of :core flag |  |
| SPEC-2114 | current | behaviour |  | `test/cake/documents/parsed_document_promptable_test.exs:38` | preserves the template shape when :text is empty |  |
| SPEC-2115 | current | behaviour | V | `test/cake/documents/parsed_document_promptable_test.exs:51` | returns a String |  |
| SPEC-2116 | current | behaviour |  | `test/cake/documents/parsed_documents_test.exs:33` | raises in the caller, naming the doc, when an insert task crashes |  |
| SPEC-2117 | current | behaviour |  | `test/cake/documents/pipeline_test.exs:81` | records a document whose embed task crashes under docs.embed and embeds the rest |  |
| SPEC-2118 | current | behaviour |  | `test/cake/documents/pipeline_test.exs:109` | records a document whose embedding-persist task crashes under docs.embed_persist |  |
| SPEC-2119 | current | behaviour |  | `test/cake/documents/pipeline_test.exs:129` | passes a persist task's own result through |  |
| SPEC-2120 | current | behaviour |  | `test/cake/documents/pipeline_test.exs:136` | records a persist task that exited under the doc's package@version |  |
| SPEC-2121 | current | behaviour |  | `test/cake/documents/pipeline_test.exs:145` | rejects a docs.persist row with an error tuple instead of crashing |  |
| SPEC-2122 | current | behaviour |  | `test/cake/documents/pipeline_test.exs:155` | rejects a docs.embed row with an error tuple instead of crashing |  |
| SPEC-2123 | current | behaviour |  | `test/cake/documents/pipeline_test.exs:164` | rejects a docs.embed_persist row with an error tuple instead of crashing |  |
| SPEC-2124 | current | behaviour |  | `test/cake/documents/pipeline_test.exs:175` | returns {:error, {:unsupported_step, step}} for a docs.parse row |  |
| SPEC-2125 | current | behaviour |  | `test/cake/documents/pipeline_test.exs:182` | returns {:error, {:unsupported_step, step}} for a docs.persist_raw row |  |
| SPEC-2126 | current | behaviour |  | `test/cake/documents/pipeline_test.exs:189` | a sweep over a run holding docs.parse and docs.persist_raw rows leaves them remaining |  |
| SPEC-2127 | current | behaviour |  | `test/cake/documents/pipeline_test.exs:225` | batch_embed/5 records the model with each vector |  |
| SPEC-2128 | current | behaviour |  | `test/cake/documents/pipeline_test.exs:236` | retry/4 of a docs.embed row re-embeds under the corpus's model and records it |  |
| SPEC-2129 | current | behaviour |  | `test/cake/documents/pipeline_test.exs:249` | retry/4 refuses a model other than the corpus's, embedding nothing |  |
| SPEC-2130 | current | behaviour |  | `test/cake/documents/pipeline_test.exs:263` | retry/4 refuses when a corpus document holds a vector of unknown model (pre-#284 row) |  |
| SPEC-2131 | current | behaviour |  | `test/cake/documents/pipeline_test.exs:279` | a docs.persist retry refused for the corpus's model inserts no documents |  |
| SPEC-2132 | current | behaviour |  | `test/cake/documents/pipeline_test.exs:297` | a docs.persist retry under the corpus's model inserts, embeds and records the model |  |
| SPEC-2133 | current | behaviour |  | `test/cake/documents/pipeline_test.exs:314` | retry/4 refuses a model other than the document's own stored one |  |
| SPEC-2134 | current | behaviour |  | `test/cake/documents/pipeline_test.exs:324` | documents of another source version do not count as the corpus |  |
| SPEC-2135 | current | behaviour |  | `test/cake/embeddings_live_test.exs:27` | returns a vector of the configured dimension, every element a float |  |
| SPEC-2136 | current | behaviour |  | `test/cake/embeddings_live_test.exs:35` | reports the provider's token usage as integer counts, and nothing else in the result |  |
| SPEC-2137 | current | behaviour |  | `test/cake/embeddings_live_test.exs:44` | passes the caller's struct through untouched, nil when none was given |  |
| SPEC-2138 | current | behaviour |  | `test/cake/embeddings_live_test.exs:55` | returns the error tuple naming the 401 rather than raising |  |
| SPEC-2139 | current | behaviour |  | `test/cake/embeddings_test.exs:53` | returns {:error, message} when the configured base_url is unreachable |  |
| SPEC-2140 | current | behaviour |  | `test/cake/embeddings_test.exs:69` | the @callback embed/3 is declared with the documented arity |  |
| SPEC-2141 | current | behaviour | V | `test/cake/embeddings_test.exs:74` | Cake.Embeddings implements Cake.Embeddings.Behaviour |  |
| SPEC-2142 | current | behaviour |  | `test/cake/embeddings_test.exs:98` | echoes the input struct and returns the embedding under :attrs |  |
| SPEC-2143 | current | behaviour |  | `test/cake/embeddings_test.exs:109` | struct is nil when the input carries no struct |  |
| SPEC-2144 | current | behaviour |  | `test/cake/failed_ingests_test.exs:19` | list_failed_ingests/0 returns all failed_ingests |  |
| SPEC-2145 | current | behaviour |  | `test/cake/failed_ingests_test.exs:24` | get_failed_ingest!/1 returns the failed_ingest with given id |  |
| SPEC-2146 | current | behaviour |  | `test/cake/failed_ingests_test.exs:29` | create_failed_ingest/1 with valid data creates a failed_ingest |  |
| SPEC-2147 | current | behaviour |  | `test/cake/failed_ingests_test.exs:60` | create_failed_ingest/1 without a retry_count reads 0 before any reload |  |
| SPEC-2148 | current | behaviour |  | `test/cake/failed_ingests_test.exs:80` | create_failed_ingest/1 without a run_id returns error changeset |  |
| SPEC-2149 | current | behaviour |  | `test/cake/failed_ingests_test.exs:94` | create_failed_ingest/1 with invalid data returns error changeset |  |
| SPEC-2150 | current | behaviour |  | `test/cake/failed_ingests_test.exs:98` | update_failed_ingest/2 with valid data updates the failed_ingest |  |
| SPEC-2151 | current | behaviour |  | `test/cake/failed_ingests_test.exs:127` | update_failed_ingest/2 with invalid data returns error changeset |  |
| SPEC-2152 | current | behaviour |  | `test/cake/failed_ingests_test.exs:136` | delete_failed_ingest/1 deletes the failed_ingest |  |
| SPEC-2153 | current | behaviour |  | `test/cake/failed_ingests_test.exs:145` | change_failed_ingest/1 returns a failed_ingest changeset |  |
| SPEC-2154 | current | behaviour |  | `test/cake/gds_test.exs:7` | injects the Cake.GDS behaviour |  |
| SPEC-2155 | current | behaviour |  | `test/cake/gds_test.exs:12` | provides a default expand_with_neighbors/2 that returns units unchanged |  |
| SPEC-2156 | current | behaviour |  | `test/cake/gds_test.exs:17` | default expand_with_neighbors/2 works with an empty list |  |
| SPEC-2157 | current | behaviour |  | `test/cake/generation/anthropic_test.exs:14` | complete/3 returns {:error, {:provider_error, _}} for any call |  |
| SPEC-2158 | current | behaviour |  | `test/cake/generation/anthropic_test.exs:21` | complete/3 accepts opts without raising |  |
| SPEC-2159 | current | behaviour |  | `test/cake/generation/anthropic_test.exs:31` | complete_json/3 returns {:error, {:provider_error, _}} for any call |  |
| SPEC-2160 | current | behaviour |  | `test/cake/generation/anthropic_test.exs:40` | complete_json/3 accepts opts without raising |  |
| SPEC-2161 | current | behaviour |  | `test/cake/generation/open_ai_json_live_test.exs:36` | an atomic question round-trips as JSON that validates against the schema |  |
| SPEC-2162 | current | behaviour |  | `test/cake/generation/open_ai_json_live_test.exs:40` | a compound question round-trips as JSON that validates against the schema |  |
| SPEC-2163 | current | behaviour |  | `test/cake/generation/open_ai_json_live_test.exs:46` | a reasoning step round-trips as JSON that validates against the schema |  |
| SPEC-2164 | current | behaviour |  | `test/cake/generation/open_ai_json_live_test.exs:61` | returns {:error, {:auth, _}} on the JSON path too |  |
| SPEC-2165 | current | behaviour |  | `test/cake/generation/open_ai_live_test.exs:31` | parses a completed response into the normalized completion |  |
| SPEC-2166 | current | behaviour |  | `test/cake/generation/open_ai_live_test.exs:42` | maps a naturally finished reply to finish_reason :stop |  |
| SPEC-2167 | current | behaviour |  | `test/cake/generation/open_ai_live_test.exs:46` | normalizes usage to integer input, output and total token counts that add up |  |
| SPEC-2168 | current | behaviour |  | `test/cake/generation/open_ai_live_test.exs:58` | the endpoint accepts the temperature option the request builder sends |  |
| SPEC-2169 | current | behaviour |  | `test/cake/generation/open_ai_live_test.exs:65` | returns {:error, {:auth, _}} rather than raising or retrying |  |
| SPEC-2170 | current | behaviour |  | `test/cake/generation/open_ai_property_test.exs:182` | complete/3 never crashes on a 200 body of arbitrary shape, and a success satisfies completion() |  |
| SPEC-2171 | current | behaviour |  | `test/cake/generation/open_ai_property_test.exs:201` | complete_json/3 never crashes on arbitrary model output text |  |
| SPEC-2172 | current | behaviour |  | `test/cake/generation/open_ai_property_test.exs:219` | a 429 yields {:rate_limited, seconds \| nil}: seconds from an integer Retry-After, nil from a date or none |  |
| SPEC-2173 | current | behaviour |  | `test/cake/generation/open_ai_property_test.exs:239` | usage is normalised to the three atom keys from either provider shape, values intact |  |
| SPEC-2174 | current | behaviour |  | `test/cake/generation/open_ai_test.exs:40` | returns normalized completion on 200 with completed status |  |
| SPEC-2175 | current | behaviour |  | `test/cake/generation/open_ai_test.exs:70` | maps status=incomplete item to finish_reason :length |  |
| SPEC-2176 | current | behaviour |  | `test/cake/generation/open_ai_test.exs:89` | defaults finish_reason to :stop when status is absent on the item |  |
| SPEC-2177 | current | behaviour |  | `test/cake/generation/open_ai_test.exs:104` | defaults model to \"unknown\" when the body's model is not a string (review finding) |  |
| SPEC-2178 | current | behaviour |  | `test/cake/generation/open_ai_test.exs:116` | defaults model to \"unknown\" when body omits it |  |
| SPEC-2179 | current | behaviour |  | `test/cake/generation/open_ai_test.exs:130` | accepts legacy prompt_tokens/completion_tokens keys |  |
| SPEC-2180 | current | behaviour |  | `test/cake/generation/open_ai_test.exs:147` | falls back to zero usage when the counts are not non-negative integers (review finding) |  |
| SPEC-2181 | current | behaviour |  | `test/cake/generation/open_ai_test.exs:165` | an explicit null usage is zero usage, unlike an absent key (review finding) |  |
| SPEC-2182 | current | behaviour |  | `test/cake/generation/open_ai_test.exs:177` | falls back to zero usage when the shape is unrecognized |  |
| SPEC-2183 | current | behaviour |  | `test/cake/generation/open_ai_test.exs:196` | 401 returns {:error, {:auth, _}} |  |
| SPEC-2184 | current | behaviour |  | `test/cake/generation/open_ai_test.exs:207` | 429 with Retry-After header returns {:rate_limited, seconds} |  |
| SPEC-2185 | current | behaviour |  | `test/cake/generation/open_ai_test.exs:219` | 429 without Retry-After returns {:rate_limited, nil} |  |
| SPEC-2186 | current | behaviour |  | `test/cake/generation/open_ai_test.exs:230` | 500 returns {:error, {:http, 500, body}} |  |
| SPEC-2187 | current | behaviour |  | `test/cake/generation/open_ai_test.exs:241` | 400 returns {:error, {:http, 400, body}} |  |
| SPEC-2188 | current | behaviour |  | `test/cake/generation/open_ai_test.exs:258` | transport timeout returns {:error, {:timeout, _}} |  |
| SPEC-2189 | current | behaviour |  | `test/cake/generation/open_ai_test.exs:267` | transport connection refused returns {:error, {:transport, _}} |  |
| SPEC-2190 | current | behaviour |  | `test/cake/generation/open_ai_test.exs:282` | a body that is not a map returns {:malformed_response, _, body} (review finding) |  |
| SPEC-2191 | current | behaviour |  | `test/cake/generation/open_ai_test.exs:289` | missing output key returns {:malformed_response, _, body} |  |
| SPEC-2192 | current | behaviour |  | `test/cake/generation/open_ai_test.exs:300` | missing usage key returns {:malformed_response, _, body} |  |
| SPEC-2193 | current | behaviour |  | `test/cake/generation/open_ai_test.exs:309` | no item has a content key returns {:malformed_response, _, output} |  |
| SPEC-2194 | current | behaviour |  | `test/cake/generation/open_ai_test.exs:324` | empty text in content returns {:empty_response, block} |  |
| SPEC-2195 | current | behaviour |  | `test/cake/generation/open_ai_test.exs:339` | non-string text in the content block returns {:malformed_response, _, _} (review finding) |  |
| SPEC-2196 | current | behaviour |  | `test/cake/generation/open_ai_test.exs:351` | unexpected content structure returns {:malformed_response, _, _} |  |
| SPEC-2197 | current | behaviour |  | `test/cake/generation/open_ai_test.exs:370` | sends messages and model in JSON body |  |
| SPEC-2198 | current | behaviour |  | `test/cake/generation/open_ai_test.exs:394` | includes temperature when passed in opts |  |
| SPEC-2199 | current | behaviour |  | `test/cake/generation/open_ai_test.exs:409` | omits temperature when not passed |  |
| SPEC-2200 | current | behaviour |  | `test/cake/generation/open_ai_test.exs:424` | sends Bearer auth header from config |  |
| SPEC-2201 | current | behaviour |  | `test/cake/generation/open_ai_test.exs:447` | returns {:ok, %{parsed}} when the model output matches the schema |  |
| SPEC-2202 | current | behaviour |  | `test/cake/generation/open_ai_test.exs:462` | decodes a decomposed-shape payload |  |
| SPEC-2203 | current | behaviour |  | `test/cake/generation/open_ai_test.exs:473` | valid JSON that violates the schema returns {:error, {:malformed_json, _, _}} |  |
| SPEC-2204 | current | behaviour |  | `test/cake/generation/open_ai_test.exs:482` | non-JSON model output returns {:error, {:malformed_json, _, _}} |  |
| SPEC-2205 | current | behaviour |  | `test/cake/generation/open_ai_test.exs:491` | empty model output surfaces as {:error, {:empty_response, _}} |  |
| SPEC-2206 | current | behaviour |  | `test/cake/generation/open_ai_test.exs:500` | HTTP and transport errors propagate through the shared taxonomy |  |
| SPEC-2207 | current | behaviour |  | `test/cake/generation/open_ai_test.exs:513` | requests structured JSON output carrying the schema |  |
| SPEC-2208 | retired | behaviour |  | `test/cake/hexdocs_test.exs:13` | list_hexdocs/0 returns all hexdocs | test removed |
| SPEC-2209 | retired | behaviour |  | `test/cake/hexdocs_test.exs:18` | get_hexdoc!/1 returns the hexdoc with given id | test removed |
| SPEC-2210 | current | behaviour |  | `test/cake/hexdocs_test.exs:13` | create_hexdoc/1 with valid data creates a hexdoc |  |
| SPEC-2211 | current | behaviour |  | `test/cake/hexdocs_test.exs:30` | create_hexdoc/1 with invalid data returns error changeset |  |
| SPEC-2212 | retired | behaviour |  | `test/cake/hexdocs_test.exs:44` | update_hexdoc/2 with valid data updates the hexdoc | test removed |
| SPEC-2213 | retired | behaviour |  | `test/cake/hexdocs_test.exs:63` | update_hexdoc/2 with invalid data returns error changeset | test removed |
| SPEC-2214 | retired | behaviour |  | `test/cake/hexdocs_test.exs:69` | delete_hexdoc/1 deletes the hexdoc | test removed |
| SPEC-2215 | retired | behaviour |  | `test/cake/hexdocs_test.exs:75` | change_hexdoc/1 returns a hexdoc changeset | test removed |
| SPEC-2216 | current | behaviour |  | `test/cake/hexdocs_test.exs:38` | returns true when a hexdoc with that module and version exists |  |
| SPEC-2217 | current | behaviour |  | `test/cake/hexdocs_test.exs:43` | returns false when no hexdoc matches |  |
| SPEC-2218 | current | behaviour |  | `test/cake/hexdocs_test.exs:47` | returns false when the module matches but the version differs |  |
| SPEC-2219 | current | behaviour |  | `test/cake/hexdocs_test.exs:52` | returns false when the version matches but the module differs |  |
| SPEC-2220 | current | behaviour |  | `test/cake/hexdocs_test.exs:57` | tolerates pre-existing duplicates of the same key (the point of dupe detection) |  |
| SPEC-2221 | current | behaviour |  | `test/cake/jobs/document_ingestion_job_integration_test.exs:45` | a drained job runs the real Hexdocs pipeline from its args: raw rows, parsed rows, real index |  |
| SPEC-2222 | current | behaviour |  | `test/cake/jobs/document_ingestion_job_integration_test.exs:76` | a job whose download fails (no such tag) fails the attempt and persists the pipeline-fatal row |  |
| SPEC-2223 | current | behaviour |  | `test/cake/jobs/document_ingestion_job_test.exs:53` | successfully enqueues a job with a pipeline module atom |  |
| SPEC-2224 | current | behaviour |  | `test/cake/jobs/document_ingestion_job_test.exs:71` | converts Elixir module prefix correctly |  |
| SPEC-2225 | current | behaviour |  | `test/cake/jobs/document_ingestion_job_test.exs:85` | successfully enqueues a job with a string pipeline module name |  |
| SPEC-2226 | current | behaviour |  | `test/cake/jobs/document_ingestion_job_test.exs:100` | successfully enqueues a job with version tuple |  |
| SPEC-2227 | current | behaviour |  | `test/cake/jobs/document_ingestion_job_test.exs:117` | validates all required parameters |  |
| SPEC-2228 | current | behaviour |  | `test/cake/jobs/document_ingestion_job_test.exs:130` | handles different version numbers |  |
| SPEC-2229 | current | behaviour | V | `test/cake/jobs/document_ingestion_job_test.exs:146` | sets correct queue |  |
| SPEC-2230 | current | behaviour |  | `test/cake/jobs/document_ingestion_job_test.exs:158` | sets max_attempts to 3 |  |
| SPEC-2231 | current | behaviour |  | `test/cake/jobs/document_ingestion_job_test.exs:177` | successfully performs the ingestion pipeline |  |
| SPEC-2232 | current | behaviour |  | `test/cake/jobs/document_ingestion_job_test.exs:206` | logs error when pipeline fails |  |
| SPEC-2233 | current | behaviour |  | `test/cake/jobs/document_ingestion_job_test.exs:228` | correctly parses version from job args |  |
| SPEC-2234 | current | behaviour |  | `test/cake/jobs/document_ingestion_job_test.exs:244` | converts embedding_service string to atom |  |
| SPEC-2235 | current | behaviour |  | `test/cake/jobs/document_ingestion_job_test.exs:267` | job is properly enqueued and can be executed |  |
| SPEC-2236 | current | behaviour |  | `test/cake/jobs/document_ingestion_job_test.exs:290` | draining the queue executes the job |  |
| SPEC-2237 | current | behaviour |  | `test/cake/jobs/document_ingestion_job_test.exs:311` | multiple jobs can be enqueued |  |
| SPEC-2238 | current | behaviour |  | `test/cake/jobs/document_ingestion_job_test.exs:344` | failed jobs can be retried |  |
| SPEC-2239 | current | behaviour |  | `test/cake/jobs/document_ingestion_job_test.exs:360` | job args are properly serialized and deserialized |  |
| SPEC-2240 | current | behaviour |  | `test/cake/jobs/document_ingestion_job_test.exs:384` | returns error tuple when pipeline fails |  |
| SPEC-2241 | current | behaviour |  | `test/cake/jobs/document_ingestion_job_test.exs:405` | handles non-existent pipeline module gracefully |  |
| SPEC-2242 | current | behaviour |  | `test/cake/jobs/document_ingestion_job_test.exs:428` | logs start of ingestion |  |
| SPEC-2243 | current | behaviour |  | `test/cake/jobs/document_ingestion_job_test.exs:451` | logs success message on completion |  |
| SPEC-2244 | current | behaviour |  | `test/cake/live_llm_case_test.exs:10` | the template hands the test live configuration |  |
| SPEC-2245 | current | behaviour |  | `test/cake/live_llm_case_test.exs:68` | reads the key from OPENAI_KEY, the variable runtime.exs reads in prod |  |
| SPEC-2246 | current | behaviour |  | `test/cake/live_llm_case_test.exs:75` | fails loudly, naming the variable, when it is unset |  |
| SPEC-2247 | current | behaviour |  | `test/cake/live_llm_case_test.exs:81` | treats a blank value as absent (an unset GitHub secret arrives as an empty string) |  |
| SPEC-2248 | current | behaviour |  | `test/cake/live_llm_case_test.exs:91` | points Cake.Embeddings at the real endpoint with the key and no Req.Test plug |  |
| SPEC-2249 | current | behaviour |  | `test/cake/live_llm_case_test.exs:101` | points Cake.Generation.OpenAI at the real Responses endpoint with the key and no plug |  |
| SPEC-2250 | current | behaviour |  | `test/cake/live_llm_case_test.exs:111` | returns what it replaced, nil for a block that had no config |  |
| SPEC-2251 | current | behaviour |  | `test/cake/live_llm_case_test.exs:121` | a second call replaces the key — how a test provokes the provider's auth error |  |
| SPEC-2252 | current | behaviour |  | `test/cake/live_llm_case_test.exs:134` | is false under the unit-test config, which routes Generation through Req.Test |  |
| SPEC-2253 | current | behaviour |  | `test/cake/live_llm_case_test.exs:138` | is true once configure_live!/1 has run |  |
| SPEC-2254 | current | behaviour |  | `test/cake/live_llm_case_test.exs:145` | is the :response_model Cake.Conversation is configured with, not :default_response_model |  |
| SPEC-2255 | current | behaviour |  | `test/cake/live_llm_case_test.exs:152` | puts back the replaced config, deleting a block that had none |  |
| SPEC-2256 | current | behaviour |  | `test/cake/live_llm_case_test.exs:169` | tags every test :llm and runs the module synchronously |  |
| SPEC-2257 | current | behaviour |  | `test/cake/live_llm_case_test.exs:178` | refuses async: true — the config it swaps is global to the VM |  |
| SPEC-2258 | current | behaviour |  | `test/cake/parse_books_property_test.exs:24` | any prefix of a valid PDF yields a result tuple, never a crash |  |
| SPEC-2259 | current | behaviour |  | `test/cake/parse_books_property_test.exs:32` | arbitrary bytes yield {:error, reason} with a string reason |  |
| SPEC-2260 | current | behaviour |  | `test/cake/parse_books_property_test.exs:39` | every fixture loads to a result tuple |  |
| SPEC-2261 | current | behaviour |  | `test/cake/parse_books_test.exs:29` | returns every page's text in page order |  |
| SPEC-2262 | current | behaviour |  | `test/cake/parse_books_test.exs:49` | decodes into the PdfExtraction and PageContent struct shapes |  |
| SPEC-2263 | current | behaviour |  | `test/cake/parse_books_test.exs:67` | reads the metadata title from the Info dictionary |  |
| SPEC-2264 | current | behaviour |  | `test/cake/parse_books_test.exs:71` | returns a nil title when the PDF has no Info dictionary |  |
| SPEC-2265 | current | behaviour |  | `test/cake/parse_books_test.exs:75` | passes a junk metadata title through unchanged (#86) |  |
| SPEC-2266 | current | behaviour |  | `test/cake/parse_books_test.exs:82` | returns pages with no text as pages with empty text, not as skipped |  |
| SPEC-2267 | current | behaviour |  | `test/cake/parse_books_test.exs:95` | reports the page that fails extraction in skipped and keeps the rest |  |
| SPEC-2268 | current | behaviour |  | `test/cake/parse_books_test.exs:111` | returns {:error, reason} for a truncated PDF instead of crashing the NIF |  |
| SPEC-2269 | current | behaviour |  | `test/cake/parse_books_test.exs:116` | returns {:error, reason} for an empty binary |  |
| SPEC-2270 | current | behaviour |  | `test/cake/parse_books_test.exs:121` | returns {:error, reason} for bytes with no PDF header |  |
| SPEC-2271 | current | behaviour |  | `test/cake/parsed_document_test.exs:13` | list_parsed_documents/0 returns all parsed_documents |  |
| SPEC-2272 | retired | behaviour |  | `test/cake/parsed_document_test.exs:18` | get_parsed_documents!/1 returns the parsed_documents with given id | test removed |
| SPEC-2273 | retired | behaviour |  | `test/cake/parsed_document_test.exs:23` | create_parsed_documents/1 with valid data creates a parsed_documents | test removed |
| SPEC-2274 | retired | behaviour |  | `test/cake/parsed_document_test.exs:46` | create_parsed_documents/1 with invalid data returns error changeset | test removed |
| SPEC-2275 | retired | behaviour |  | `test/cake/parsed_document_test.exs:50` | create_parsed_documents/1 without text returns error changeset | test removed |
| SPEC-2276 | current | behaviour |  | `test/cake/parsed_document_test.exs:35` | update_parsed_documents/2 with valid data updates the parsed_documents |  |
| SPEC-2277 | current | behaviour |  | `test/cake/parsed_document_test.exs:58` | update_parsed_documents/2 with invalid data returns error changeset |  |
| SPEC-2278 | retired | behaviour |  | `test/cake/parsed_document_test.exs:98` | delete_parsed_documents/1 deletes the parsed_documents | test removed |
| SPEC-2279 | retired | behaviour |  | `test/cake/parsed_document_test.exs:107` | change_parsed_documents/1 returns a parsed_documents changeset | test removed |
| SPEC-2280 | current | behaviour |  | `test/cake/parsed_document_test.exs:71` | returns false when no matching record exists |  |
| SPEC-2281 | current | behaviour |  | `test/cake/parsed_document_test.exs:75` | returns true when a record with the same natural key exists |  |
| SPEC-2282 | current | behaviour |  | `test/cake/parsed_document_test.exs:86` | returns false when source differs |  |
| SPEC-2283 | current | behaviour |  | `test/cake/parsed_document_test.exs:97` | returns false when version differs |  |
| SPEC-2284 | current | behaviour |  | `test/cake/parsed_document_test.exs:108` | returns false when package differs |  |
| SPEC-2285 | current | behaviour |  | `test/cake/parsed_document_test.exs:119` | returns false when title differs |  |
| SPEC-2286 | current | behaviour |  | `test/cake/pipelines_property_test.exs:86` | returns {:error, {step, reason}} and persists exactly one matching fatal row |  |
| SPEC-2287 | current | behaviour |  | `test/cake/pipelines_property_test.exs:116` | persists exactly one matching fatal row tagged step \"ingest\" |  |
| SPEC-2288 | current | behaviour |  | `test/cake/pipelines_property_test.exs:144` | passes through every {:ok, value} in input order |  |
| SPEC-2289 | current | behaviour |  | `test/cake/pipelines_property_test.exs:161` | drops every {:error, _} and persists one non-fatal row per error |  |
| SPEC-2290 | current | behaviour |  | `test/cake/pipelines_search_backend_property_test.exs:57` | a crashed index task never aborts the run: survivors are indexed, crashes recorded by id |  |
| SPEC-2291 | current | behaviour |  | `test/cake/pipelines_search_backend_test.exs:40` | passes indexed documents through and records nothing |  |
| SPEC-2292 | current | behaviour |  | `test/cake/pipelines_search_backend_test.exs:52` | records a backend error under the failing document's id |  |
| SPEC-2293 | current | behaviour |  | `test/cake/pipelines_search_backend_test.exs:75` | records a timed-out index task under the failing document's id |  |
| SPEC-2294 | current | behaviour |  | `test/cake/pipelines_search_backend_test.exs:110` | records a crashed index task under the failing document's id and keeps indexing |  |
| SPEC-2295 | current | behaviour |  | `test/cake/pipelines_test.exs:66` | build_context/4 with a {major, minor, patch} tuple stringifies the version |  |
| SPEC-2296 | current | behaviour |  | `test/cake/pipelines_test.exs:77` | build_context/4 assigns a fresh UUID run_id to every call |  |
| SPEC-2297 | current | behaviour |  | `test/cake/pipelines_test.exs:86` | build_context/4 accepts an already-stringified version |  |
| SPEC-2298 | current | behaviour |  | `test/cake/pipelines_test.exs:95` | accepts a %Context{} and interpolates the version |  |
| SPEC-2299 | current | behaviour |  | `test/cake/pipelines_test.exs:104` | raises FunctionClauseError when given a raw version string |  |
| SPEC-2300 | current | behaviour |  | `test/cake/pipelines_test.exs:113` | raises FunctionClauseError when given a non-Context map |  |
| SPEC-2301 | current | behaviour |  | `test/cake/pipelines_test.exs:121` | accepts a %Context{} without crashing |  |
| SPEC-2302 | current | behaviour |  | `test/cake/pipelines_test.exs:131` | raises FunctionClauseError when given a raw version string |  |
| SPEC-2303 | current | behaviour |  | `test/cake/pipelines_test.exs:144` | returns {:ok, summary} with the version message and full-success counts |  |
| SPEC-2304 | current | behaviour |  | `test/cake/pipelines_test.exs:162` | full success (no failures) returns {:ok, summary} |  |
| SPEC-2305 | current | behaviour |  | `test/cake/pipelines_test.exs:167` | partial success reports the failures in the summary, not as clean success |  |
| SPEC-2306 | current | behaviour |  | `test/cake/pipelines_test.exs:173` | a non-empty run where nothing made it through is an error |  |
| SPEC-2307 | current | behaviour |  | `test/cake/pipelines_test.exs:178` | an empty run (nothing in, nothing failed) is a vacuous success |  |
| SPEC-2308 | current | behaviour |  | `test/cake/pipelines_test.exs:184` | counts only non-fatal failures matching the run's identity |  |
| SPEC-2309 | current | behaviour |  | `test/cake/pipelines_test.exs:204` | counts only this run's failures, not a concurrent run's |  |
| SPEC-2310 | current | behaviour |  | `test/cake/pipelines_test.exs:216` | detuple_with_logging/3 tags persisted item failures with the run_id |  |
| SPEC-2311 | current | behaviour |  | `test/cake/pipelines_test.exs:226` | handle_ingest_error/2 tags the persisted fatal row with the run_id |  |
| SPEC-2312 | current | behaviour |  | `test/cake/pipelines_test.exs:241` | does not count a concurrent run's failures in its own summary |  |
| SPEC-2313 | current | behaviour |  | `test/cake/pipelines_test.exs:262` | total failure: every embedding fails, so nothing is ingested -> {:error, _} |  |
| SPEC-2314 | current | behaviour |  | `test/cake/pipelines_test.exs:276` | routes the {:error, step, reason} tuple through handle_ingest_error/2 |  |
| SPEC-2315 | current | behaviour |  | `test/cake/pipelines_test.exs:288` | persists a pipeline-fatal FailedIngest row tagged with the Context fields |  |
| SPEC-2316 | current | behaviour |  | `test/cake/pipelines_test.exs:309` | passes through {:ok, value} tuples, unwrapped |  |
| SPEC-2317 | current | behaviour |  | `test/cake/pipelines_test.exs:318` | filters out {:error, reason} tuples and persists failures |  |
| SPEC-2318 | current | behaviour |  | `test/cake/pipelines_test.exs:330` | filters out unexpected non-tuple values and persists failures |  |
| SPEC-2319 | current | behaviour |  | `test/cake/pipelines_test.exs:344` | persists a FailedIngest with the step name and error info |  |
| SPEC-2320 | current | behaviour |  | `test/cake/pipelines_test.exs:355` | logs an error naming the changeset problems when the failure row is rejected |  |
| SPEC-2321 | current | behaviour |  | `test/cake/pipelines_test.exs:374` | handles {:error, step, error} with atom step |  |
| SPEC-2322 | current | behaviour |  | `test/cake/pipelines_test.exs:382` | handles {:error, error} without step |  |
| SPEC-2323 | current | behaviour |  | `test/cake/pipelines_test.exs:401` | returns {0, 0} when no failures exist |  |
| SPEC-2324 | current | behaviour |  | `test/cake/pipelines_test.exs:405` | leaves another run's failures alone |  |
| SPEC-2325 | current | behaviour |  | `test/cake/pipelines_test.exs:415` | retries failures and counts resolved |  |
| SPEC-2326 | current | behaviour |  | `test/cake/pipelines_test.exs:432` | stops early when no progress is made |  |
| SPEC-2327 | current | behaviour | V | `test/cake/pipelines_test.exs:446` | respects max_sweeps option |  |
| SPEC-2328 | current | behaviour |  | `test/cake/prompt/ircot_live_test.exs:35` | every step validates and classifies, and a trivial question ends with a null retrieval_query within the cap |  |
| SPEC-2329 | current | behaviour |  | `test/cake/prompt/self_ask_live_test.exs:38` | the markers this suite pins are the ones the driver prompt teaches |  |
| SPEC-2330 | current | behaviour |  | `test/cake/prompt/self_ask_live_test.exs:45` | every driver reply carries a marker, and a trivial question reaches the final answer within the cap |  |
| SPEC-2331 | current | behaviour |  | `test/cake/prompt_property_test.exs:69` | every formatted chunk appears in the system message |  |
| SPEC-2332 | current | behaviour |  | `test/cake/prompt_property_test.exs:84` | formatted chunks appear in indexed order in the system message |  |
| SPEC-2333 | current | behaviour |  | `test/cake/prompt_property_test.exs:113` | count of [N] markers in the system message equals length(indexed_chunks) |  |
| SPEC-2334 | current | behaviour |  | `test/cake/prompt_property_test.exs:136` | the user message at the tail equals the question verbatim |  |
| SPEC-2335 | current | behaviour |  | `test/cake/prompt_property_test.exs:147` | build/4 with empty indexed_chunks uses the no-context system message |  |
| SPEC-2336 | current | behaviour |  | `test/cake/prompt_property_test.exs:192` | prepare_context/2 output length is bounded by max_chunks and input length |  |
| SPEC-2337 | current | behaviour |  | `test/cake/prompt_property_test.exs:207` | prepare_context/2 all output results have a score that meets the relevance floor |  |
| SPEC-2338 | current | behaviour |  | `test/cake/prompt_property_test.exs:222` | prepare_context/2 keeps every scored result that meets the floor, in order, up to max_chunks |  |
| SPEC-2339 | current | behaviour |  | `test/cake/prompt_property_test.exs:239` | prepare_context/2 indices are dense 1..N |  |
| SPEC-2340 | current | behaviour |  | `test/cake/prompt_property_test.exs:253` | prepare_context/2 each result's prompt_index matches its tuple position |  |
| SPEC-2341 | current | behaviour |  | `test/cake/prompt_property_test.exs:266` | prepare_context/2 context quality is :none iff output is empty |  |
| SPEC-2342 | current | behaviour |  | `test/cake/prompt_property_test.exs:293` | history_messages/1 always returns an even number of messages |  |
| SPEC-2343 | current | behaviour |  | `test/cake/prompt_property_test.exs:300` | history_messages/1 output length is bounded by 2 * max_history_exchanges |  |
| SPEC-2344 | current | behaviour |  | `test/cake/prompt_property_test.exs:307` | history_messages/1 alternates user and assistant roles |  |
| SPEC-2345 | current | behaviour |  | `test/cake/prompt_property_test.exs:319` | history_messages/1 content matches the tail of complete input pairs |  |
| SPEC-2346 | current | behaviour |  | `test/cake/prompt_property_test.exs:337` | decomposition_prompt/1 is [system, user] with the question verbatim |  |
| SPEC-2347 | current | behaviour |  | `test/cake/prompt_property_test.exs:368` | fit_answer_pairs/2 never exceeds the configured ceiling |  |
| SPEC-2348 | current | behaviour |  | `test/cake/prompt_property_test.exs:376` | fit_answer_pairs/2 keeps a maximal suffix — newest pairs survive |  |
| SPEC-2349 | current | behaviour |  | `test/cake/prompt_property_test.exs:400` | self_ask_prompt/3 is [system, user] with the question verbatim and both markers |  |
| SPEC-2350 | current | behaviour |  | `test/cake/prompt_property_test.exs:410` | parse_self_ask_response/1 totally classifies responses into final or follow_up |  |
| SPEC-2351 | current | behaviour |  | `test/cake/prompt_property_test.exs:427` | a trailing follow-up line parses to that follow-up question |  |
| SPEC-2352 | current | behaviour |  | `test/cake/prompt_property_test.exs:436` | a final-answer marker parses to the text after it, whatever precedes it |  |
| SPEC-2353 | current | behaviour |  | `test/cake/prompt_property_test.exs:449` | estimate_tokens/1 is the character count over four, rounded up, and zero only for the empty string |  |
| SPEC-2354 | current | behaviour |  | `test/cake/prompt_property_test.exs:484` | ircot_prompt/3 is [system, user] with the question verbatim, and a zero budget folds nothing in |  |
| SPEC-2355 | current | behaviour |  | `test/cake/prompt_property_test.exs:493` | ircot_prompt/3 keeps the newest suffix of steps whose summed cost fits the budget |  |
| SPEC-2356 | current | behaviour |  | `test/cake/prompt_property_test.exs:525` | parse_ircot_response/1 is total over schema-valid replies: a blank or null query is :done, anything else :continue |  |
| SPEC-2357 | current | behaviour |  | `test/cake/prompt_test.exs:53` | filters chunks below relevance floor |  |
| SPEC-2358 | current | behaviour |  | `test/cake/prompt_test.exs:60` | trims to chunk ceiling |  |
| SPEC-2359 | current | behaviour |  | `test/cake/prompt_test.exs:66` | relevance floor applies before chunk ceiling |  |
| SPEC-2360 | current | behaviour |  | `test/cake/prompt_test.exs:76` | all chunks below threshold returns :none |  |
| SPEC-2361 | current | behaviour |  | `test/cake/prompt_test.exs:81` | empty input returns :none |  |
| SPEC-2362 | current | behaviour |  | `test/cake/prompt_test.exs:85` | indices are dense after filtering |  |
| SPEC-2363 | current | behaviour |  | `test/cake/prompt_test.exs:99` | uses default opts when none provided |  |
| SPEC-2364 | current | behaviour |  | `test/cake/prompt_test.exs:108` | a result with no relevance score never passes the floor |  |
| SPEC-2365 | current | behaviour |  | `test/cake/prompt_test.exs:118` | unscored results alone return :none, even at a zero floor |  |
| SPEC-2366 | current | behaviour |  | `test/cake/prompt_test.exs:125` | first turn with good context |  |
| SPEC-2367 | current | behaviour |  | `test/cake/prompt_test.exs:138` | first turn with no context (Case B) |  |
| SPEC-2368 | current | behaviour |  | `test/cake/prompt_test.exs:149` | subsequent turn with good context includes history |  |
| SPEC-2369 | current | behaviour |  | `test/cake/prompt_test.exs:159` | subsequent turn with no context |  |
| SPEC-2370 | current | behaviour |  | `test/cake/prompt_test.exs:169` | history messages are in chronological order |  |
| SPEC-2371 | current | behaviour | V | `test/cake/prompt_test.exs:185` | at truncation boundary |  |
| SPEC-2372 | current | behaviour | V | `test/cake/prompt_test.exs:191` | truncates above boundary |  |
| SPEC-2373 | current | behaviour |  | `test/cake/prompt_test.exs:199` | below boundary returns all |  |
| SPEC-2374 | current | behaviour |  | `test/cake/prompt_test.exs:205` | empty history returns empty list |  |
| SPEC-2375 | current | behaviour |  | `test/cake/prompt_test.exs:209` | odd-length history drops trailing unpaired question |  |
| SPEC-2376 | current | behaviour |  | `test/cake/prompt_test.exs:216` | prepends [N] to Cake.Promptable.prompt_context/1 |  |
| SPEC-2377 | current | behaviour |  | `test/cake/prompt_test.exs:229` | delegates nil-section-title rendering to Promptable |  |
| SPEC-2378 | current | behaviour |  | `test/cake/prompt_test.exs:236` | works polymorphically for any Promptable (ParsedDocument) |  |
| SPEC-2379 | current | behaviour | V | `test/cake/prompt_test.exs:258` | contains citation instructions |  |
| SPEC-2380 | current | behaviour |  | `test/cake/prompt_test.exs:268` | contains the context block |  |
| SPEC-2381 | current | behaviour |  | `test/cake/prompt_test.exs:274` | does not contain no-context language |  |
| SPEC-2382 | current | behaviour | V | `test/cake/prompt_test.exs:281` | contains refusal language |  |
| SPEC-2383 | current | behaviour |  | `test/cake/prompt_test.exs:287` | does not contain a context block |  |
| SPEC-2384 | current | behaviour |  | `test/cake/prompt_test.exs:294` | returns a system message followed by the question as the user message |  |
| SPEC-2385 | current | behaviour |  | `test/cake/prompt_test.exs:303` | system prompt documents the atomic JSON shape |  |
| SPEC-2386 | current | behaviour |  | `test/cake/prompt_test.exs:309` | system prompt documents the decomposed JSON shape |  |
| SPEC-2387 | current | behaviour |  | `test/cake/prompt_test.exs:319` | approximates four characters per token, rounding up |  |
| SPEC-2388 | current | behaviour |  | `test/cake/prompt_test.exs:328` | a generous ceiling keeps every pair |  |
| SPEC-2389 | current | behaviour |  | `test/cake/prompt_test.exs:334` | a zero ceiling keeps nothing |  |
| SPEC-2390 | current | behaviour |  | `test/cake/prompt_test.exs:340` | a zero ceiling keeps nothing even when every pair is zero-cost |  |
| SPEC-2391 | current | behaviour |  | `test/cake/prompt_test.exs:344` | drops the oldest pairs first when the ceiling is hit |  |
| SPEC-2392 | current | behaviour |  | `test/cake/prompt_test.exs:354` | folds kept prior answers into the system message ahead of the current question |  |
| SPEC-2393 | current | behaviour |  | `test/cake/prompt_test.exs:378` | with no prior answers it matches build/4 exactly |  |
| SPEC-2394 | current | behaviour |  | `test/cake/prompt_test.exs:392` | evicts the oldest pair when the ceiling only fits the newest |  |
| SPEC-2395 | current | behaviour |  | `test/cake/prompt_test.exs:410` | a zero ceiling produces the plain build/4 prompt |  |
| SPEC-2396 | current | behaviour |  | `test/cake/prompt_test.exs:427` | returns a system message followed by the question as the user message |  |
| SPEC-2397 | current | behaviour |  | `test/cake/prompt_test.exs:434` | system message documents both self-ask markers verbatim |  |
| SPEC-2398 | current | behaviour |  | `test/cake/prompt_test.exs:442` | folds kept follow-up/answer pairs into the system message |  |
| SPEC-2399 | current | behaviour |  | `test/cake/prompt_test.exs:456` | evicts the oldest pair when the ceiling only fits the newest |  |
| SPEC-2400 | current | behaviour |  | `test/cake/prompt_test.exs:472` | a zero ceiling matches the no-pairs prompt exactly |  |
| SPEC-2401 | current | behaviour |  | `test/cake/prompt_test.exs:481` | a final-answer marker yields {:final, _} with the text after the marker |  |
| SPEC-2402 | current | behaviour |  | `test/cake/prompt_test.exs:488` | a follow-up marker yields {:follow_up, _} with the first line after the marker |  |
| SPEC-2403 | current | behaviour |  | `test/cake/prompt_test.exs:495` | the final-answer marker wins when both markers appear |  |
| SPEC-2404 | current | behaviour |  | `test/cake/prompt_test.exs:505` | the last follow-up marker wins when several appear |  |
| SPEC-2405 | current | behaviour |  | `test/cake/prompt_test.exs:515` | a response with no markers is the final answer, trimmed |  |
| SPEC-2406 | current | behaviour |  | `test/cake/prompt_test.exs:520` | a follow-up marker with nothing after it falls back to {:final, _} |  |
| SPEC-2407 | current | behaviour |  | `test/cake/prompt_test.exs:527` | a final-answer marker with nothing after it falls back to the whole response |  |
| SPEC-2408 | current | behaviour |  | `test/cake/prompt_test.exs:538` | returns a system message followed by the question as the user message |  |
| SPEC-2409 | current | behaviour |  | `test/cake/prompt_test.exs:545` | system message documents the reasoning/retrieval_query JSON shape |  |
| SPEC-2410 | current | behaviour |  | `test/cake/prompt_test.exs:555` | folds each kept step's reasoning and retrieved context into the system message |  |
| SPEC-2411 | current | behaviour |  | `test/cake/prompt_test.exs:570` | evicts the oldest step — reasoning and context together — when the ceiling only fits the newest |  |
| SPEC-2412 | current | behaviour |  | `test/cake/prompt_test.exs:590` | a zero ceiling matches the no-steps prompt exactly |  |
| SPEC-2413 | current | behaviour |  | `test/cake/prompt_test.exs:597` | a zero ceiling strips even zero-cost steps (no scaffolding survives) |  |
| SPEC-2414 | current | behaviour |  | `test/cake/prompt_test.exs:613` | constrains the response to exactly the reasoning and retrieval_query fields |  |
| SPEC-2415 | current | behaviour |  | `test/cake/prompt_test.exs:625` | retrieval_query is nullable, reasoning is not |  |
| SPEC-2416 | current | behaviour |  | `test/cake/prompt_test.exs:635` | a string retrieval query yields {:continue, reasoning, query} |  |
| SPEC-2417 | current | behaviour |  | `test/cake/prompt_test.exs:646` | a null retrieval query yields {:done, reasoning} |  |
| SPEC-2418 | current | behaviour |  | `test/cake/prompt_test.exs:653` | a blank retrieval query is completion, not a search for whitespace |  |
| SPEC-2419 | current | behaviour |  | `test/cake/prompt_test.exs:660` | reasoning and query are trimmed |  |
| SPEC-2420 | current | behaviour |  | `test/cake/release_test.exs:18` | reports one result per configured repo and applies nothing to a migrated database |  |
| SPEC-2421 | current | behaviour |  | `test/cake/release_test.exs:23` | leaves the recorded migrations as they were |  |
| SPEC-2422 | current | behaviour |  | `test/cake/release_test.exs:33` | rolls back nothing when the target version is newer than every migration |  |
| SPEC-2423 | current | behaviour |  | `test/cake/responses_property_test.exs:104` | process/3 never crashes and always returns a %Result{} |  |
| SPEC-2424 | current | behaviour |  | `test/cake/responses_property_test.exs:114` | process/3 result fields have the documented shapes |  |
| SPEC-2425 | current | behaviour |  | `test/cake/responses_property_test.exs:130` | every citation in the result corresponds to a chunk_map entry |  |
| SPEC-2426 | current | behaviour |  | `test/cake/responses_property_test.exs:143` | build_citation_map/1 keys exactly match the indexed_chunks indices |  |
| SPEC-2427 | current | behaviour |  | `test/cake/responses_property_test.exs:155` | process/3 citation new_indices are exactly 1..K, in list order |  |
| SPEC-2428 | current | behaviour |  | `test/cake/responses_property_test.exs:166` | process/3 gives one citation per :id, however many indices hold it |  |
| SPEC-2429 | current | behaviour |  | `test/cake/responses_property_test.exs:177` | process/3 every marker in final_text corresponds to a citation |  |
| SPEC-2430 | current | behaviour |  | `test/cake/responses_property_test.exs:202` | process/3 final_text has no triple newlines |  |
| SPEC-2431 | current | behaviour |  | `test/cake/responses_property_test.exs:212` | process/3 final_text is trimmed |  |
| SPEC-2432 | current | behaviour |  | `test/cake/responses_property_test.exs:222` | process/3 final_text has no consecutive spaces |  |
| SPEC-2433 | current | behaviour |  | `test/cake/responses_test.exs:48` | returns a map keyed by positive integers with Citable-shaped values |  |
| SPEC-2434 | current | behaviour |  | `test/cake/responses_test.exs:60` | delegates field production to Cake.Citable.metadata/1 |  |
| SPEC-2435 | current | behaviour |  | `test/cake/responses_test.exs:71` | populates citations with the Citable metadata from chunk_map |  |
| SPEC-2436 | current | behaviour |  | `test/cake/responses_test.exs:83` | hallucinated indices surface as warnings |  |
| SPEC-2437 | current | behaviour |  | `test/cake/responses_test.exs:92` | assigns new_index by first-appearance order |  |
| SPEC-2438 | current | behaviour |  | `test/cake/responses_test.exs:101` | first-appearance beats later mentions of an earlier number |  |
| SPEC-2439 | current | behaviour |  | `test/cake/responses_test.exs:109` | citations are sorted by new_index |  |
| SPEC-2440 | current | behaviour |  | `test/cake/responses_test.exs:116` | a hallucinated marker before a valid one leaves no gap in new_index |  |
| SPEC-2441 | current | behaviour |  | `test/cake/responses_test.exs:124` | two indices that resolve to the same :id give one citation |  |
| SPEC-2442 | current | behaviour |  | `test/cake/responses_test.exs:132` | text with no citations yields an empty citations list |  |
| SPEC-2443 | current | behaviour |  | `test/cake/responses_test.exs:141` | renumbered citations replace original markers in final_text |  |
| SPEC-2444 | current | behaviour |  | `test/cake/responses_test.exs:149` | markers that resolve to the same :id show the same number |  |
| SPEC-2445 | current | behaviour |  | `test/cake/responses_test.exs:156` | hallucinated tokens are stripped and extra spaces collapse |  |
| SPEC-2446 | current | behaviour |  | `test/cake/responses_test.exs:165` | unique source_refs produce one download action each |  |
| SPEC-2447 | current | behaviour |  | `test/cake/responses_test.exs:176` | citations with nil source_ref produce no action |  |
| SPEC-2448 | current | behaviour |  | `test/cake/responses_test.exs:184` | duplicate source_refs are deduplicated |  |
| SPEC-2449 | current | behaviour |  | `test/cake/responses_test.exs:194` | collapses 3+ consecutive newlines to 2 and trims whitespace |  |
| SPEC-2450 | current | behaviour |  | `test/cake/responses_test.exs:203` | full pipeline on realistic input |  |
| SPEC-2451 | current | behaviour |  | `test/cake/responses_test.exs:214` | hallucination path surfaces warning and strips token |  |
| SPEC-2452 | current | behaviour |  | `test/cake/responses_test.exs:222` | a [0] marker surfaces as hallucinated_citation 0 |  |
| SPEC-2453 | current | behaviour |  | `test/cake/responses_test.exs:229` | empty input yields a valid Result with empty fields |  |
| SPEC-2454 | current | behaviour |  | `test/cake/responses_test.exs:242` | citations carry all seven fields |  |
| SPEC-2455 | current | behaviour |  | `test/cake/s3_integration_case_test.exs:81` | tags every test :integration |  |
| SPEC-2456 | current | behaviour |  | `test/cake/s3_integration_case_test.exs:85` | points ExAws's :s3 service at the endpoint with the fixed key pair |  |
| SPEC-2457 | current | behaviour |  | `test/cake/s3_integration_case_test.exs:99` | a round trip the config cannot fake: a bucket created is a bucket found |  |
| SPEC-2458 | current | behaviour |  | `test/cake/s3_integration_case_test.exs:109` | configure_s3!/1 layers overrides on the endpoint config — how a test provokes a request error |  |
| SPEC-2459 | current | behaviour |  | `test/cake/s3_integration_case_test.exs:121` | restore_config!/1 puts back what configure_s3!/1 replaced, deleting when there was none |  |
| SPEC-2460 | current | behaviour |  | `test/cake/s3_integration_case_test.exs:136` | hands each test a :bucket that exists and is empty |  |
| SPEC-2461 | current | behaviour |  | `test/cake/s3_integration_case_test.exs:142` | sets :book_storage_s3_bucket to it, the key the adapter reads |  |
| SPEC-2462 | current | behaviour |  | `test/cake/s3_integration_case_test.exs:146` | unique_bucket_name/1 derives distinct names under the test's bucket |  |
| SPEC-2463 | current | behaviour |  | `test/cake/s3_integration_case_test.exs:155` | names differ between tests (checked in the setup_all teardown) |  |
| SPEC-2464 | current | behaviour |  | `test/cake/s3_integration_case_test.exs:159` | names differ between tests, second sample |  |
| SPEC-2465 | current | behaviour |  | `test/cake/s3_integration_case_test.exs:165` | object_keys!/1 lists every key in the bucket, in key order |  |
| SPEC-2466 | current | behaviour |  | `test/cake/s3_integration_case_test.exs:175` | object_keys!/2 follows continuation tokens across pages |  |
| SPEC-2467 | current | behaviour |  | `test/cake/s3_integration_case_test.exs:185` | object_keys!/1 raises for a bucket that does not exist |  |
| SPEC-2468 | current | behaviour |  | `test/cake/s3_integration_case_test.exs:191` | bucket_names!/0 lists the buckets in the store |  |
| SPEC-2469 | current | behaviour |  | `test/cake/s3_integration_case_test.exs:196` | create_bucket!/1 creates the named bucket and returns its name |  |
| SPEC-2470 | current | behaviour |  | `test/cake/s3_integration_case_test.exs:204` | drop_bucket!/1 removes the objects and the bucket, and is a no-op once it is gone |  |
| SPEC-2471 | current | behaviour |  | `test/cake/s3_integration_case_test.exs:215` | drop_buckets!/1 drops every bucket under a prefix, and is idempotent for an empty one |  |
| SPEC-2472 | current | behaviour |  | `test/cake/s3_integration_case_test.exs:232` | drops the test's bucket even with objects in it |  |
| SPEC-2473 | current | behaviour |  | `test/cake/s3_integration_case_test.exs:237` | drops derived buckets too |  |
| SPEC-2474 | current | behaviour |  | `test/cake/s3_integration_case_test.exs:243` | drops the bucket even if the test re-pointed ExAws elsewhere |  |
| SPEC-2475 | current | behaviour |  | `test/cake/s3_integration_case_test.exs:248` | drops the bucket even if the test removed the ExAws config |  |
| SPEC-2476 | current | behaviour |  | `test/cake/s3_integration_case_test.exs:254` | await_endpoint!/0 returns :ok while the store answers |  |
| SPEC-2477 | current | behaviour |  | `test/cake/s3_integration_case_unit_test.exs:32` | reads S3_ENDPOINT_URL, the variable CI and docker-compose set |  |
| SPEC-2478 | current | behaviour |  | `test/cake/s3_integration_case_unit_test.exs:39` | defaults to the moto service's published port on localhost |  |
| SPEC-2479 | current | behaviour |  | `test/cake/s3_integration_case_unit_test.exs:46` | splits a URL into the scheme, host and port ExAws's :s3 config takes |  |
| SPEC-2480 | current | behaviour |  | `test/cake/s3_integration_case_unit_test.exs:60` | takes the scheme's default port when the URL names none |  |
| SPEC-2481 | current | behaviour |  | `test/cake/s3_integration_case_unit_test.exs:68` | rejects a URL with no scheme or no host rather than pointing ExAws nowhere |  |
| SPEC-2482 | current | behaviour |  | `test/cake/s3_integration_case_unit_test.exs:78` | are the key pair the store accepts and the region ExAws defaults to |  |
| SPEC-2483 | current | behaviour |  | `test/cake/s3_integration_case_unit_test.exs:86` | is a valid S3 bucket name under a recognisable test prefix |  |
| SPEC-2484 | current | behaviour |  | `test/cake/s3_integration_case_unit_test.exs:94` | never hands out the same name twice |  |
| SPEC-2485 | current | behaviour |  | `test/cake/s3_integration_case_unit_test.exs:101` | derives a valid, distinct S3 bucket name under the test's bucket |  |
| SPEC-2486 | current | behaviour |  | `test/cake/s3_integration_case_unit_test.exs:113` | is false under the unit-test config, which points ExAws at nothing |  |
| SPEC-2487 | current | behaviour |  | `test/cake/s3_integration_case_unit_test.exs:119` | refuses async: true — the config it swaps is global to the VM |  |
| SPEC-2488 | current | behaviour |  | `test/cake/schema_property_test.exs:126` | every module in the application that uses Cake.Schema is in the list |  |
| SPEC-2489 | current | behaviour |  | `test/cake/schema_property_test.exs:144` | no :string change contains a NUL byte after sanitising |  |
| SPEC-2490 | current | behaviour |  | `test/cake/schema_property_test.exs:155` | every :string change equals its input with the NULs removed, so non-NUL text is preserved |  |
| SPEC-2491 | current | behaviour | V | `test/cake/schema_property_test.exs:165` | sanitising is idempotent |  |
| SPEC-2492 | current | behaviour |  | `test/cake/schema_property_test.exs:172` | changes to fields that are not :string are untouched (arrays of strings included) |  |
| SPEC-2493 | current | behaviour |  | `test/cake/schema_property_test.exs:187` | every schema's changeset entry point strips NULs from its :string changes |  |
| SPEC-2494 | current | behaviour |  | `test/cake/search/backend/open_search_conformance_test.exs:23` | a keyword match in should adds to the document's vector score |  |
| SPEC-2495 | current | behaviour |  | `test/cake/search/backend/open_search_conformance_test.exs:37` | a document outside the keyword match keeps exactly its vector score |  |
| SPEC-2496 | current | behaviour |  | `test/cake/search/backend/open_search_mapping_integration_test.exs:34` | is accepted and comes back with the fields typed as built |  |
| SPEC-2497 | current | behaviour |  | `test/cake/search/backend/open_search_mapping_integration_test.exs:44` | applies the knn and refresh settings |  |
| SPEC-2498 | current | behaviour |  | `test/cake/search/backend/open_search_mapping_integration_test.exs:52` | accepts a persisted Chunk as a document |  |
| SPEC-2499 | current | behaviour |  | `test/cake/search/backend/open_search_mapping_integration_test.exs:68` | is accepted and comes back with the fields typed as built |  |
| SPEC-2500 | current | behaviour |  | `test/cake/search/backend/open_search_mapping_integration_test.exs:79` | accepts a persisted ParsedDocument as a document |  |
| SPEC-2501 | current | behaviour |  | `test/cake/search/backend/open_search_mapping_integration_test.exs:95` | every configured {name_module, schema} pair yields an accepted mapping |  |
| SPEC-2502 | current | behaviour |  | `test/cake/search/backend/open_search_test.exs:9` | returns the transport error when the cluster is unreachable |  |
| SPEC-2503 | current | behaviour |  | `test/cake/search/backend/open_search_test.exs:28` | search/1 returns the transport-class error |  |
| SPEC-2504 | current | behaviour |  | `test/cake/search/backend/open_search_test.exs:35` | index_document/3 returns the transport-class error |  |
| SPEC-2505 | current | behaviour |  | `test/cake/search/backend/open_search_test.exs:44` | returns :ok when OpenSearch acknowledges the upsert |  |
| SPEC-2506 | current | behaviour |  | `test/cake/search/backend/open_search_test.exs:63` | returns the Snap error when OpenSearch rejects the upsert |  |
| SPEC-2507 | current | behaviour |  | `test/cake/search/backend/open_search_test.exs:78` | returns the transport error when the cluster is unreachable |  |
| SPEC-2508 | current | behaviour |  | `test/cake/search/backend/open_search_test.exs:85` | produces the expected nested structure for a known input |  |
| SPEC-2509 | current | behaviour |  | `test/cake/search/backend/open_search_test.exs:116` | omits min_score when nil |  |
| SPEC-2510 | current | behaviour |  | `test/cake/search/backend/open_search_test.exs:121` | preserves clause insertion order |  |
| SPEC-2511 | current | behaviour |  | `test/cake/search/backend/open_search_test.exs:140` | maps :text fields to OpenSearch text type |  |
| SPEC-2512 | current | behaviour |  | `test/cake/search/backend/open_search_test.exs:147` | maps :embedding field to knn_vector with HNSW config |  |
| SPEC-2513 | current | behaviour |  | `test/cake/search/backend/open_search_test.exs:158` | reads vector dimension from application config |  |
| SPEC-2514 | current | behaviour |  | `test/cake/search/backend/open_search_test.exs:168` | maps non-text, non-embedding fields as keyword |  |
| SPEC-2515 | current | behaviour | V | `test/cake/search/backend/open_search_test.exs:177` | includes knn settings |  |
| SPEC-2516 | current | behaviour |  | `test/cake/search/backend/open_search_test.exs:183` | works with Chunk schema |  |
| SPEC-2517 | current | behaviour |  | `test/cake/search/backend_test.exs:7` | returns the configured backend module |  |
| SPEC-2518 | current | behaviour | V | `test/cake/search/backend_test.exs:15` | defaults to Cake.Search.Backend.OpenSearch |  |
| SPEC-2519 | current | behaviour |  | `test/cake/search/collection_setup_test.exs:150` | creates what is missing without waiting, and the task exits normally |  |
| SPEC-2520 | current | behaviour |  | `test/cake/search/collection_setup_test.exs:171` | retries with a bounded backoff until the cluster answers, then creates only what is missing, once |  |
| SPEC-2521 | current | behaviour |  | `test/cake/search/collection_setup_test.exs:206` | a transport failure while creating is retried too: the next pass lists again and creates only what is still missing |  |
| SPEC-2522 | current | behaviour |  | `test/cake/search/collection_setup_test.exs:235` | a 5xx is not reachable yet either: retried, whether or not the body is JSON |  |
| SPEC-2523 | current | behaviour |  | `test/cake/search/collection_setup_test.exs:263` | a 5xx whose JSON carries no status field, and a 429, are retried like any 5xx |  |
| SPEC-2524 | current | behaviour |  | `test/cake/search/collection_setup_test.exs:291` | an already-exists answer counts as created, and the pass goes on to the next collection |  |
| SPEC-2525 | current | behaviour |  | `test/cake/search/collection_setup_test.exs:330` | fails loudly naming the collection, after creating the collections that are missing |  |
| SPEC-2526 | current | behaviour |  | `test/cake/search/collection_setup_test.exs:355` | names every collection that is wrong, in one failure |  |
| SPEC-2527 | current | behaviour |  | `test/cake/search/collection_setup_test.exs:373` | a collection another application has just created is checked the same way |  |
| SPEC-2528 | current | behaviour |  | `test/cake/search/collection_setup_test.exs:403` | an unavailable cluster while checking is retried, not a failure |  |
| SPEC-2529 | current | behaviour |  | `test/cake/search/collection_setup_test.exs:424` | the request is an error like any failed connection: logged and retried |  |
| SPEC-2530 | current | behaviour |  | `test/cake/search/collection_setup_test.exs:450` | the request is an error like any failed connection: logged and retried |  |
| SPEC-2531 | current | behaviour |  | `test/cake/search/collection_setup_test.exs:471` | stays on one line when the response body has line breaks |  |
| SPEC-2532 | current | behaviour |  | `test/cake/search/collection_setup_test.exs:489` | carries no control character or Unicode line separator from the response body |  |
| SPEC-2533 | current | behaviour |  | `test/cake/search/collection_setup_test.exs:520` | is bounded in bytes, however few characters the response body is made of |  |
| SPEC-2534 | current | behaviour |  | `test/cake/search/collection_setup_test.exs:545` | is still written when the HTTP client raises with a message that is not text |  |
| SPEC-2535 | current | behaviour |  | `test/cake/search/collection_setup_test.exs:564` | is still written when the response body is not text |  |
| SPEC-2536 | current | behaviour |  | `test/cake/search/collection_setup_test.exs:584` | refuses a delay that is not a positive integer, before any task starts |  |
| SPEC-2537 | current | behaviour |  | `test/cake/search/collection_setup_test.exs:600` | a rejected mapping fails loudly: the task raises, and nothing is retried |  |
| SPEC-2538 | current | behaviour |  | `test/cake/search/collection_setup_test.exs:626` | a rejected list fails loudly too: the task raises, and nothing is retried |  |
| SPEC-2539 | current | behaviour |  | `test/cake/search/collection_setup_test.exs:644` | is a temporary child of Cake.Supervisor, started right after the Deployment |  |
| SPEC-2540 | current | behaviour |  | `test/cake/search/deployment_integration_test.exs:39` | creates a listed collection that is missing, with its schema's mapping |  |
| SPEC-2541 | current | behaviour |  | `test/cake/search/deployment_integration_test.exs:48` | is idempotent: a re-run leaves an existing collection alone |  |
| SPEC-2542 | current | behaviour |  | `test/cake/search/deployment_integration_test.exs:56` | leaves the configured :search_collections untouched |  |
| SPEC-2543 | current | behaviour |  | `test/cake/search/deployment_integration_test.exs:66` | creates a listed collection that is missing, in one pass |  |
| SPEC-2544 | current | behaviour |  | `test/cake/search/deployment_integration_test.exs:77` | several applications booting at once all complete, and the collection exists once |  |
| SPEC-2545 | current | behaviour |  | `test/cake/search/deployment_integration_test.exs:94` | refuses a collection an indexing request created on its own |  |
| SPEC-2546 | current | behaviour |  | `test/cake/search/deployment_test.exs:29` | returns the failed step and the error when the cluster is unreachable |  |
| SPEC-2547 | current | behaviour |  | `test/cake/search/deployment_test.exs:39` | returns a 5xx the same way: the cluster is not there yet |  |
| SPEC-2548 | current | behaviour |  | `test/cake/search/deployment_test.exs:51` | returns a 5xx whose JSON carries no status field the same way |  |
| SPEC-2549 | current | behaviour |  | `test/cake/search/deployment_test.exs:60` | returns a 429 the same way |  |
| SPEC-2550 | current | behaviour |  | `test/cake/search/deployment_test.exs:72` | raises when the cluster refuses the request |  |
| SPEC-2551 | current | behaviour |  | `test/cake/search/deployment_test.exs:114` | leaves it alone when its embedding field is the vector field Cake declares |  |
| SPEC-2552 | current | behaviour |  | `test/cake/search/deployment_test.exs:127` | still creates what is missing before it raises for the one that is wrong |  |
| SPEC-2553 | current | behaviour |  | `test/cake/search/deployment_test.exs:141` | raises when its embedding field is anything else: the index was not built by Cake |  |
| SPEC-2554 | current | behaviour |  | `test/cake/search/deployment_test.exs:154` | raises on a transport error, naming the reason, after its one request |  |
| SPEC-2555 | current | behaviour |  | `test/cake/search/deployment_test.exs:172` | reads the collection list from :search_collections config |  |
| SPEC-2556 | current | behaviour |  | `test/cake/search/deployment_test.exs:181` | is overridable via application config |  |
| SPEC-2557 | current | behaviour |  | `test/cake/search/deployment_test.exs:192` | maps :text fields to OpenSearch text type |  |
| SPEC-2558 | current | behaviour |  | `test/cake/search/deployment_test.exs:199` | maps :embedding field to knn_vector with HNSW config |  |
| SPEC-2559 | current | behaviour |  | `test/cake/search/deployment_test.exs:210` | reads vector dimension from application config |  |
| SPEC-2560 | current | behaviour |  | `test/cake/search/deployment_test.exs:220` | maps non-text, non-embedding fields as keyword |  |
| SPEC-2561 | current | behaviour | V | `test/cake/search/deployment_test.exs:229` | includes knn settings |  |
| SPEC-2562 | current | behaviour |  | `test/cake/search/deployment_test.exs:235` | works with Chunk schema |  |
| SPEC-2563 | current | behaviour |  | `test/cake/search/gds_round_trip_integration_test.exs:61` | add_to_search_backend/3 indexes every chunk and records no failure |  |
| SPEC-2564 | current | behaviour |  | `test/cake/search/gds_round_trip_integration_test.exs:72` | a chunk the server rejects is recorded as a FailedIngest under its id |  |
| SPEC-2565 | current | behaviour |  | `test/cake/search/gds_round_trip_integration_test.exs:92` | keyword hits hydrate through load_from_hits/1 in hit order with the book preloaded |  |
| SPEC-2566 | current | behaviour |  | `test/cake/search/gds_round_trip_integration_test.exs:106` | vector hits hydrate with the nearest chunk first |  |
| SPEC-2567 | current | behaviour |  | `test/cake/search/gds_round_trip_integration_test.exs:119` | expand_with_neighbors/2 widens a hit into its ordered neighbors from Postgres |  |
| SPEC-2568 | current | behaviour |  | `test/cake/search/gds_round_trip_integration_test.exs:153` | add_to_search_backend/3 → keyword search → load_from_hits/1 hydrates in hit order |  |
| SPEC-2569 | current | behaviour |  | `test/cake/search/gds_round_trip_integration_test.exs:169` | expand_with_neighbors/2 is the identity for an unordered GDS |  |
| SPEC-2570 | current | behaviour | V | `test/cake/search/hit_test.exs:7` | enforces :id |  |
| SPEC-2571 | current | behaviour |  | `test/cake/search/hit_test.exs:11` | defaults score to nil and source to empty map |  |
| SPEC-2572 | current | behaviour | V | `test/cake/search/hit_test.exs:17` | accepts all fields |  |
| SPEC-2573 | current | behaviour |  | `test/cake/search/http_client_property_test.exs:41` | a 5xx or a 429 is unavailable whatever its body says |  |
| SPEC-2574 | current | behaviour |  | `test/cake/search/http_client_property_test.exs:55` | no other 4xx is ever a transport-class error, whatever its body says |  |
| SPEC-2575 | current | behaviour |  | `test/cake/search/http_client_test.exs:22` | wraps the configured adapter, whatever it is |  |
| SPEC-2576 | current | behaviour |  | `test/cake/search/http_client_test.exs:27` | init/1 wraps Snap's default adapter when none is configured, and wraps only once |  |
| SPEC-2577 | current | behaviour |  | `test/cake/search/http_client_test.exs:36` | init/1 keeps the wrapped adapter's own options where that adapter looks for them |  |
| SPEC-2578 | current | behaviour |  | `test/cake/search/http_client_test.exs:53` | comes back as a transport-class error carrying the exception, not as a raise |  |
| SPEC-2579 | current | behaviour |  | `test/cake/search/http_client_test.exs:69` | comes back as a transport-class error that says what the exit was |  |
| SPEC-2580 | current | behaviour |  | `test/cake/search/http_client_test.exs:80` | a 503 with OpenSearch's JSON error becomes a transport-class error carrying the status and body |  |
| SPEC-2581 | current | behaviour |  | `test/cake/search/http_client_test.exs:95` | a 503 whose JSON has no status field is classified by the status line all the same |  |
| SPEC-2582 | current | behaviour |  | `test/cake/search/http_client_test.exs:104` | a 502 with an HTML body, as a proxy sends |  |
| SPEC-2583 | current | behaviour |  | `test/cake/search/http_client_test.exs:113` | a 429: the cluster is there but will not take the request now |  |
| SPEC-2584 | current | behaviour |  | `test/cake/search/http_client_test.exs:125` | its message names the status |  |
| SPEC-2585 | current | behaviour |  | `test/cake/search/http_client_test.exs:134` | a 2xx is decoded |  |
| SPEC-2586 | current | behaviour |  | `test/cake/search/http_client_test.exs:140` | a 400 is the cluster's refusal: a Snap.ResponseError |  |
| SPEC-2587 | current | behaviour |  | `test/cake/search/http_client_test.exs:150` | a 4xx whose body is not JSON is a refusal too: a Snap.HTTPError, not a transport error |  |
| SPEC-2588 | current | behaviour |  | `test/cake/search/http_client_test.exs:156` | a transport error from the wrapped adapter passes through unchanged |  |
| SPEC-2589 | current | behaviour |  | `test/cake/search/provenance_test.exs:7` | defaults to nil alongside the other decomposition fields |  |
| SPEC-2590 | current | behaviour |  | `test/cake/search/provenance_test.exs:15` | carries a positional index for a decomposed sub-question search |  |
| SPEC-2591 | current | behaviour |  | `test/cake/search/provenance_test.exs:33` | index zero is a valid position |  |
| SPEC-2592 | current | behaviour |  | `test/cake/search/query_construction_property_test.exs:87` | the query targets the GDS's collection and takes :size from opts, else the default |  |
| SPEC-2593 | current | behaviour |  | `test/cake/search/query_construction_property_test.exs:98` | a knn clause is in must exactly when the type is not :keyword, with k and ef_search from opts |  |
| SPEC-2594 | current | behaviour |  | `test/cake/search/query_construction_property_test.exs:117` | a multi_match clause is in should exactly when the type is not :vector, boosted by type |  |
| SPEC-2595 | current | behaviour |  | `test/cake/search/query_construction_property_test.exs:142` | a keyword search needs no embedding: nil is accepted and no knn clause is built |  |
| SPEC-2596 | current | behaviour |  | `test/cake/search/query_property_test.exs:13` | clause builders are additive |  |
| SPEC-2597 | current | behaviour |  | `test/cake/search/query_property_test.exs:30` | scalar fields take the last written value |  |
| SPEC-2598 | current | behaviour |  | `test/cake/search/query_property_test.exs:50` | permutations of builder steps produce the same clause sets |  |
| SPEC-2599 | current | behaviour |  | `test/cake/search/query_property_test.exs:66` | to_query_map/1 always produces a map with the correct shape |  |
| SPEC-2600 | current | behaviour |  | `test/cake/search/query_property_test.exs:77` | to_query_map/1 preserves clause counts |  |
| SPEC-2601 | current | behaviour |  | `test/cake/search/query_property_test.exs:87` | to_query_map/1 preserves clause content |  |
| SPEC-2602 | current | behaviour |  | `test/cake/search/query_property_test.exs:97` | to_query_map/1 includes min_score iff it is non-nil |  |
| SPEC-2603 | current | behaviour |  | `test/cake/search/query_test.exs:7` | returns a struct with the given index and defaults |  |
| SPEC-2604 | current | behaviour | V | `test/cake/search/query_test.exs:18` | accepts :size option |  |
| SPEC-2605 | current | behaviour | V | `test/cake/search/query_test.exs:23` | accepts :min_score option |  |
| SPEC-2606 | current | behaviour |  | `test/cake/search/query_test.exs:30` | adds a correctly-shaped knn clause to must |  |
| SPEC-2607 | current | behaviour |  | `test/cake/search/query_test.exs:38` | encodes ef_search under method_parameters in the knn clause when provided |  |
| SPEC-2608 | current | behaviour |  | `test/cake/search/query_test.exs:53` | omits method_parameters from the knn clause when ef_search is not provided |  |
| SPEC-2609 | current | behaviour |  | `test/cake/search/query_test.exs:65` | adds a correctly-shaped multi_match clause to should |  |
| SPEC-2610 | current | behaviour |  | `test/cake/search/query_test.exs:79` | respects the :boost option |  |
| SPEC-2611 | current | behaviour |  | `test/cake/search/query_test.exs:86` | adds a correctly-shaped term clause to filter |  |
| SPEC-2612 | current | behaviour |  | `test/cake/search/query_test.exs:95` | is nil by default |  |
| SPEC-2613 | current | behaviour |  | `test/cake/search/query_test.exs:99` | sets the min_score field |  |
| SPEC-2614 | current | behaviour | V | `test/cake/search/query_test.exs:106` | overrides the default |  |
| SPEC-2615 | current | behaviour |  | `test/cake/search/result_building_property_test.exs:112` | every hit's unit is a :search result carrying that hit's backend score |  |
| SPEC-2616 | current | behaviour |  | `test/cake/search/result_building_property_test.exs:127` | every neighbour the expansion adds is an :expansion result with no backend score, and nothing else appears |  |
| SPEC-2617 | current | behaviour |  | `test/cake/search/result_building_property_test.exs:140` | every result names the GDS's collection and shares one provenance from the search type and query text |  |
| SPEC-2618 | current | behaviour |  | `test/cake/search/result_building_property_test.exs:157` | with an identity expansion (FixtureGDS) the results are exactly the hits and none is an :expansion |  |
| SPEC-2619 | current | behaviour |  | `test/cake/search/result_test.exs:12` | builds a Result with hit_source :search and the given score |  |
| SPEC-2620 | current | behaviour |  | `test/cake/search/result_test.exs:27` | accepts nil score for hits without a backend score |  |
| SPEC-2621 | current | behaviour |  | `test/cake/search/result_test.exs:34` | builds a Result with hit_source :expansion and no backend score |  |
| SPEC-2622 | current | behaviour | V | `test/cake/search/scoring_property_test.exs:84` | cosine_similarity is symmetric |  |
| SPEC-2623 | current | behaviour |  | `test/cake/search/scoring_property_test.exs:96` | cosine_similarity result is in [-1.0, 1.0] |  |
| SPEC-2624 | current | behaviour |  | `test/cake/search/scoring_property_test.exs:108` | cosine_similarity of a non-zero vector with itself is 1.0 |  |
| SPEC-2625 | current | behaviour |  | `test/cake/search/scoring_property_test.exs:117` | cosine_similarity returns 0.0 when either vector is zero |  |
| SPEC-2626 | current | behaviour |  | `test/cake/search/scoring_property_test.exs:128` | positive scalar multiplication does not change cosine_similarity |  |
| SPEC-2627 | current | behaviour |  | `test/cake/search/scoring_property_test.exs:147` | normalize_and_combine/1 relevance_score is always in [0.0, 1.0] |  |
| SPEC-2628 | current | behaviour |  | `test/cake/search/scoring_property_test.exs:158` | normalize_and_combine/1 preserves list length |  |
| SPEC-2629 | current | behaviour |  | `test/cake/search/scoring_property_test.exs:164` | normalize_and_combine/1 on a single result yields relevance 1.0 |  |
| SPEC-2630 | current | behaviour |  | `test/cake/search/scoring_property_test.exs:175` | score_results/2 preserves list length and populates cosine_score |  |
| SPEC-2631 | current | behaviour |  | `test/cake/search/scoring_property_test.exs:191` | score_results/2 nil embedding yields cosine_score 0.0 |  |
| SPEC-2632 | current | behaviour |  | `test/cake/search/scoring_property_test.exs:212` | score_results/2 does not mutate non-scoring fields |  |
| SPEC-2633 | current | behaviour |  | `test/cake/search/scoring_test.exs:9` | orthogonal vectors return 0.0 |  |
| SPEC-2634 | current | behaviour |  | `test/cake/search/scoring_test.exs:13` | opposite vectors return -1.0 |  |
| SPEC-2635 | current | behaviour |  | `test/cake/search/scoring_test.exs:17` | non-trivial case is approximately 0.9746 |  |
| SPEC-2636 | current | behaviour |  | `test/cake/search/scoring_test.exs:26` | two results with backend_scores — higher scores produce higher relevance |  |
| SPEC-2637 | current | behaviour |  | `test/cake/search/scoring_test.exs:38` | nil backend_score result uses cosine only, not 0.0 |  |
| SPEC-2638 | current | behaviour |  | `test/cake/search/scoring_test.exs:60` | all identical scores normalize to 1.0 |  |
| SPEC-2639 | current | behaviour |  | `test/cake/search/scoring_test.exs:73` | empty list returns empty list |  |
| SPEC-2640 | current | behaviour |  | `test/cake/search/scoring_test.exs:79` | sorts descending by relevance_score |  |
| SPEC-2641 | current | behaviour |  | `test/cake/search/scoring_test.exs:93` | populates cosine_score from query embedding |  |
| SPEC-2642 | current | behaviour |  | `test/cake/search_integration_case_test.exs:59` | tags every test :integration |  |
| SPEC-2643 | current | behaviour |  | `test/cake/search_integration_case_test.exs:63` | neutralizes skip_search_backend for its tests |  |
| SPEC-2644 | current | behaviour |  | `test/cake/search_integration_case_test.exs:67` | routes Cake.Search.Deployment at a real cluster |  |
| SPEC-2645 | current | behaviour |  | `test/cake/search_integration_case_test.exs:76` | scopes every collection under the cake_test namespace |  |
| SPEC-2646 | current | behaviour |  | `test/cake/search_integration_case_test.exs:94` | hands each test a :collection that does not exist yet |  |
| SPEC-2647 | current | behaviour |  | `test/cake/search_integration_case_test.exs:100` | unique_collection_name/1 derives distinct names under the test's prefix |  |
| SPEC-2648 | current | behaviour |  | `test/cake/search_integration_case_test.exs:109` | names differ between tests (checked in the setup_all teardown) |  |
| SPEC-2649 | current | behaviour |  | `test/cake/search_integration_case_test.exs:113` | names differ between tests, second sample |  |
| SPEC-2650 | current | behaviour |  | `test/cake/search_integration_case_test.exs:119` | makes documents indexed since the last refresh searchable |  |
| SPEC-2651 | current | behaviour |  | `test/cake/search_integration_case_test.exs:129` | raises when the collection does not exist |  |
| SPEC-2652 | current | behaviour |  | `test/cake/search_integration_case_test.exs:137` | drops the test's collection once the test is over |  |
| SPEC-2653 | current | behaviour |  | `test/cake/search_integration_case_test.exs:142` | drops derived collections too |  |
| SPEC-2654 | current | behaviour |  | `test/cake/search_integration_case_test.exs:148` | drop_collections!/1 is idempotent for a prefix with nothing under it |  |
| SPEC-2655 | current | behaviour |  | `test/cake/search_integration_case_test.exs:165` | tags every test :network and not :integration |  |
| SPEC-2656 | current | behaviour |  | `test/cake/search_integration_case_test.exs:170` | still gets the template's real-cluster setup |  |
| SPEC-2657 | current | behaviour |  | `test/cake/search_integration_case_unit_test.exs:18` | is false for an empty include list |  |
| SPEC-2658 | current | behaviour |  | `test/cake/search_integration_case_unit_test.exs:22` | is true for the bare tag mix emits for --only integration |  |
| SPEC-2659 | current | behaviour |  | `test/cake/search_integration_case_unit_test.exs:26` | is true for a keyword entry, whatever its value |  |
| SPEC-2660 | current | behaviour |  | `test/cake/search_integration_case_unit_test.exs:31` | is false when only other tags are included |  |
| SPEC-2661 | current | behaviour |  | `test/cake/search_integration_case_unit_test.exs:37` | a plain run is a unit run |  |
| SPEC-2662 | current | behaviour |  | `test/cake/search_integration_case_unit_test.exs:41` | excluding integration (the on-push CI shape) is a unit run |  |
| SPEC-2663 | current | behaviour |  | `test/cake/search_integration_case_unit_test.exs:45` | --only integration (include it, exclude :test) is an integration run |  |
| SPEC-2664 | current | behaviour |  | `test/cake/search_integration_case_unit_test.exs:50` | --include integration alone is refused: unit tests would hit the real cluster |  |
| SPEC-2665 | current | behaviour |  | `test/cake/search_integration_case_unit_test.exs:62` | puts 1.0 on the axis and 0.0 everywhere else, in the configured dimension |  |
| SPEC-2666 | current | behaviour |  | `test/cake/search_integration_case_unit_test.exs:72` | rejects an axis at or beyond the dimension instead of returning a zero vector |  |
| SPEC-2667 | current | behaviour | V | `test/cake/search_test.exs:23` | default_size/0 |  |
| SPEC-2668 | current | behaviour | V | `test/cake/search_test.exs:27` | default_k/0 |  |
| SPEC-2669 | current | behaviour | V | `test/cake/search_test.exs:31` | default_ef_search/0 |  |
| SPEC-2670 | current | behaviour | V | `test/cake/search_test.exs:35` | default_keyword_weight/0 |  |
| SPEC-2671 | current | behaviour |  | `test/cake/search_test.exs:44` | search_chunks_with_context/5 stamps the :embedding_model opt on every result's provenance |  |
| SPEC-2672 | current | behaviour |  | `test/cake/search_test.exs:63` | without an :embedding_model opt (a keyword search embeds nothing) it stays nil |  |
| SPEC-2673 | current | behaviour |  | `test/cake/search_test.exs:76` | routes collection_name/0 through the :gds module |  |
| SPEC-2674 | current | behaviour |  | `test/cake/search_test.exs:84` | routes search_fields/0 through the :gds module |  |
| SPEC-2675 | current | behaviour |  | `test/cake/search_test.exs:92` | routes load_from_hits/1 through the :gds module |  |
| SPEC-2676 | current | behaviour |  | `test/cake/search_test.exs:105` | FixtureGDS is a valid Cake.GDS |  |
| SPEC-2677 | current | behaviour |  | `test/cake/seeds_test.exs:29` | the seed leaves one user, with a username, who is an admin |  |
| SPEC-2678 | current | behaviour |  | `test/cake/seeds_test.exs:39` | running the seed again raises nothing and leaves the same one admin |  |
| SPEC-2679 | current | behaviour |  | `test/cake/seeds_test.exs:55` | the seed makes a dev login from before roles an admin |  |
| SPEC-2680 | current | behaviour |  | `test/cake/seeds_test.exs:77` | the seed leaves alone a user who has the seed's username and another password |  |
| SPEC-2681 | current | behaviour |  | `test/cake_web/admin_journey_test.exs:56` | an admin made with create_user/1 logs in through the form, opens /admin, and is turned away once demoted |  |
| SPEC-2682 | current | behaviour |  | `test/cake_web/admin_journey_test.exs:85` | a visitor sent to the log-in page from /admin lands back on /admin after logging in as an admin |  |
| SPEC-2683 | current | behaviour |  | `test/cake_web/admin_journey_test.exs:108` | someone who registers on the registration page, confirms their email and logs in is a member, and /admin turns them away |  |
| SPEC-2684 | current | behaviour |  | `test/cake_web/admin_journey_test.exs:147` | the dev seed's login logs in with the seeded password and opens /admin |  |
| SPEC-2685 | current | behaviour |  | `test/cake_web/admin_journey_test.exs:157` | nobody gets into /admin with a wrong password for an admin's username |  |
| SPEC-2686 | current | behaviour |  | `test/cake_web/components/core_components_test.exs:36` | shows its sentence under an icon, in an element with the given id |  |
| SPEC-2687 | current | behaviour |  | `test/cake_web/components/core_components_test.exs:51` | uses the icon it is given |  |
| SPEC-2688 | current | behaviour |  | `test/cake_web/components/core_components_test.exs:65` | shows the action when one is given |  |
| SPEC-2689 | current | behaviour |  | `test/cake_web/components/core_components_test.exs:81` | has no action area when none is given |  |
| SPEC-2690 | current | behaviour |  | `test/cake_web/components/core_components_test.exs:95` | announces its text as a status, beside an indicator hidden from screen readers |  |
| SPEC-2691 | current | behaviour | V | `test/cake_web/components/core_components_test.exs:118` | kind #{kind}: a daisyUI #{kind} alert, announced as #{role}, with an icon |  |
| SPEC-2692 | current | behaviour | V | `test/cake_web/components/core_components_test.exs:138` | kind #{kind} with role #{role}: the role given replaces the kind's, and nothing else changes |  |
| SPEC-2693 | current | behaviour |  | `test/cake_web/components/core_components_test.exs:155` | is an info notice unless told otherwise |  |
| SPEC-2694 | current | behaviour |  | `test/cake_web/components/core_components_test.exs:167` | shows its title above the body when given one |  |
| SPEC-2695 | current | behaviour |  | `test/cake_web/components/core_components_test.exs:183` | has no title element when given none |  |
| SPEC-2696 | current | behaviour |  | `test/cake_web/components/core_components_test.exs:200` | names each status and gives it the status's own colour |  |
| SPEC-2697 | current | behaviour |  | `test/cake_web/components/core_components_test.exs:226` | carries the id it is given, and none when given none |  |
| SPEC-2698 | current | behaviour |  | `test/cake_web/components/core_components_test.exs:246` | is on the column's heading and on each of its cells, and on no other column's |  |
| SPEC-2699 | current | behaviour |  | `test/cake_web/components/layouts_property_test.exs:39` | the shell links to the admin area exactly when the user is an admin |  |
| SPEC-2700 | current | behaviour |  | `test/cake_web/components/layouts_property_test.exs:50` | the collapsed menu holds the same links as the top bar |  |
| SPEC-2701 | current | behaviour |  | `test/cake_web/components/layouts_property_test.exs:58` | the user menu shows the username as it is |  |
| SPEC-2702 | current | behaviour |  | `test/cake_web/components/layouts_property_test.exs:67` | on any of its pages the shell links to every other page and not to that one |  |
| SPEC-2703 | current | behaviour |  | `test/cake_web/components/layouts_test.exs:51` | links to no page, and offers to log in or register |  |
| SPEC-2704 | current | behaviour |  | `test/cake_web/components/layouts_test.exs:62` | links to chat, documents, upload and search, in that order, and not to the admin area |  |
| SPEC-2705 | current | behaviour |  | `test/cake_web/components/layouts_test.exs:69` | repeats the links in the menu they collapse into on a narrow screen |  |
| SPEC-2706 | current | behaviour |  | `test/cake_web/components/layouts_test.exs:75` | has a user menu with the username, a link to change the password and one to log out |  |
| SPEC-2707 | current | behaviour |  | `test/cake_web/components/layouts_test.exs:83` | logs out with a DELETE request |  |
| SPEC-2708 | current | behaviour |  | `test/cake_web/components/layouts_test.exs:91` | links to what a member sees and then to the admin area, in both menus |  |
| SPEC-2709 | current | behaviour |  | `test/cake_web/components/layouts_test.exs:102` | shows that page's entry as the current page, not as a link, in both menus |  |
| SPEC-2710 | current | behaviour |  | `test/cake_web/components/layouts_test.exs:120` | keeps the entries in the same order |  |
| SPEC-2711 | current | behaviour |  | `test/cake_web/components/layouts_test.exs:127` | marks no entry when the page is not one of the shell's |  |
| SPEC-2712 | current | behaviour |  | `test/cake_web/components/layouts_test.exs:134` | makes the product name inert on the chat, where it would otherwise link |  |
| SPEC-2713 | current | behaviour |  | `test/cake_web/components/layouts_test.exs:145` | names the product; the name links home for a visitor and to the chat for a user |  |
| SPEC-2714 | current | behaviour |  | `test/cake_web/components/layouts_test.exs:154` | puts the collapsed menu in a navigation landmark, as the top bar's links are |  |
| SPEC-2715 | current | behaviour |  | `test/cake_web/components/layouts_test.exs:164` | neither menu button claims to open an ARIA menu |  |
| SPEC-2716 | current | behaviour |  | `test/cake_web/components/layouts_test.exs:171` | each theme button names the theme it selects |  |
| SPEC-2717 | current | behaviour |  | `test/cake_web/components/layouts_test.exs:184` | the button that opens the collapsed menu has an accessible name |  |
| SPEC-2718 | current | behaviour |  | `test/cake_web/components/layouts_test.exs:190` | every image has alternative text |  |
| SPEC-2719 | current | behaviour |  | `test/cake_web/components/layouts_test.exs:216` | is narrow unless told otherwise |  |
| SPEC-2720 | current | behaviour |  | `test/cake_web/components/layouts_test.exs:223` | is wide when asked |  |
| SPEC-2721 | current | behaviour |  | `test/cake_web/components/layouts_test.exs:231` | is narrow when asked |  |
| SPEC-2722 | current | behaviour |  | `test/cake_web/components/layouts_test.exs:237` | an info flash is titled Success! and an error flash Error! |  |
| SPEC-2723 | current | behaviour |  | `test/cake_web/components/layouts_test.exs:246` | a flash is placed in the bottom corner, clear of the top bar |  |
| SPEC-2724 | current | behaviour |  | `test/cake_web/components/layouts_test.exs:254` | a flash that is not set is not rendered |  |
| SPEC-2725 | current | behaviour |  | `test/cake_web/components/layouts_test.exs:261` | the two connection notices keep their wording |  |
| SPEC-2726 | current | behaviour |  | `test/cake_web/controllers/books_controller_test.exs:31` | redirects to the login page when the user is not authenticated |  |
| SPEC-2727 | current | behaviour |  | `test/cake_web/controllers/books_controller_test.exs:39` | returns 404 without touching storage when no ParsedBook matches the key |  |
| SPEC-2728 | current | behaviour |  | `test/cake_web/controllers/books_controller_test.exs:46` | returns 404 without touching storage when the stored key could traverse the root |  |
| SPEC-2729 | current | behaviour |  | `test/cake_web/controllers/books_controller_test.exs:58` | returns 404 when the ParsedBook row exists but the adapter cannot read the key |  |
| SPEC-2730 | current | behaviour |  | `test/cake_web/controllers/books_controller_test.exs:70` | sends the adapter's binary as a typed attachment named after the key |  |
| SPEC-2731 | current | behaviour |  | `test/cake_web/controllers/books_controller_test.exs:87` | appends the format when the key's basename has a dot that is not that extension |  |
| SPEC-2732 | current | behaviour |  | `test/cake_web/controllers/books_controller_test.exs:105` | matches an existing extension to the format case-insensitively |  |
| SPEC-2733 | current | behaviour |  | `test/cake_web/controllers/books_controller_test.exs:117` | keeps a key that already carries an extension as the filename |  |
| SPEC-2734 | current | behaviour |  | `test/cake_web/controllers/error_html_test.exs:21` | renders 404.html: the code, \"Not Found\" and a link home |  |
| SPEC-2735 | current | behaviour |  | `test/cake_web/controllers/error_html_test.exs:29` | renders 500.html: the code, \"Internal Server Error\" and a link home |  |
| SPEC-2736 | current | behaviour |  | `test/cake_web/controllers/error_html_test.exs:37` | renders every other status the same way, with its own code and message |  |
| SPEC-2737 | current | behaviour |  | `test/cake_web/controllers/error_html_test.exs:48` | is answered 404 with the error page inside the root layout |  |
| SPEC-2738 | current | behaviour |  | `test/cake_web/controllers/error_html_test.exs:59` | carries no Phoenix branding |  |
| SPEC-2739 | current | behaviour |  | `test/cake_web/controllers/error_html_test.exs:66` | is still answered in JSON, with no layout, when JSON is asked for |  |
| SPEC-2740 | current | behaviour | V | `test/cake_web/controllers/error_json_test.exs:4` | renders 404 |  |
| SPEC-2741 | current | behaviour | V | `test/cake_web/controllers/error_json_test.exs:8` | renders 500 |  |
| SPEC-2742 | current | behaviour |  | `test/cake_web/controllers/page_controller_test.exs:16` | shows the product name, a sentence about it and a log-in button |  |
| SPEC-2743 | current | behaviour |  | `test/cake_web/controllers/page_controller_test.exs:24` | is no longer the Phoenix welcome page |  |
| SPEC-2744 | current | behaviour |  | `test/cake_web/controllers/page_controller_test.exs:33` | sends a member to the chat |  |
| SPEC-2745 | current | behaviour |  | `test/cake_web/controllers/page_controller_test.exs:39` | sends an admin to the chat |  |
| SPEC-2746 | current | behaviour |  | `test/cake_web/controllers/page_controller_test.exs:47` | carries a flash through to the chat page |  |
| SPEC-2747 | current | behaviour |  | `test/cake_web/controllers/user_session_controller_concurrency_test.exs:74` | a log-in that waits on its user's deletion is refused as a wrong username or password, and stores no session |  |
| SPEC-2748 | current | behaviour |  | `test/cake_web/controllers/user_session_controller_test.exs:11` | logs the user in |  |
| SPEC-2749 | current | behaviour |  | `test/cake_web/controllers/user_session_controller_test.exs:32` | logs the user in whatever the letter case of the username |  |
| SPEC-2750 | current | behaviour |  | `test/cake_web/controllers/user_session_controller_test.exs:53` | refuses a user who has not confirmed their email, until they are confirmed |  |
| SPEC-2751 | current | behaviour |  | `test/cake_web/controllers/user_session_controller_test.exs:83` | refuses an unconfirmed user after a password update as well |  |
| SPEC-2752 | current | behaviour |  | `test/cake_web/controllers/user_session_controller_test.exs:96` | logs the user in with remember me |  |
| SPEC-2753 | current | behaviour |  | `test/cake_web/controllers/user_session_controller_test.exs:110` | logs the user in with return to |  |
| SPEC-2754 | current | behaviour |  | `test/cake_web/controllers/user_session_controller_test.exs:125` | login following password update |  |
| SPEC-2755 | current | behaviour |  | `test/cake_web/controllers/user_session_controller_test.exs:139` | redirects to login page with invalid credentials |  |
| SPEC-2756 | current | behaviour |  | `test/cake_web/controllers/user_session_controller_test.exs:150` | answers an unknown username and a wrong password alike |  |
| SPEC-2757 | current | behaviour |  | `test/cake_web/controllers/user_session_controller_test.exs:168` | does not take the user's email in place of the username |  |
| SPEC-2758 | current | behaviour |  | `test/cake_web/controllers/user_session_controller_test.exs:181` | refuses a username with a NUL byte like any other bad log-in |  |
| SPEC-2759 | current | behaviour |  | `test/cake_web/controllers/user_session_controller_test.exs:194` | logs the user out |  |
| SPEC-2760 | current | behaviour |  | `test/cake_web/controllers/user_session_controller_test.exs:201` | succeeds even if the user is not logged in |  |
| SPEC-2761 | current | behaviour |  | `test/cake_web/live/admin/user_live_test.exs:185` | shows each login's username, email, role, confirmation and created date, in username order, in the wide column |  |
| SPEC-2762 | current | behaviour |  | `test/cake_web/live/admin/user_live_test.exs:214` | never shows a password hash |  |
| SPEC-2763 | current | behaviour |  | `test/cake_web/live/admin/user_live_test.exs:223` | drops the email, the confirmation and the created date on a phone |  |
| SPEC-2764 | current | behaviour |  | `test/cake_web/live/admin/user_live_test.exs:243` | leads to a login's own page, to its form, and to the form for a new one |  |
| SPEC-2765 | current | behaviour |  | `test/cake_web/live/admin/user_live_test.exs:268` | shows the username, email, role, confirmation and created date, and leads to the form and to setting a password |  |
| SPEC-2766 | current | behaviour |  | `test/cake_web/live/admin/user_live_test.exs:298` | is a POST, so nothing typed goes into the address |  |
| SPEC-2767 | current | behaviour |  | `test/cake_web/live/admin/user_live_test.exs:316` | sends the admin back to the list, saying so, from its page and from both its forms |  |
| SPEC-2768 | current | behaviour |  | `test/cake_web/live/admin/user_live_test.exs:344` | confirms a login that is not confirmed, which can then log in |  |
| SPEC-2769 | current | behaviour |  | `test/cake_web/live/admin/user_live_test.exs:360` | takes a confirmation back, behind a confirmation, and the login can no longer log in |  |
| SPEC-2770 | current | behaviour |  | `test/cake_web/live/admin/user_live_test.exs:375` | offers no way to take back the admin's own confirmation, and refuses a request for it with a notice |  |
| SPEC-2771 | current | behaviour |  | `test/cake_web/live/admin/user_live_test.exs:390` | offers an admin no way to confirm their own email, and refuses a request for it with a notice |  |
| SPEC-2772 | current | behaviour |  | `test/cake_web/live/admin/user_live_test.exs:408` | refuses to take back the last confirmed admin's confirmation, with a notice, and changes nothing |  |
| SPEC-2773 | current | behaviour |  | `test/cake_web/live/admin/user_live_test.exs:425` | takes back an admin's confirmation while another confirmed admin remains |  |
| SPEC-2774 | current | behaviour |  | `test/cake_web/live/admin/user_live_test.exs:440` | sends the admin back to the list, saying so, for a login deleted meanwhile |  |
| SPEC-2775 | current | behaviour |  | `test/cake_web/live/admin/user_live_test.exs:455` | an admin demoted while the page is open confirms nothing from it |  |
| SPEC-2776 | current | behaviour |  | `test/cake_web/live/admin/user_live_test.exs:473` | takes a username, an email, a password and a role, and the login works at once |  |
| SPEC-2777 | current | behaviour |  | `test/cake_web/live/admin/user_live_test.exs:503` | makes an admin when asked to |  |
| SPEC-2778 | current | behaviour |  | `test/cake_web/live/admin/user_live_test.exs:521` | holds the password to the length rule, and never renders what was typed back |  |
| SPEC-2779 | current | behaviour |  | `test/cake_web/live/admin/user_live_test.exs:565` | requires the email, and holds it to the rules registration does |  |
| SPEC-2780 | current | behaviour |  | `test/cake_web/live/admin/user_live_test.exs:586` | refuses an email another login has, whatever its letter case, as an error on the field |  |
| SPEC-2781 | current | behaviour |  | `test/cake_web/live/admin/user_live_test.exs:612` | shows no error under a field nobody has touched yet |  |
| SPEC-2782 | current | behaviour |  | `test/cake_web/live/admin/user_live_test.exs:636` | ignores a return_to in the address |  |
| SPEC-2783 | current | behaviour |  | `test/cake_web/live/admin/user_live_test.exs:654` | refuses a username that is taken, whatever its letter case, as an error on the field |  |
| SPEC-2784 | current | behaviour |  | `test/cake_web/live/admin/user_live_test.exs:675` | logs neither the password typed nor the one submitted |  |
| SPEC-2785 | current | behaviour |  | `test/cake_web/live/admin/user_live_test.exs:728` | the new-login form holds no password, after typing and after a refused save |  |
| SPEC-2786 | current | behaviour |  | `test/cake_web/live/admin/user_live_test.exs:741` | the password form holds no password, after typing and after a refused save |  |
| SPEC-2787 | current | behaviour |  | `test/cake_web/live/admin/user_live_test.exs:755` | setting a password for a login deleted meanwhile says so, goes back to the list, and logs no password |  |
| SPEC-2788 | current | behaviour |  | `test/cake_web/live/admin/user_live_test.exs:774` | a save that raises is reported on the page and in the log, without the password |  |
| SPEC-2789 | current | behaviour |  | `test/cake_web/live/admin/user_live_test.exs:815` | a database that cannot be read while a password is typed or saved turns the admin away and logs no password |  |
| SPEC-2790 | current | behaviour |  | `test/cake_web/live/admin/user_live_test.exs:847` | a field sent as something other than text is ignored, on a change and on a save |  |
| SPEC-2791 | current | behaviour |  | `test/cake_web/live/admin/user_live_test.exs:874` | an event the form does not know is ignored |  |
| SPEC-2792 | current | behaviour |  | `test/cake_web/live/admin/user_live_test.exs:887` | changes the username, the email and the role, and asks for no password |  |
| SPEC-2793 | current | behaviour |  | `test/cake_web/live/admin/user_live_test.exs:919` | keeps the login confirmed when its email is changed |  |
| SPEC-2794 | current | behaviour |  | `test/cake_web/live/admin/user_live_test.exs:935` | refuses an email another login has, as an error on the field, and requires one |  |
| SPEC-2795 | current | behaviour |  | `test/cake_web/live/admin/user_live_test.exs:949` | goes back to the login's own page when it was opened from there |  |
| SPEC-2796 | current | behaviour |  | `test/cake_web/live/admin/user_live_test.exs:963` | writes only the field that was changed on the form, over a change made elsewhere meanwhile |  |
| SPEC-2797 | current | behaviour |  | `test/cake_web/live/admin/user_live_test.exs:986` | after a refused save, a field set back to what it was when the form was opened is still a change |  |
| SPEC-2798 | current | behaviour |  | `test/cake_web/live/admin/user_live_test.exs:1007` | says so, and goes back to the list, when the login was deleted meanwhile |  |
| SPEC-2799 | current | behaviour |  | `test/cake_web/live/admin/user_live_test.exs:1021` | leaves the password alone, even when a request carries one |  |
| SPEC-2800 | current | behaviour |  | `test/cake_web/live/admin/user_live_test.exs:1038` | refuses a username another login has, as an error on the field |  |
| SPEC-2801 | current | behaviour |  | `test/cake_web/live/admin/user_live_test.exs:1054` | refuses to demote the last admin, as an error on the role, and changes nothing |  |
| SPEC-2802 | current | behaviour |  | `test/cake_web/live/admin/user_live_test.exs:1074` | refuses to demote the last confirmed admin while the other admins are unconfirmed, as an error on the role, and changes nothing |  |
| SPEC-2803 | current | behaviour |  | `test/cake_web/live/admin/user_live_test.exs:1093` | demotes an admin while another remains |  |
| SPEC-2804 | current | behaviour |  | `test/cake_web/live/admin/user_live_test.exs:1106` | is its own form, with the password and nothing else |  |
| SPEC-2805 | current | behaviour |  | `test/cake_web/live/admin/user_live_test.exs:1122` | makes the old password stop working everywhere at once: sessions, tokens and open pages |  |
| SPEC-2806 | current | behaviour |  | `test/cake_web/live/admin/user_live_test.exs:1156` | holds the password to the length rule, renders nothing back, and ends no session |  |
| SPEC-2807 | current | behaviour |  | `test/cake_web/live/admin/user_live_test.exs:1180` | changes the password and nothing else, whatever else a request carries |  |
| SPEC-2808 | current | behaviour |  | `test/cake_web/live/admin/user_live_test.exs:1197` | asks for confirmation, then removes the login, its sessions and its open pages |  |
| SPEC-2809 | current | behaviour |  | `test/cake_web/live/admin/user_live_test.exs:1215` | does not leave the last deletion's message beside a refusal |  |
| SPEC-2810 | current | behaviour |  | `test/cake_web/live/admin/user_live_test.exs:1233` | refuses to delete the last confirmed admin while the other admins are unconfirmed, with a notice, and deletes nothing |  |
| SPEC-2811 | current | behaviour |  | `test/cake_web/live/admin/user_live_test.exs:1247` | deletes another admin while one remains |  |
| SPEC-2812 | current | behaviour |  | `test/cake_web/live/admin/user_live_test.exs:1256` | takes a login that was already deleted off the list, and says so |  |
| SPEC-2813 | current | behaviour |  | `test/cake_web/live/admin/user_live_test.exs:1267` | answers a request to delete what is not a login as one for a login that is gone, and ignores one that names nothing |  |
| SPEC-2814 | current | behaviour |  | `test/cake_web/live/admin/user_live_test.exs:1282` | offers an admin no way to delete their own login |  |
| SPEC-2815 | current | behaviour |  | `test/cake_web/live/admin/user_live_test.exs:1290` | refuses an admin's request to delete their own login with a notice, and deletes nothing |  |
| SPEC-2816 | current | behaviour |  | `test/cake_web/live/admin/user_live_test.exs:1306` | refuses the only admin's request to delete their own login the same way |  |
| SPEC-2817 | current | behaviour |  | `test/cake_web/live/admin/user_live_test.exs:1332` | an admin opens every screen, each with its title |  |
| SPEC-2818 | current | behaviour |  | `test/cake_web/live/admin/user_live_test.exs:1345` | a member is sent to the home page with a not-authorized flash, from every screen |  |
| SPEC-2819 | current | behaviour |  | `test/cake_web/live/admin/user_live_test.exs:1361` | a visitor who is not logged in is sent to the log-in page, from every screen |  |
| SPEC-2820 | current | behaviour |  | `test/cake_web/live/admin/user_live_test.exs:1376` | an admin demoted while the list is open can delete nothing from it |  |
| SPEC-2821 | current | behaviour |  | `test/cake_web/live/admin/user_live_test.exs:1390` | an admin deleted or logged out while the list is open is sent to the log-in page, and deletes nothing |  |
| SPEC-2822 | current | behaviour |  | `test/cake_web/live/admin/user_live_test.exs:1412` | an admin demoted while a form is open can save nothing from it |  |
| SPEC-2823 | current | behaviour |  | `test/cake_web/live/admin_live_test.exs:32` | mounts for an admin, under the heading Admin |  |
| SPEC-2824 | current | behaviour |  | `test/cake_web/live/admin_live_test.exs:39` | links to the logins |  |
| SPEC-2825 | current | behaviour |  | `test/cake_web/live/admin_live_test.exs:50` | sends a member to the home page with a not-authorized flash |  |
| SPEC-2826 | current | behaviour |  | `test/cake_web/live/admin_live_test.exs:58` | sends a visitor who is not logged in to the log-in page |  |
| SPEC-2827 | current | behaviour |  | `test/cake_web/live/admin_live_test.exs:66` | turns a demoted admin away on their next navigation |  |
| SPEC-2828 | current | behaviour |  | `test/cake_web/live/admin_live_test.exs:80` | lets a promoted member in on their next navigation |  |
| SPEC-2829 | current | behaviour |  | `test/cake_web/live/admin_live_test.exs:91` | sends a deleted user to the log-in page |  |
| SPEC-2830 | current | behaviour |  | `test/cake_web/live/admin_live_test.exs:108` | answers an admin with the page |  |
| SPEC-2831 | current | behaviour |  | `test/cake_web/live/admin_live_test.exs:114` | redirects a member to the home page with a not-authorized flash |  |
| SPEC-2832 | current | behaviour |  | `test/cake_web/live/admin_live_test.exs:121` | redirects a visitor who is not logged in to the log-in page, and remembers where they were going |  |
| SPEC-2833 | current | behaviour |  | `test/cake_web/live/chat_live/question_form_property_test.exs:38` | valid exactly when the mode is auto or manual and the question is present before sanitising |  |
| SPEC-2834 | current | behaviour |  | `test/cake_web/live/chat_live/question_form_property_test.exs:48` | a valid question comes out with its NUL bytes removed, even when nothing else remains |  |
| SPEC-2835 | current | behaviour |  | `test/cake_web/live/chat_live/question_form_test.exs:13` | is valid with a question and a mode |  |
| SPEC-2836 | current | behaviour |  | `test/cake_web/live/chat_live/question_form_test.exs:17` | requires both question and mode |  |
| SPEC-2837 | current | behaviour |  | `test/cake_web/live/chat_live/selection_form_property_test.exs:37` | valid exactly when the non-blank selection is non-empty and a subset of the available ids |  |
| SPEC-2838 | current | behaviour |  | `test/cake_web/live/chat_live/selection_form_property_test.exs:48` | a valid selection carries exactly the non-blank ids, in submission order |  |
| SPEC-2839 | current | behaviour |  | `test/cake_web/live/chat_live/selection_form_test.exs:15` | is valid when the selection is a subset of the available ids |  |
| SPEC-2840 | current | behaviour |  | `test/cake_web/live/chat_live/selection_form_test.exs:19` | is invalid when a selected id is not in the available set |  |
| SPEC-2841 | current | behaviour |  | `test/cake_web/live/chat_live/selection_form_test.exs:26` | an empty, all-blank or nil selection is invalid (found by the property test and review) |  |
| SPEC-2842 | current | behaviour |  | `test/cake_web/live/chat_live_integration_test.exs:79` | mount → submit → real retrieval → PubSub round trip → answer and sources rendered |  |
| SPEC-2843 | current | behaviour |  | `test/cake_web/live/chat_live_integration_test.exs:129` | candidates from real hits are offered by document, and 'Use all' answers over them |  |
| SPEC-2844 | current | behaviour |  | `test/cake_web/live/chat_live_property_test.exs:79` | a chip has a download arrow exactly when a :download action has its source_ref |  |
| SPEC-2845 | current | behaviour |  | `test/cake_web/live/chat_live_property_test.exs:108` | the notice counts the hallucinated citations and has a general line exactly for the rest |  |
| SPEC-2846 | current | behaviour |  | `test/cake_web/live/chat_live_test.exs:13` | redirects to the login page when the user is not authenticated |  |
| SPEC-2847 | current | behaviour |  | `test/cake_web/live/chat_live_test.exs:20` | renders the chat page in idle state |  |
| SPEC-2848 | current | behaviour |  | `test/cake_web/live/chat_live_test.exs:28` | an empty conversation shows a prompt with a link to Upload, not a blank page |  |
| SPEC-2849 | current | behaviour |  | `test/cake_web/live/chat_live_test.exs:38` | the prompt gives way to the first message |  |
| SPEC-2850 | current | behaviour |  | `test/cake_web/live/chat_live_test.exs:49` | shows manual selection as a labelled toggle with a line saying what it does |  |
| SPEC-2851 | current | behaviour |  | `test/cake_web/live/chat_live_test.exs:71` | asks for the hook that keeps the newest message in view |  |
| SPEC-2852 | current | behaviour |  | `test/cake_web/live/chat_live_test.exs:81` | the messages are a log, and the candidate panel is outside it |  |
| SPEC-2853 | current | behaviour |  | `test/cake_web/live/chat_live_test.exs:96` | asks the shell for the wide column |  |
| SPEC-2854 | current | behaviour |  | `test/cake_web/live/chat_live_test.exs:102` | stops its Conversation when the LiveView process exits |  |
| SPEC-2855 | current | behaviour |  | `test/cake_web/live/chat_live_test.exs:115` | spawns exactly one Conversation process per live mount |  |
| SPEC-2856 | current | behaviour |  | `test/cake_web/live/chat_live_test.exs:127` | appends user message to the chat |  |
| SPEC-2857 | current | behaviour |  | `test/cake_web/live/chat_live_test.exs:138` | the question and the answer are chat bubbles on opposite sides |  |
| SPEC-2858 | current | behaviour |  | `test/cake_web/live/chat_live_test.exs:166` | the send button is disabled until there is a question to send |  |
| SPEC-2859 | current | behaviour | V | `test/cake_web/live/chat_live_test.exs:181` | rejects empty question |  |
| SPEC-2860 | current | behaviour |  | `test/cake_web/live/chat_live_test.exs:195` | :state_change to :generating says an answer is being written and hides the form |  |
| SPEC-2861 | current | behaviour |  | `test/cake_web/live/chat_live_test.exs:206` | :state_change to :retrieving says the documents are being searched and hides the form |  |
| SPEC-2862 | current | behaviour |  | `test/cake_web/live/chat_live_test.exs:220` | the :generating line does not say which stage the turn is in |  |
| SPEC-2863 | current | behaviour |  | `test/cake_web/live/chat_live_test.exs:228` | neither working line is on the page while the conversation is idle |  |
| SPEC-2864 | current | behaviour |  | `test/cake_web/live/chat_live_test.exs:235` | :candidates_ready shows selection panel |  |
| SPEC-2865 | current | behaviour |  | `test/cake_web/live/chat_live_test.exs:247` | :response_ready appends assistant message and returns to idle |  |
| SPEC-2866 | current | behaviour |  | `test/cake_web/live/chat_live_test.exs:262` | :response_ready with citations renders a numbered chip per source |  |
| SPEC-2867 | current | behaviour |  | `test/cake_web/live/chat_live_test.exs:282` | a source's preview opens from the keyboard and by tap, not only on hover |  |
| SPEC-2868 | current | behaviour |  | `test/cake_web/live/chat_live_test.exs:308` | a source's preview sits inside the row of sources |  |
| SPEC-2869 | current | behaviour |  | `test/cake_web/live/chat_live_test.exs:330` | a source's arrow is the download action for its source_ref, named after the chip |  |
| SPEC-2870 | current | behaviour |  | `test/cake_web/live/chat_live_test.exs:355` | the arrow's link encodes the source_ref's segments |  |
| SPEC-2871 | current | behaviour |  | `test/cake_web/live/chat_live_test.exs:378` | a source with no download action has no arrow, whatever its source_ref |  |
| SPEC-2872 | current | behaviour |  | `test/cake_web/live/chat_live_test.exs:402` | two sources in one file share its one download action |  |
| SPEC-2873 | current | behaviour |  | `test/cake_web/live/chat_live_test.exs:431` | an action that is not a download puts no arrow on a chip |  |
| SPEC-2874 | current | behaviour |  | `test/cake_web/live/chat_live_test.exs:449` | a hallucinated citation is reported in a warning notice under its answer |  |
| SPEC-2875 | current | behaviour |  | `test/cake_web/live/chat_live_test.exs:489` | several hallucinated citations are one notice, with their count |  |
| SPEC-2876 | current | behaviour |  | `test/cake_web/live/chat_live_test.exs:508` | an answer with no warnings has no warning notice |  |
| SPEC-2877 | current | behaviour |  | `test/cake_web/live/chat_live_test.exs:523` | a warning of a kind the page does not know is a general line in the notice |  |
| SPEC-2878 | current | behaviour |  | `test/cake_web/live/chat_live_test.exs:544` | hallucinated citations and other warnings share one notice, a line each |  |
| SPEC-2879 | current | behaviour |  | `test/cake_web/live/chat_live_test.exs:564` | each answer keeps its own warning |  |
| SPEC-2880 | current | behaviour |  | `test/cake_web/live/chat_live_test.exs:582` | an answer that cites nothing has no sources |  |
| SPEC-2881 | current | behaviour |  | `test/cake_web/live/chat_live_test.exs:594` | :error shows a safe message without leaking the reason and returns to idle |  |
| SPEC-2882 | current | behaviour |  | `test/cake_web/live/chat_live_test.exs:613` | each candidate document is a card with its title, chunk count, page label and preview, and a checkbox |  |
| SPEC-2883 | current | behaviour |  | `test/cake_web/live/chat_live_test.exs:632` | validate_selection updates form state |  |
| SPEC-2884 | current | behaviour |  | `test/cake_web/live/chat_live_test.exs:651` | Use selected is disabled exactly while no document is selected, and Use all never is |  |
| SPEC-2885 | current | behaviour |  | `test/cake_web/live/chat_live_test.exs:679` | Use all disables itself while its click is in flight |  |
| SPEC-2886 | current | behaviour |  | `test/cake_web/live/chat_live_test.exs:687` | Use selected submits the selection form from the bar under the cards |  |
| SPEC-2887 | current | behaviour |  | `test/cake_web/live/chat_live_test.exs:698` | DOWN message shows a safe message without leaking the crash reason |  |
| SPEC-2888 | current | behaviour |  | `test/cake_web/live/chat_live_test.exs:709` | a dead conversation disarms the question form instead of crashing the view |  |
| SPEC-2889 | current | behaviour |  | `test/cake_web/live/chat_live_test.exs:731` | a manual submit that reaches a dead pid before its :DOWN neither crashes the view nor keeps the question |  |
| SPEC-2890 | current | behaviour |  | `test/cake_web/live/chat_live_test.exs:762` | an auto submit that reaches a dead pid before its :DOWN does not keep the question |  |
| SPEC-2891 | current | behaviour |  | `test/cake_web/live/chat_live_test.exs:785` | a document selection that reaches a dead pid before its :DOWN does not crash the view |  |
| SPEC-2892 | current | behaviour |  | `test/cake_web/live/chat_live_test.exs:805` | an ended conversation says so in a notice that offers a new one, and keeps the history |  |
| SPEC-2893 | current | behaviour |  | `test/cake_web/live/chat_live_test.exs:836` | starting a new conversation re-arms the form with a live process |  |
| SPEC-2894 | current | behaviour |  | `test/cake_web/live/chat_live_test.exs:853` | a repeated new_conversation event does not start a second conversation |  |
| SPEC-2895 | current | behaviour |  | `test/cake_web/live/mailed_link_user_gone_test.exs:56` | registration says that the account no longer exists, keeps the form up, and mails nothing |  |
| SPEC-2896 | current | behaviour |  | `test/cake_web/live/mailed_link_user_gone_test.exs:81` | the confirmation instructions page answers as it answers any email, and mails nothing |  |
| SPEC-2897 | current | behaviour |  | `test/cake_web/live/mailed_link_user_gone_test.exs:98` | the forgotten-password page answers as it answers any email, and mails nothing |  |
| SPEC-2898 | current | behaviour |  | `test/cake_web/live/parsed_book_live_test.exs:51` | an anonymous visitor is sent to the log-in page from the list |  |
| SPEC-2899 | current | behaviour |  | `test/cake_web/live/parsed_book_live_test.exs:56` | an anonymous visitor is sent to the log-in page from a document |  |
| SPEC-2900 | current | behaviour |  | `test/cake_web/live/parsed_book_live_test.exs:63` | the same holds for a plain request, before any LiveView is mounted |  |
| SPEC-2901 | current | behaviour |  | `test/cake_web/live/parsed_book_live_test.exs:74` | is headed Documents and asks for the wide column |  |
| SPEC-2902 | current | behaviour |  | `test/cake_web/live/parsed_book_live_test.exs:82` | shows every document, newest first |  |
| SPEC-2903 | current | behaviour |  | `test/cake_web/live/parsed_book_live_test.exs:92` | shows a document's title as a link to its page |  |
| SPEC-2904 | current | behaviour |  | `test/cake_web/live/parsed_book_live_test.exs:104` | displays a title as the chat does |  |
| SPEC-2905 | current | behaviour |  | `test/cake_web/live/parsed_book_live_test.exs:114` | leaves a title that mentions a page as it is |  |
| SPEC-2906 | current | behaviour |  | `test/cake_web/live/parsed_book_live_test.exs:129` | calls a document Untitled when nothing of its title can be shown, and still links to it |  |
| SPEC-2907 | current | behaviour |  | `test/cake_web/live/parsed_book_live_test.exs:139` | shows the page count, and a dash for a document that has none |  |
| SPEC-2908 | current | behaviour |  | `test/cake_web/live/parsed_book_live_test.exs:151` | shows each status as a badge, in the status's own colour |  |
| SPEC-2909 | current | behaviour |  | `test/cake_web/live/parsed_book_live_test.exs:172` | shows when a document was uploaded, in UTC, readable by a machine too |  |
| SPEC-2910 | current | behaviour |  | `test/cake_web/live/parsed_book_live_test.exs:183` | links to the source through the download route, one path segment per key segment |  |
| SPEC-2911 | current | behaviour |  | `test/cake_web/live/parsed_book_live_test.exs:195` | names each download link after its document |  |
| SPEC-2912 | current | behaviour |  | `test/cake_web/live/parsed_book_live_test.exs:208` | offers nothing that creates, edits or deletes |  |
| SPEC-2913 | current | behaviour |  | `test/cake_web/live/parsed_book_live_test.exs:225` | says so in a sentence and links to Upload, with no table |  |
| SPEC-2914 | current | behaviour |  | `test/cake_web/live/parsed_book_live_test.exs:238` | a list with a document in it has no empty state |  |
| SPEC-2915 | current | behaviour |  | `test/cake_web/live/parsed_book_live_test.exs:251` | shows a document uploaded since the page was opened, above the older ones |  |
| SPEC-2916 | current | behaviour |  | `test/cake_web/live/parsed_book_live_test.exs:269` | says when the list was read, and reads it again |  |
| SPEC-2917 | current | behaviour |  | `test/cake_web/live/parsed_book_live_test.exs:289` | shows a status that has changed since |  |
| SPEC-2918 | current | behaviour |  | `test/cake_web/live/parsed_book_live_test.exs:299` | replaces the empty state with the list once something has been uploaded |  |
| SPEC-2919 | current | behaviour |  | `test/cake_web/live/parsed_book_live_test.exs:315` | is headed with its title, displayed as the list displays it |  |
| SPEC-2920 | current | behaviour |  | `test/cake_web/live/parsed_book_live_test.exs:322` | is titled with the document's title and then the product's |  |
| SPEC-2921 | current | behaviour |  | `test/cake_web/live/parsed_book_live_test.exs:329` | shows the list's fields, and the authors, the word count and the number of chunks |  |
| SPEC-2922 | current | behaviour |  | `test/cake_web/live/parsed_book_live_test.exs:371` | shows a dash for what a document does not have, and zero chunks as 0 |  |
| SPEC-2923 | current | behaviour |  | `test/cake_web/live/parsed_book_live_test.exs:381` | links back to the list, in the page and in the top bar |  |
| SPEC-2924 | current | behaviour |  | `test/cake_web/live/parsed_book_live_test.exs:390` | is headed Untitled when nothing of its title can be shown |  |
| SPEC-2925 | current | behaviour |  | `test/cake_web/live/parsed_book_live_test.exs:399` | offers nothing that edits or deletes |  |
| SPEC-2926 | current | behaviour |  | `test/cake_web/live/parsed_book_live_test.exs:409` | that does not exist is a 404 |  |
| SPEC-2927 | current | behaviour |  | `test/cake_web/live/search_live_test.exs:21` | redirects to the login page when the user is not authenticated |  |
| SPEC-2928 | current | behaviour |  | `test/cake_web/live/search_live_test.exs:28` | mounts and renders the search form |  |
| SPEC-2929 | current | behaviour |  | `test/cake_web/live/search_live_test.exs:36` | starts with no results, no loading indicator, and no error |  |
| SPEC-2930 | current | behaviour |  | `test/cake_web/live/search_live_test.exs:43` | ignores blank queries without crashing the LiveView |  |
| SPEC-2931 | current | behaviour |  | `test/cake_web/live/search_live_test.exs:57` | reads embedding model from application config |  |
| SPEC-2932 | current | behaviour |  | `test/cake_web/live/search_live_test.exs:136` | shows each book as a card: a title linking to the download, the hit count, a chip per page |  |
| SPEC-2933 | current | behaviour |  | `test/cake_web/live/search_live_test.exs:150` | encodes the storage key in the download link, segment by segment |  |
| SPEC-2934 | current | behaviour |  | `test/cake_web/live/search_live_test.exs:157` | every page chip can be reached with the keyboard and is described by its preview |  |
| SPEC-2935 | current | behaviour |  | `test/cake_web/live/search_live_test.exs:175` | gives every preview an id of its own, across books |  |
| SPEC-2936 | current | behaviour |  | `test/cake_web/live/search_live_test.exs:214` | before any search there is no result, no empty state, no indicator and no error |  |
| SPEC-2937 | current | behaviour |  | `test/cake_web/live/search_live_test.exs:222` | while searching, a status says so |  |
| SPEC-2938 | current | behaviour |  | `test/cake_web/live/search_live_test.exs:230` | a failed search shows its message as an error notice |  |
| SPEC-2939 | current | behaviour |  | `test/cake_web/live/search_live_test.exs:238` | a search that found nothing says so, naming the query |  |
| SPEC-2940 | current | behaviour |  | `test/cake_web/live/search_live_test.exs:245` | the empty state gives way to the indicator while the next search runs |  |
| SPEC-2941 | current | behaviour |  | `test/cake_web/live/search_live_test.exs:252` | the empty state gives way to the error when the next search fails |  |
| SPEC-2942 | current | behaviour |  | `test/cake_web/live/search_live_test.exs:260` | results are shown without the empty state |  |
| SPEC-2943 | current | behaviour |  | `test/cake_web/live/search_live_test.exs:298` | shows the empty state, naming the query, and no results |  |
| SPEC-2944 | current | behaviour |  | `test/cake_web/live/search_live_test.exs:336` | shows a generic message without leaking the internal error |  |
| SPEC-2945 | current | behaviour |  | `test/cake_web/live/upload_live_test.exs:14` | redirects to the login page when the user is not authenticated |  |
| SPEC-2946 | current | behaviour |  | `test/cake_web/live/upload_live_test.exs:21` | renders the upload page in idle state |  |
| SPEC-2947 | current | behaviour |  | `test/cake_web/live/upload_live_test.exs:34` | submit button is disabled with no files queued |  |
| SPEC-2948 | current | behaviour |  | `test/cake_web/live/upload_live_test.exs:40` | the drop zone states what is accepted and the limits the page enforces |  |
| SPEC-2949 | current | behaviour |  | `test/cake_web/live/upload_live_test.exs:51` | the drop zone hands dropped files to the files input, and the folder option has its own |  |
| SPEC-2950 | current | behaviour |  | `test/cake_web/live/upload_live_test.exs:69` | renders queued PDF entry without crashing (regression: entry.errors KeyError) |  |
| SPEC-2951 | current | behaviour |  | `test/cake_web/live/upload_live_test.exs:86` | a queued file shows its name, its size, a progress bar and a remove button |  |
| SPEC-2952 | current | behaviour |  | `test/cake_web/live/upload_live_test.exs:110` | rejects non-accepted file types at preflight, and says so on the file |  |
| SPEC-2953 | current | behaviour |  | `test/cake_web/live/upload_live_test.exs:132` | cannot submit while a queued file is refused, until it is removed |  |
| SPEC-2954 | current | behaviour |  | `test/cake_web/live/upload_live_test.exs:166` | says when more files are queued than one upload takes |  |
| SPEC-2955 | current | behaviour |  | `test/cake_web/live/upload_live_test.exs:196` | a file's bar shows how much of it has been uploaded |  |
| SPEC-2956 | current | behaviour |  | `test/cake_web/live/upload_live_test.exs:209` | the remove button says which file it removes |  |
| SPEC-2957 | current | behaviour |  | `test/cake_web/live/upload_live_test.exs:225` | while files upload, the button says so |  |
| SPEC-2958 | current | behaviour |  | `test/cake_web/live/upload_live_test.exs:233` | accepts PDF files from folder upload |  |
| SPEC-2959 | current | behaviour |  | `test/cake_web/live/upload_live_test.exs:248` | rejects non-PDF files from folder upload at preflight |  |
| SPEC-2960 | current | behaviour |  | `test/cake_web/live/upload_live_test.exs:259` | the folder option states its own limits |  |
| SPEC-2961 | current | behaviour |  | `test/cake_web/live/upload_live_test.exs:269` | says when a folder holds more files than the folder upload takes |  |
| SPEC-2962 | current | behaviour |  | `test/cake_web/live/upload_live_test.exs:293` | a refused folder file blocks the submit until it is removed |  |
| SPEC-2963 | current | behaviour |  | `test/cake_web/live/upload_live_test.exs:325` | accepts PDFs and rejects non-PDFs in a mixed folder upload |  |
| SPEC-2964 | current | behaviour |  | `test/cake_web/live/upload_live_test.exs:346` | explains each rejection in words rather than an Elixir term |  |
| SPEC-2965 | current | behaviour |  | `test/cake_web/live/upload_live_test.exs:373` | rejects an archive whose PDFs declare more than the cap, naming the cap |  |
| SPEC-2966 | current | behaviour |  | `test/cake_web/live/upload_live_test.exs:400` | ingests the other files and names each rejected archive beside them |  |
| SPEC-2967 | current | behaviour |  | `test/cake_web/live/upload_live_test.exs:450` | is an error alert, with a way back to the form |  |
| SPEC-2968 | current | behaviour |  | `test/cake_web/live/upload_live_test.exs:479` | says that it shows no progress, and to keep the tab open |  |
| SPEC-2969 | current | behaviour |  | `test/cake_web/live/upload_live_test.exs:502` | reports the figures, and that nothing was ingested when nothing was |  |
| SPEC-2970 | current | behaviour |  | `test/cake_web/live/upload_live_test.exs:527` | \"Upload more\" goes back to an empty form, and is not the primary button |  |
| SPEC-2971 | current | behaviour |  | `test/cake_web/live/upload_live_test.exs:548` | is a success with the pipeline's banner and links to the documents and the chat |  |
| SPEC-2972 | current | behaviour |  | `test/cake_web/live/upload_live_test.exs:562` | is a warning when some failed, and still links to the chat |  |
| SPEC-2973 | current | behaviour |  | `test/cake_web/live/upload_live_test.exs:576` | says that nothing new was indexed when nothing was, without calling it a success |  |
| SPEC-2974 | current | behaviour |  | `test/cake_web/live/upload_live_test.exs:587` | counts the non-PDF files that were skipped |  |
| SPEC-2975 | current | behaviour |  | `test/cake_web/live/upload_live_test.exs:600` | sets an error status naming the reason instead of crashing |  |
| SPEC-2976 | current | behaviour |  | `test/cake_web/live/user_confirmation_instructions_live_test.exs:15` | renders the resend confirmation page |  |
| SPEC-2977 | current | behaviour |  | `test/cake_web/live/user_confirmation_instructions_live_test.exs:20` | sends a new confirmation token |  |
| SPEC-2978 | current | behaviour |  | `test/cake_web/live/user_confirmation_instructions_live_test.exs:35` | does not send confirmation token if user is confirmed |  |
| SPEC-2979 | current | behaviour |  | `test/cake_web/live/user_confirmation_instructions_live_test.exs:52` | does not send confirmation token if email is invalid |  |
| SPEC-2980 | current | behaviour | V | `test/cake_web/live/user_confirmation_live_test.exs:15` | renders confirmation page |  |
| SPEC-2981 | current | behaviour |  | `test/cake_web/live/user_confirmation_live_test.exs:20` | confirms the given token once |  |
| SPEC-2982 | current | behaviour |  | `test/cake_web/live/user_confirmation_live_test.exs:72` | does not confirm email with invalid token |  |
| SPEC-2983 | current | behaviour |  | `test/cake_web/live/user_confirmation_live_test.exs:93` | answers a link whose user was deleted while the page was open as one it does not accept |  |
| SPEC-2984 | current | behaviour | V | `test/cake_web/live/user_forgot_password_live_test.exs:11` | renders email page |  |
| SPEC-2985 | current | behaviour |  | `test/cake_web/live/user_forgot_password_live_test.exs:19` | redirects if already logged in |  |
| SPEC-2986 | current | behaviour |  | `test/cake_web/live/user_forgot_password_live_test.exs:35` | sends a new reset password token |  |
| SPEC-2987 | current | behaviour |  | `test/cake_web/live/user_forgot_password_live_test.exs:50` | does not send reset password token if email is invalid |  |
| SPEC-2988 | current | behaviour |  | `test/cake_web/live/user_forgot_password_live_test.exs:67` | is the same for a matching email and an unknown one |  |
| SPEC-2989 | current | behaviour |  | `test/cake_web/live/user_login_live_test.exs:8` | renders log in page |  |
| SPEC-2990 | current | behaviour |  | `test/cake_web/live/user_login_live_test.exs:16` | asks for a username and a password, and not for an email |  |
| SPEC-2991 | current | behaviour |  | `test/cake_web/live/user_login_live_test.exs:25` | links to the page that resends confirmation instructions |  |
| SPEC-2992 | current | behaviour |  | `test/cake_web/live/user_login_live_test.exs:31` | redirects if already logged in |  |
| SPEC-2993 | current | behaviour |  | `test/cake_web/live/user_login_live_test.exs:43` | redirects if user login with valid credentials |  |
| SPEC-2994 | current | behaviour |  | `test/cake_web/live/user_login_live_test.exs:59` | refuses a user who has not confirmed their email, and says why |  |
| SPEC-2995 | current | behaviour |  | `test/cake_web/live/user_login_live_test.exs:73` | redirects to login page with a flash error if there are no valid credentials |  |
| SPEC-2996 | current | behaviour |  | `test/cake_web/live/user_login_live_test.exs:90` | keeps the typed username in the form after a refused log in |  |
| SPEC-2997 | current | behaviour |  | `test/cake_web/live/user_login_live_test.exs:106` | redirects to registration page when the Register button is clicked |  |
| SPEC-2998 | current | behaviour |  | `test/cake_web/live/user_login_live_test.exs:118` | redirects to forgot password page when the Forgot Password button is clicked |  |
| SPEC-2999 | current | behaviour | V | `test/cake_web/live/user_registration_live_test.exs:11` | renders registration page |  |
| SPEC-3000 | current | behaviour |  | `test/cake_web/live/user_registration_live_test.exs:18` | requires a username, an email and a password |  |
| SPEC-3001 | current | behaviour |  | `test/cake_web/live/user_registration_live_test.exs:26` | redirects if already logged in |  |
| SPEC-3002 | current | behaviour |  | `test/cake_web/live/user_registration_live_test.exs:36` | renders errors for invalid data |  |
| SPEC-3003 | current | behaviour |  | `test/cake_web/live/user_registration_live_test.exs:52` | renders an error for a username that is too short |  |
| SPEC-3004 | current | behaviour |  | `test/cake_web/live/user_registration_live_test.exs:67` | creates the account, sends confirmation instructions, and does not log the user in |  |
| SPEC-3005 | current | behaviour |  | `test/cake_web/live/user_registration_live_test.exs:93` | refuses a registration with no email, and sends nothing |  |
| SPEC-3006 | current | behaviour |  | `test/cake_web/live/user_registration_live_test.exs:110` | creates a member even when the request carries a role |  |
| SPEC-3007 | current | behaviour |  | `test/cake_web/live/user_registration_live_test.exs:131` | renders errors for a duplicated username, whatever its letter case |  |
| SPEC-3008 | current | behaviour |  | `test/cake_web/live/user_registration_live_test.exs:147` | renders errors for duplicated email |  |
| SPEC-3009 | current | behaviour |  | `test/cake_web/live/user_registration_live_test.exs:164` | is absent while typing, present after a refused submit, and gone once the form is valid |  |
| SPEC-3010 | current | behaviour |  | `test/cake_web/live/user_registration_live_test.exs:192` | redirects to login page when the Log in button is clicked |  |
| SPEC-3011 | current | behaviour |  | `test/cake_web/live/user_reset_password_live_test.exs:22` | renders reset password with valid token |  |
| SPEC-3012 | current | behaviour |  | `test/cake_web/live/user_reset_password_live_test.exs:28` | does not render reset password with invalid token |  |
| SPEC-3013 | current | behaviour |  | `test/cake_web/live/user_reset_password_live_test.exs:37` | renders errors for invalid data |  |
| SPEC-3014 | current | behaviour | V | `test/cake_web/live/user_reset_password_live_test.exs:53` | resets password once |  |
| SPEC-3015 | current | behaviour |  | `test/cake_web/live/user_reset_password_live_test.exs:72` | does not reset password on invalid data |  |
| SPEC-3016 | current | behaviour |  | `test/cake_web/live/user_reset_password_live_test.exs:93` | answers a link whose user was deleted while the page was open as one it does not accept |  |
| SPEC-3017 | current | behaviour |  | `test/cake_web/live/user_reset_password_live_test.exs:116` | is absent while typing and present after a refused submit |  |
| SPEC-3018 | current | behaviour |  | `test/cake_web/live/user_reset_password_live_test.exs:131` | redirects to login page when the Log in button is clicked |  |
| SPEC-3019 | current | behaviour |  | `test/cake_web/live/user_reset_password_live_test.exs:143` | redirects to registration page when the Register button is clicked |  |
| SPEC-3020 | current | behaviour | V | `test/cake_web/live/user_settings_live_test.exs:16` | renders settings page |  |
| SPEC-3021 | current | behaviour |  | `test/cake_web/live/user_settings_live_test.exs:29` | shows the username, with no field to change it |  |
| SPEC-3022 | current | behaviour |  | `test/cake_web/live/user_settings_live_test.exs:37` | offers a user who has an email both forms |  |
| SPEC-3023 | current | behaviour |  | `test/cake_web/live/user_settings_live_test.exs:45` | redirects if user is not logged in |  |
| SPEC-3024 | current | behaviour |  | `test/cake_web/live/user_settings_live_test.exs:61` | updates the user email |  |
| SPEC-3025 | current | behaviour |  | `test/cake_web/live/user_settings_live_test.exs:78` | renders errors with invalid data (phx-change) |  |
| SPEC-3026 | current | behaviour |  | `test/cake_web/live/user_settings_live_test.exs:94` | renders errors with invalid data (phx-submit) |  |
| SPEC-3027 | current | behaviour |  | `test/cake_web/live/user_settings_live_test.exs:121` | sends them to the log-in page, and mails nothing |  |
| SPEC-3028 | current | behaviour |  | `test/cake_web/live/user_settings_live_test.exs:144` | updates the user password |  |
| SPEC-3029 | current | behaviour |  | `test/cake_web/live/user_settings_live_test.exs:173` | renders errors with invalid data (phx-change) |  |
| SPEC-3030 | current | behaviour |  | `test/cake_web/live/user_settings_live_test.exs:192` | renders errors with invalid data (phx-submit) |  |
| SPEC-3031 | current | behaviour |  | `test/cake_web/live/user_settings_live_test.exs:213` | sends a user deleted while the page is open to the log-in page |  |
| SPEC-3032 | current | behaviour |  | `test/cake_web/live/user_settings_live_test.exs:248` | updates the user email once |  |
| SPEC-3033 | current | behaviour |  | `test/cake_web/live/user_settings_live_test.exs:266` | does not update email with invalid token |  |
| SPEC-3034 | current | behaviour |  | `test/cake_web/live/user_settings_live_test.exs:275` | redirects if user is not logged in |  |
| SPEC-3035 | current | behaviour |  | `test/cake_web/live_join_authorization_test.exs:27` | an admin demoted after loading /admin cannot mount it, with or without the URL |  |
| SPEC-3036 | current | behaviour |  | `test/cake_web/live_join_authorization_test.exs:42` | a user whose session was revoked after loading /chat cannot mount it, with or without the URL |  |
| SPEC-3037 | current | behaviour |  | `test/cake_web/shell_test.exs:79` | sees no page links on any page, and is offered to log in or register |  |
| SPEC-3038 | current | behaviour |  | `test/cake_web/shell_test.exs:97` | sees chat, documents, upload and search on every page, in the top bar and the collapsed menu, as links to every page but the one being shown |  |
| SPEC-3039 | current | behaviour |  | `test/cake_web/shell_test.exs:109` | sees the page being shown marked as current and not linked |  |
| SPEC-3040 | current | behaviour |  | `test/cake_web/shell_test.exs:125` | sees no link to the admin area on any page |  |
| SPEC-3041 | current | behaviour |  | `test/cake_web/shell_test.exs:131` | has a user menu on every page: the username, change password, log out |  |
| SPEC-3042 | current | behaviour |  | `test/cake_web/shell_test.exs:148` | sees the member's links and then the admin area on every page, the admin page included |  |
| SPEC-3043 | current | behaviour |  | `test/cake_web/shell_test.exs:158` | sees the admin page marked as current and not linked while on it |  |
| SPEC-3044 | current | behaviour |  | `test/cake_web/shell_test.exs:167` | names the product in the top bar, linking home for a visitor and to the chat for a user |  |
| SPEC-3045 | current | behaviour |  | `test/cake_web/shell_test.exs:186` | titles the pages reached with a token too |  |
| SPEC-3046 | current | behaviour |  | `test/cake_web/shell_test.exs:203` | is titled with its own name and then the product's, and the home page with the product's alone |  |
| SPEC-3047 | current | behaviour |  | `test/cake_web/shell_test.exs:210` | carries no Phoenix branding |  |
| SPEC-3048 | current | behaviour |  | `test/cake_web/shell_test.exs:224` | declares an empty icon, and Phoenix's icon and logo are no longer served |  |
| SPEC-3049 | current | behaviour |  | `test/cake_web/titles_property_test.exs:23` | never shows a control or replacement character, nor space at either end |  |
| SPEC-3050 | current | behaviour |  | `test/cake_web/titles_property_test.exs:32` | always shows something that can be seen |  |
| SPEC-3051 | current | behaviour |  | `test/cake_web/titles_property_test.exs:40` | is Untitled for a title of invisible characters and spaces alone |  |
| SPEC-3052 | current | behaviour |  | `test/cake_web/titles_property_test.exs:48` | differs from display/1 only in how a page is written |  |
| SPEC-3053 | current | behaviour |  | `test/cake_web/titles_test.exs:16` | leaves an ordinary title as it is |  |
| SPEC-3054 | current | behaviour |  | `test/cake_web/titles_test.exs:20` | removes control characters and the replacement character |  |
| SPEC-3055 | current | behaviour |  | `test/cake_web/titles_test.exs:24` | drops Word's prefix, at the start only |  |
| SPEC-3056 | current | behaviour |  | `test/cake_web/titles_test.exs:31` | leaves a title that mentions a page as it is |  |
| SPEC-3057 | current | behaviour | V | `test/cake_web/titles_test.exs:35` | trims the ends |  |
| SPEC-3058 | current | behaviour |  | `test/cake_web/titles_test.exs:41` | calls a missing title Untitled, and one with nothing left in it too |  |
| SPEC-3059 | current | behaviour |  | `test/cake_web/titles_test.exs:51` | calls a title of invisible characters Untitled |  |
| SPEC-3060 | current | behaviour |  | `test/cake_web/titles_test.exs:59` | removes DEL and the C1 control characters, as the other control characters |  |
| SPEC-3061 | current | behaviour |  | `test/cake_web/titles_test.exs:65` | leaves invisible characters inside a title that has something to show |  |
| SPEC-3062 | current | behaviour |  | `test/cake_web/titles_test.exs:77` | spells out the page |  |
| SPEC-3063 | current | behaviour |  | `test/cake_web/titles_test.exs:81` | cleans the label as display/1 cleans a title |  |
| SPEC-3064 | current | behaviour |  | `test/cake_web/titles_test.exs:86` | is display/1 for a label with no page, a missing one and an emptied one |  |
| SPEC-3065 | current | behaviour |  | `test/cake_web/user_auth_test.exs:54` | stores the user token in the session |  |
| SPEC-3066 | current | behaviour |  | `test/cake_web/user_auth_test.exs:62` | clears everything previously stored in the session |  |
| SPEC-3067 | current | behaviour |  | `test/cake_web/user_auth_test.exs:69` | redirects to the configured path |  |
| SPEC-3068 | current | behaviour |  | `test/cake_web/user_auth_test.exs:76` | writes a cookie if remember_me is configured |  |
| SPEC-3069 | current | behaviour |  | `test/cake_web/user_auth_test.exs:89` | stores nothing for a user who no longer exists, and says so |  |
| SPEC-3070 | current | behaviour |  | `test/cake_web/user_auth_test.exs:98` | erases session and cookies |  |
| SPEC-3071 | current | behaviour |  | `test/cake_web/user_auth_test.exs:115` | broadcasts to the given live_socket_id |  |
| SPEC-3072 | current | behaviour |  | `test/cake_web/user_auth_test.exs:126` | works even if user is already logged out |  |
| SPEC-3073 | current | behaviour |  | `test/cake_web/user_auth_test.exs:135` | authenticates user from session |  |
| SPEC-3074 | current | behaviour |  | `test/cake_web/user_auth_test.exs:141` | authenticates user from cookies |  |
| SPEC-3075 | current | behaviour |  | `test/cake_web/user_auth_test.exs:160` | does not authenticate if data is missing |  |
| SPEC-3076 | current | behaviour |  | `test/cake_web/user_auth_test.exs:171` | mounts and is sent away once, with two of UserAuth's hooks stacked |  |
| SPEC-3077 | current | behaviour |  | `test/cake_web/user_auth_test.exs:188` | is told that its session has ended, on a page that needs no log-in |  |
| SPEC-3078 | current | behaviour |  | `test/cake_web/user_auth_test.exs:202` | assigns current_user based on a valid user_token |  |
| SPEC-3079 | current | behaviour |  | `test/cake_web/user_auth_test.exs:212` | assigns nil to current_user assign if there isn't a valid user_token |  |
| SPEC-3080 | current | behaviour |  | `test/cake_web/user_auth_test.exs:222` | assigns nil to current_user assign if there isn't a user_token |  |
| SPEC-3081 | current | behaviour |  | `test/cake_web/user_auth_test.exs:233` | authenticates current_user based on a valid user_token |  |
| SPEC-3082 | current | behaviour |  | `test/cake_web/user_auth_test.exs:243` | redirects to login page if there isn't a valid user_token |  |
| SPEC-3083 | current | behaviour |  | `test/cake_web/user_auth_test.exs:256` | redirects to login page if there isn't a user_token |  |
| SPEC-3084 | current | behaviour |  | `test/cake_web/user_auth_test.exs:270` | redirects if there is an authenticated  user  |  |
| SPEC-3085 | current | behaviour |  | `test/cake_web/user_auth_test.exs:283` | doesn't redirect if there is no authenticated user |  |
| SPEC-3086 | current | behaviour |  | `test/cake_web/user_auth_test.exs:297` | redirects if user is authenticated |  |
| SPEC-3087 | current | behaviour |  | `test/cake_web/user_auth_test.exs:303` | does not redirect if user is not authenticated |  |
| SPEC-3088 | current | behaviour |  | `test/cake_web/user_auth_test.exs:311` | redirects if user is not authenticated |  |
| SPEC-3089 | current | behaviour |  | `test/cake_web/user_auth_test.exs:321` | stores the path to redirect to on GET |  |
| SPEC-3090 | current | behaviour |  | `test/cake_web/user_auth_test.exs:347` | does not redirect if user is authenticated |  |
| SPEC-3091 | current | behaviour |  | `test/cake_web/user_auth_test.exs:366` | lets an admin through, with current_user assigned |  |
| SPEC-3092 | current | behaviour |  | `test/cake_web/user_auth_test.exs:375` | sends a member to the home page with a not-authorized flash |  |
| SPEC-3093 | current | behaviour |  | `test/cake_web/user_auth_test.exs:387` | sends a visitor with no user_token to the log-in page |  |
| SPEC-3094 | current | behaviour |  | `test/cake_web/user_auth_test.exs:398` | sends a visitor with an invalid user_token to the log-in page |  |
| SPEC-3095 | current | behaviour |  | `test/cake_web/user_auth_test.exs:407` | reads the role when it mounts: a demoted admin is turned away |  |
| SPEC-3096 | current | behaviour |  | `test/cake_web/user_auth_test.exs:424` | does not redirect an admin |  |
| SPEC-3097 | current | behaviour |  | `test/cake_web/user_auth_test.exs:431` | sends a member to the home page with a not-authorized flash |  |
| SPEC-3098 | current | behaviour |  | `test/cake_web/user_auth_test.exs:443` | sends a visitor who is not logged in to the log-in page |  |
| SPEC-3099 | current | behaviour |  | `test/cake_web/user_auth_test.exs:453` | stores the path a visitor who is not logged in asked for, on GET |  |
| SPEC-3100 | current | behaviour |  | `test/cake_web/user_auth_test.exs:464` | does not store the path a member asked for |  |
| SPEC-3101 | current | behaviour |  | `test/mix/tasks/cake.nif.check_test.exs:40` | hands the file's bytes to the extractor and summarizes the extraction |  |
| SPEC-3102 | current | behaviour |  | `test/mix/tasks/cake.nif.check_test.exs:58` | counts pages as extracted plus skipped, so a skipped page still counts |  |
| SPEC-3103 | current | behaviour |  | `test/mix/tasks/cake.nif.check_test.exs:65` | a missing title stays nil |  |
| SPEC-3104 | current | behaviour |  | `test/mix/tasks/cake.nif.check_test.exs:72` | an unreadable path is an error and the extractor is never called |  |
| SPEC-3105 | current | behaviour |  | `test/mix/tasks/cake.nif.check_test.exs:82` | an extractor error is reported with its reason |  |
| SPEC-3106 | current | behaviour |  | `test/mix/tasks/cake.nif.check_test.exs:93` | renders the summary on one line, numbers and title included |  |
| SPEC-3107 | current | behaviour |  | `test/mix/tasks/cake.nif.check_test.exs:108` | says so when there is no title |  |
| SPEC-3108 | current | behaviour |  | `test/mix/tasks/cake.nif.check_test.exs:117` | rejects anything but exactly one path, before touching the project |  |
| SPEC-3109 | current | behaviour |  | `test/mix/tasks/cake.nif.check_test.exs:129` | extracts the happy-path fixture |  |
| SPEC-3110 | current | behaviour |  | `test/mix/tasks/cake.nif.check_test.exs:136` | reports the truncated fixture as an error, not a crash |  |
| SPEC-3111 | retired | behaviour |  | `test/mix/tasks/precommit_test.exs:16` | runs compile, format and credo in the dev env, then the non-integration suite in the test env | 2026-12-08: test renamed when the chain gained `cake.trace`; see SPEC-3123 |
| SPEC-3112 | current | behaviour |  | `test/mix/tasks/precommit_test.exs:28` | runs every step in order with its env and returns :ok when all exit 0 |  |
| SPEC-3113 | current | behaviour |  | `test/mix/tasks/precommit_test.exs:37` | announces each step as the exact command line it runs |  |
| SPEC-3114 | current | behaviour |  | `test/mix/tasks/precommit_test.exs:48` | stops at the first failing step and returns it with its exit status |  |
| SPEC-3115 | current | behaviour |  | `test/mix/tasks/precommit_test.exs:63` | an empty step list is a no-op |  |
| SPEC-3116 | current | behaviour |  | `test/mix/tasks/precommit_test.exs:70` | raises a Mix.Error naming the failing step |  |
| SPEC-3120 | current | behaviour |  | `test/cake/parsed_document_test.exs:18` | ParsedDocument.changeset/2 without text returns an error changeset |  |
| SPEC-3123 | current | behaviour |  | `test/mix/tasks/precommit_test.exs:16` | runs compile, format, credo and the spec trace check in the dev env, then the non-integration suite in the test env | test name; added 2026-12-08, replaces SPEC-3111 |
| SPEC-3131 | current | behaviour |  | `test/mix/tasks/cake.trace_test.exs:18` | reads each row's ID and status and skips every other line | test name; added 2026-12-08 |
| SPEC-3132 | current | behaviour |  | `test/mix/tasks/cake.trace_test.exs:36` | rejects an ID that appears in two rows | test name; added 2026-12-08 |
| SPEC-3133 | current | behaviour |  | `test/mix/tasks/cake.trace_test.exs:45` | rejects a status other than current, planned, retired and rejected | test name; added 2026-12-08 |
| SPEC-3134 | current | behaviour |  | `test/mix/tasks/cake.trace_test.exs:50` | parses the repository's own register, where SPEC-1327 is rejected | test name; added 2026-12-08 |
| SPEC-3135 | current | behaviour |  | `test/mix/tasks/cake.trace_test.exs:58` | traces the module and every function written in source with a current or planned ID | test name; added 2026-12-08 |
| SPEC-3136 | current | behaviour |  | `test/mix/tasks/cake.trace_test.exs:68` | exempts a framework callback, a generated function and an item marked as scaffolding or needing spec | test name; added 2026-12-08 |
| SPEC-3137 | current | behaviour |  | `test/mix/tasks/cake.trace_test.exs:78` | fails nothing | test name; added 2026-12-08 |
| SPEC-3138 | current | behaviour |  | `test/mix/tasks/cake.trace_test.exs:82` | exempts a protocol implementation that @derive generated | test name; added 2026-12-08 |
| SPEC-3139 | current | behaviour |  | `test/mix/tasks/cake.trace_test.exs:90` | fails a module with no module trace | test name; added 2026-12-08 |
| SPEC-3140 | current | behaviour |  | `test/mix/tasks/cake.trace_test.exs:94` | fails a function with no trace, or an empty one | test name; added 2026-12-08 |
| SPEC-3141 | current | behaviour |  | `test/mix/tasks/cake.trace_test.exs:101` | fails an ID the register does not have, and a retired or rejected one | test name; added 2026-12-08 |
| SPEC-3142 | current | behaviour |  | `test/mix/tasks/cake.trace_test.exs:111` | fails a trace that is not a list of IDs, and an exemption outside the approved ones | test name; added 2026-12-08 |
| SPEC-3143 | current | behaviour |  | `test/mix/tasks/cake.trace_test.exs:118` | checks the IDs an exempt item names | test name; added 2026-12-08 |
| SPEC-3144 | current | behaviour |  | `test/mix/tasks/cake.trace_test.exs:123` | does not exempt the callback of a behaviour defined in Cake itself | test name; added 2026-12-08 |
| SPEC-3145 | current | behaviour |  | `test/mix/tasks/cake.trace_test.exs:127` | fails a hand-written protocol implementation with no module trace, and exempts its callback | test name; added 2026-12-08 |
| SPEC-3146 | current | behaviour |  | `test/mix/tasks/cake.trace_test.exs:137` | counts modules and functions as traced, exempt or failing | test name; added 2026-12-08 |
| SPEC-3147 | current | behaviour |  | `test/mix/tasks/cake.trace_test.exs:148` | prints one table row per failure and the counts | test name; added 2026-12-08 |
| SPEC-3148 | current | behaviour |  | `test/mix/tasks/cake.trace_test.exs:159` | prints only the counts when nothing fails | test name; added 2026-12-08 |
| SPEC-3149 | current | behaviour |  | `test/mix/tasks/cake.trace_property_test.exs:33` | a register of unique IDs renders and parses back to the same ID-to-status map | property name; added 2026-12-08 |
| SPEC-3150 | current | behaviour |  | `test/mix/tasks/cake.trace_property_test.exs:39` | a register that repeats any ID is refused, naming the repeated ID | property name; added 2026-12-08 |
| SPEC-3154 | retired | behaviour |  | `test/mix/tasks/cake.trace_test.exs:176` | passes a quote on its cited line, and one spread across its cited range | 2026-12-09: test renamed when the quote check stopped reading line numbers; see SPEC-3182 |
| SPEC-3155 | current | behaviour |  | `test/mix/tasks/cake.trace_test.exs:189` | ignores differences in whitespace and reads an escaped pipe in a quote as a pipe | test name; added 2026-12-08 |
| SPEC-3156 | retired | behaviour |  | `test/mix/tasks/cake.trace_test.exs:198` | fails a quote that is no longer on its cited line | 2026-12-09: test renamed when the quote check stopped reading line numbers; see SPEC-3184 |
| SPEC-3157 | retired | behaviour |  | `test/mix/tasks/cake.trace_test.exs:206` | fails a source that does not exist, and a line past the end of its file | 2026-12-09: test renamed when the quote check stopped reading line numbers; see SPEC-3185 |
| SPEC-3158 | retired | behaviour |  | `test/mix/tasks/cake.trace_test.exs:222` | fails a row with no `path:line` source | 2026-12-09: test renamed when the quote check stopped reading line numbers; see SPEC-3186 |
| SPEC-3159 | current | behaviour |  | `test/mix/tasks/cake.trace_test.exs:228` | skips retired and rejected fragments, whose sources no longer say it | test name; added 2026-12-08 |
| SPEC-3160 | current | behaviour |  | `test/mix/tasks/cake.trace_test.exs:237` | does not check a PDF source, and lists it as unchecked | test name; added 2026-12-08 |
| SPEC-3161 | current | behaviour |  | `test/mix/tasks/cake.trace_test.exs:245` | prints one row per failing fragment and the counts | test name; added 2026-12-08 |
| SPEC-3162 | current | behaviour |  | `test/mix/tasks/cake.trace_test.exs:260` | prints only the counts when every quote is found | test name; added 2026-12-08 |
| SPEC-3163 | retired | behaviour |  | `test/mix/tasks/cake.trace_property_test.exs:59` | any run of words cut from a cited line passes, however its spaces are laid out | 2026-12-09: property renamed when the quote check stopped reading line numbers; see SPEC-3187 |
| SPEC-3164 | retired | behaviour |  | `test/mix/tasks/cake.trace_property_test.exs:82` | a quote that is on no line of the source fails at whichever line it cites | 2026-12-09: property renamed when the quote check stopped reading line numbers; see SPEC-3188 |
| SPEC-3167 | retired | behaviour |  | `test/mix/tasks/cake.trace_test.exs:271` | moves a fragment whose quote is now on exactly one other line, and changes nothing else in its row | 2026-12-09: `mix cake.trace --reanchor` removed: the quote check no longer reads line numbers, so nothing needs moving |
| SPEC-3168 | retired | behaviour |  | `test/mix/tasks/cake.trace_test.exs:281` | moves a cited range to the one range of the same length that holds the quote | 2026-12-09: `mix cake.trace --reanchor` removed: the quote check no longer reads line numbers, so nothing needs moving |
| SPEC-3169 | retired | behaviour |  | `test/mix/tasks/cake.trace_test.exs:291` | leaves a fragment whose quote is on several lines, or on none, and says why | 2026-12-09: `mix cake.trace --reanchor` removed: the quote check no longer reads line numbers, so nothing needs moving |
| SPEC-3170 | retired | behaviour |  | `test/mix/tasks/cake.trace_test.exs:313` | leaves passing, retired, rejected and PDF fragments, and every other line, as they are | 2026-12-09: `mix cake.trace --reanchor` removed: the quote check no longer reads line numbers, so nothing needs moving |
| SPEC-3171 | retired | behaviour |  | `test/mix/tasks/cake.trace_test.exs:333` | prints each move and each fragment it could not move | 2026-12-09: `mix cake.trace --reanchor` removed: the quote check no longer reads line numbers, so nothing needs moving |
| SPEC-3172 | retired | behaviour |  | `test/mix/tasks/cake.trace_property_test.exs:99` | a register whose quotes each sit on one line of the source passes check_quotes once reanchored, however wrong its line numbers were | 2026-12-09: `mix cake.trace --reanchor` removed: the quote check no longer reads line numbers, so nothing needs moving |
| SPEC-3173 | current | behaviour |  | `test/mix/tasks/cake.trace_run_test.exs:45` | returns :ok and prints the counts when every module and quote passes | test name; added 2026-12-08 |
| SPEC-3174 | current | behaviour |  | `test/mix/tasks/cake.trace_run_test.exs:50` | raises Mix.Error, after printing the failures, when a module fails | test name; added 2026-12-08 |
| SPEC-3175 | retired | behaviour |  | `test/mix/tasks/cake.trace_run_test.exs:55` | raises Mix.Error when a quote is no longer on its cited line | 2026-12-09: test renamed when the quote check stopped reading line numbers; see SPEC-3189 |
| SPEC-3176 | retired | behaviour |  | `test/mix/tasks/cake.trace_run_test.exs:60` | with reanchor: true, rewrites the register before checking it | 2026-12-09: `mix cake.trace --reanchor` removed: the quote check no longer reads line numbers, so nothing needs moving |
| SPEC-3177 | current | behaviour |  | `test/mix/tasks/cake.trace_run_test.exs:68` | raises Mix.Error for a register that repeats an ID | test name; added 2026-12-08 |
| SPEC-3182 | current | behaviour |  | `test/mix/tasks/cake.trace_test.exs:176` | passes a quote that is anywhere in its file, whatever line it cites, and one that runs across lines | test name; added 2026-12-09, replaces SPEC-3154 |
| SPEC-3183 | current | behaviour |  | `test/mix/tasks/cake.trace_test.exs:189` | accepts a source cell that names a file and no line | test name; added 2026-12-09 |
| SPEC-3184 | current | behaviour |  | `test/mix/tasks/cake.trace_test.exs:205` | fails a quote that is nowhere in its file | test name; added 2026-12-09, replaces SPEC-3156 |
| SPEC-3185 | current | behaviour |  | `test/mix/tasks/cake.trace_test.exs:213` | fails a source that does not exist | test name; added 2026-12-09, replaces SPEC-3157 |
| SPEC-3186 | current | behaviour |  | `test/mix/tasks/cake.trace_test.exs:220` | fails a row whose source is not a file in backquotes | test name; added 2026-12-09, replaces SPEC-3158 |
| SPEC-3187 | current | behaviour |  | `test/mix/tasks/cake.trace_property_test.exs:59` | any run of words cut from a line of the source passes, whichever line it cites, however its spaces are laid out | property name; added 2026-12-09, replaces SPEC-3163 |
| SPEC-3188 | current | behaviour |  | `test/mix/tasks/cake.trace_property_test.exs:83` | a quote that is nowhere in the source fails, whichever line it cites | property name; added 2026-12-09, replaces SPEC-3164 |
| SPEC-3189 | current | behaviour |  | `test/mix/tasks/cake.trace_run_test.exs:58` | raises Mix.Error when a quote is no longer in its file | test name; added 2026-12-09, replaces SPEC-3175 |
| SPEC-3190 | current | behaviour |  | `test/mix/tasks/cake.trace_test.exs:50` | rejects a blank status, and one with punctuation, rather than skipping the row | test name; added 2026-12-09 |
| SPEC-3191 | current | behaviour |  | `test/mix/tasks/cake.trace_test.exs:234` | fails a row too short to have a source and a quote, rather than crashing | test name; added 2026-12-09 |
| SPEC-3192 | current | behaviour |  | `test/mix/tasks/cake.trace_test.exs:242` | fails an empty quote, and one of only whitespace, which every file would contain | test name; added 2026-12-09 |
| SPEC-3193 | current | behaviour |  | `test/mix/tasks/cake.trace_run_test.exs:81` | keeps a module whose source is under the directory even when it was compiled without docs, so check/2 can fail it | test name; added 2026-12-09 |
| SPEC-3194 | current | behaviour |  | `test/mix/tasks/cake.trace_test.exs:137` | treats a function a protocol declares as written in source, though Elixir marks it generated | test name; added 2026-12-09 |
| SPEC-3195 | current | behaviour |  | `test/mix/tasks/cake.trace_test.exs:145` | fails an operator, and a function defined with call syntax, written in source with no trace | test name; added 2026-12-09 |
| SPEC-3196 | current | behaviour |  | `test/mix/tasks/cake.trace_test.exs:152` | fails an exemption outside the approved ones on a framework callback too | test name; added 2026-12-09 |
| SPEC-3201 | current | behaviour |  | `test/cake_web/live/user_settings_live_test.exs:241` | sends the user's other open pages away, and not its own | test name; added 2026-12-20 |
