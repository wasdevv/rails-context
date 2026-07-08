# rails-context

Context engineering for Rails apps in [Claude Code](https://claude.com/claude-code). Instead of letting the agent read `db/schema.rb`, several models and `config/routes.rb` whole (thousands of diluted tokens), `/rails-context:ctx Deal User` injects a compact, curated dossier — columns, indexes, foreign keys, associations, validations and routes for exactly the models you named, plus file pointers to go deeper.

Part of a trilogy: [lean-output](https://github.com/wasdevv/lean-output) compresses *output*, **rails-context** curates *input*, [rails-guard](https://github.com/wasdevv/rails-guard) protects *effects*.

## Install

```
/plugin marketplace add wasdevv/rails-context
/plugin install rails-context@rails-context
```

## Usage

```
/rails-context:ctx Deal User      # dossier for specific models
/rails-context:ctx                # app overview: tables, top-level routes
```

The skill is also model-invocable: when you ask a schema question, the agent can call it on its own instead of reading files.

Standalone CLI (no Claude Code needed):

```
cd your-rails-app && ruby path/to/rails-context/bin/ctx Deal
```

## What a dossier looks like

```
# PipelineHq — Rails 8.1 · gems: pg, puma, turbo-rails, bcrypt, ...

## Deal (deals)
  account_id:bigint! →accounts (idx)
  amount_cents:integer
  status:string (idx)
  title:string[160]
  workspace_id:bigint! →workspaces
  timestamps
  indexes: [workspace_id+created_at], [workspace_id+stage_id]
  belongs_to: workspace, account, contact, stage
  has_many: activities (dependent: destroy), domain_events (as: subject, dependent: nullify)
  routes:
    resources :deals
  source: app/models/deal.rb (11 lines) · db/schema.rb
```

Notation: `!` = `null: false` · `[160]` = limit · `[]` = array · `=0` = default · `→table` = foreign key · `(idx)`/`(uniq)` = single-column index · `[a+b]` = composite index · `timestamps` = the usual `created_at`/`updated_at` pair.

## Benchmark

Measured with `bin/bench` on a real Rails 8.1 app (dossier vs. the raw files an agent would read: `db/schema.rb` + `config/routes.rb` + the model files). Zero-loss check: every column and association of the requested models must appear in the dossier.

| scenario | raw bytes | dossier bytes | reduction | zero loss |
|---|---|---|---|---|
| `ctx Deal` (real app) | 13,843 | 743 | **-94.6%** | ✓ |
| `ctx Deal User Stage` (real app) | 16,346 | 2,343 | **-85.7%** | ✓ |
| `ctx Deal` (test fixture, 4-table schema) | 5,467 | 644 | **-88.2%** | ✓ |

The ≥90% target applies to the canonical single-model case; asking for more models legitimately grows the dossier. Output is capped at 4 KB with an honest truncation notice.

## How it works

Pure textual parsing — Ruby stdlib only, never boots Rails, answers in milliseconds:

- `db/schema.rb`: line-by-line state machine (`create_table` … `end`, `t.index`, `add_foreign_key`). Rails version comes from the `ActiveRecord::Schema[x.y]` header.
- `app/models/*.rb`: line-oriented parsing with continuation-line joining (declarations split across lines are handled). Extracts associations with relevant options (`dependent:`, `through:`, `as:`, `class_name:`, `foreign_key:`), `validates`, `scope`, `enum`, `has_secure_password`, included concerns.
- `config/routes.rb`: filters lines mentioning the resource, preserving ancestor `namespace`/block headers so nesting stays readable.

## Fail-safe by design

- Not a Rails project → one line, exit 0.
- No `db/schema.rb` (`structure.sql` projects) → degrades to models + routes and says so.
- Unknown model → suggests what exists, never breaks.
- Any exception → one-line message, exit 0. The skill never breaks your session.
- Debug: set `RAILS_CONTEXT_DEBUG=/path/to/log` to capture backtraces.

## Honest limits

Textual parsing covers idiomatic Rails. Metaprogrammed declarations (`%w[a b].each { |n| has_many n }`), DSLs that build associations dynamically, and business logic in methods are out of scope — that's what the `source:` pointers are for: the agent reads the pointed file only when it actually needs more.

---

## PT-BR

Plugin de engenharia de contexto para apps Rails no Claude Code. Em vez de deixar o agente ler `db/schema.rb` inteiro, vários models e `config/routes.rb` (milhares de tokens de sinal diluído), `/rails-context:ctx Deal User` injeta um dossiê curado: colunas, índices, FKs, associações, validações e rotas só dos models pedidos, com ponteiros de arquivo para aprofundar.

- **Instalação:** `/plugin marketplace add wasdevv/rails-context` e `/plugin install rails-context@rails-context`.
- **Uso:** `/rails-context:ctx Deal User` (dossiê) ou sem argumentos (overview do app). O agente também pode invocar a skill sozinho ao receber perguntas de schema.
- **Benchmark (app real):** `ctx Deal` = **-94,6%** de bytes vs. os arquivos crus, com checagem de perda zero (toda coluna e associação presente no dossiê). Saída limitada a 4 KB com aviso honesto de truncamento.
- **Como funciona:** parse 100% textual (stdlib, nunca boota o Rails, resposta em milissegundos).
- **Fail-safe:** fora de projeto Rails, model inexistente ou qualquer exceção → mensagem de 1 linha e exit 0; a skill nunca quebra a sessão.
- **Limite honesto:** metaprogramação (`%w[].each { ... }`) fica de fora do parse — os ponteiros `source:` cobrem o gap.

Trilogia: [lean-output](https://github.com/wasdevv/lean-output) comprime *saída* · **rails-context** seleciona *entrada* · [rails-guard](https://github.com/wasdevv/rails-guard) protege *efeitos*.

## License

MIT
