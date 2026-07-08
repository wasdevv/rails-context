---
description: Inject a compact, curated digest of the current Rails app (columns, associations, validations, routes) for the models you name — instead of reading db/schema.rb and models whole. Use before answering questions about the data model.
allowed-tools: Bash
---

## Rails app dossier

!`ruby ${CLAUDE_PLUGIN_ROOT}/bin/ctx $ARGUMENTS`

---

Use the dossier above as your primary source about this app's data model:

- Column notation: `name:type[limit]!` (`!` = null: false), `=x` = default, `→table` = foreign key, `(idx)`/`(uniq)` = single-column index, `[a+b]` = composite index.
- `timestamps` means the standard `created_at`/`updated_at` pair exists.
- Answer schema/association/route questions **from the dossier** — do not re-read `db/schema.rb` or `config/routes.rb` for information already shown here.
- If you need details beyond the dossier (callbacks, methods, metaprogrammed declarations), follow the `source:` pointers and read only those files.
- If the dossier says a model was not found, use the suggested names or run `/rails-context:ctx` with no arguments for an overview.
