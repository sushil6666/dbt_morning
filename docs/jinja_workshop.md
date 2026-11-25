# Runnable dbt Jinja and macro workshop — Snowflake / dbt v2 Stable

## Start here

This lab uses synthetic theme-park tickets and requires a working Snowflake development connection plus the project's installed dependencies. It adds no package dependency. All four workshop relations land in `target.database.target.schema`; use a development target with CREATE TABLE / CREATE VIEW privileges. Existing project-level hooks still run and may require additional privileges. Nothing here changes those hooks or the existing business models.

Run commands in the dbt Studio command bar; no terminal is required. Each command below is a separate invocation.

```bash
dbt parse --no-partial-parse
dbt build --select +jw_mart_daily_revenue+ jw_macro_edge_cases --no-defer
dbt show --inline "select * from {{ ref('jw_mart_daily_revenue') }} order by visit_date" --no-defer --limit 10
dbt run-operation jw_inspect_mart --no-defer
```

The build selector includes the seed, all three models, attached data tests, the exact-output test, and the standalone macro test. The seed dependency is explicit because `source()` by itself does not tell dbt to build a seed. Keep `--no-defer` for this lab so all inputs are development relations. This is a fixture demonstration, not a production analytics answer.

Expected mart, with default labels USD / workshop:

| Visit date | Paid ticket lines | Admissions | Gross | Discount | Net | Online | Gate | Partner | Revenue/admission |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| 2025-10-01 | 3 | 6 | 230 | 10 | 220 | 90 | 40 | 90 | 36.666667 |
| 2025-10-02 | 3 | 4 | 130 | 35 | 95 | 45 | 50 | 0 | 23.75 |

Seven raw lines become six paid lines and two daily rows. T004 is cancelled; T007 is fully discounted and still counts toward admissions. Total net revenue is 315.

## Files and lesson map

| Topic | Open these files |
|---|---|
| Lifecycle, statements, conditionals, `this`, `target` | `models/jinja_workshop/jw_stg_tickets.sql` |
| Loops and generated expressions | `models/jinja_workshop/jw_int_ticket_revenue.sql` |
| Governed column generation, `ref`, `var`, `env_var` | `models/jinja_workshop/jw_mart_daily_revenue.sql` |
| `source`, seed wiring, model/column docs and key tests | `models/jinja_workshop/schema.yml` |
| Pure SQL-expression macros and native list return | `macros/jinja_workshop/primitives.sql` |
| Generated staging and conditional aggregates | `macros/jinja_workshop/generators.sql` |
| Guarded warehouse query and logging | `macros/jinja_workshop/inspect.sql` |
| Public macro API documentation | `macros/jinja_workshop/properties.yml` |
| Macro regression harness / exact mart output | `tests/jw_macro_edge_cases.sql`, `tests/jw_expected_revenue.sql` |
| Synthetic input contract | `seeds/jinja_workshop_tickets.csv` |

## 1. Lifecycle: parse, render, materialize, execute SQL

1. **Parse / graph discovery:** dbt reads project resources and discovers `ref()`, `source()`, and configs. In the parsing context, `execute` is false. Do not read query results or depend on a warehouse lookup here. Partial parsing can skip unchanged files, so logs are not a reliable counter of model executions.
2. **Node compilation / Jinja rendering:** dbt resolves relations and renders loops, macros, expressions, and branches into SQL. In execution-capable contexts `execute` can be true, including `dbt compile`. A `run_query()` inside a model or macro can therefore hit Snowflake during compilation. `execute` does not mean “this model is being built.” Keep ordinary model-generating macros pure whenever possible.
3. **Materialization:** `dbt build` uses the materialization to create/replace relations, execute hooks, and run selected tests. A view stores SQL; a table stores query results. Ephemeral models inline into consumers and have no standalone relation.
4. **Warehouse SQL evaluation:** Snowflake evaluates the emitted SQL against rows. A Jinja `if` chooses SQL text once per rendering; SQL `case` makes decisions per row. `dbt compile` does not materialize the model or prove runtime correctness. v2 Stable can catch additional SQL issues statically; a build remains the end-to-end check.

For `jw_channel_revenue`, Jinja loops over three channel names to emit three `sum(case...)` expressions. Snowflake subsequently scans rows and computes those sums. Jinja never loops over each ticket row.

`jw_inspect_mart` demonstrates `execute` plus guarding `run_query()` results. It is deliberately an explicit, read-only operation, so compiling normal models does not invoke this query. A result-less statement may return `none`; do not blindly access `.columns` or `.rows`.

## 2. Expressions, statements, loops, conditionals

Read the executable examples rather than copying disconnected snippets:

- **Expression `{{ ... }}`:** prints a relation or SQL fragment. The mart emits the result of `jw_safe_divide(...)`.
- **Statement `{% ... %}`:** controls rendering without printing a value. The intermediate model uses `set` and `for` over reviewed `(expression, alias)` pairs.
- **Conditional:** staging uses `if execute and debug_enabled`, then checks `target.name` before logging. The SQL column contract is identical across environments.
- **Comma management:** `if not loop.last` puts commas between generated items; the mart supplies the comma after its generated channel block.
- **Side effects `{% do ... %}`:** calls `log`, `return`, or compiler exceptions without accidentally printing their return values.
- **Comment `{# ... #}`:** prevents Jinja from evaluating its contents. SQL comments do not disable Jinja.
- **String concatenation:** `~` joins strings for logging. Quotes around `'net_revenue'` pass an SQL-expression string to a macro; they do not create a literal in Snowflake unless the macro emits SQL quotes.
- **Whitespace control:** use `{%-` / `-%}` sparingly and inspect compiled output. Over-trimming can merge SQL tokens.

## 3. dbt context: know what each object means

| Context | Role | Working usage in this lab / caveat |
|---|---|---|
| `ref('name')` | Relation plus DAG dependency for a dbt model, seed, or snapshot | Intermediate reads staging; mart reads intermediate. Let dbt resolve schemas and quoting. |
| `source('name', 'table')` | Relation for declared externally loaded data | Staging reads `jinja_workshop.tickets`. This lab uses a seeded source fixture; the `depends_on` SQL comment adds a separate seed `ref`. |
| `this` | Relation being built for the current model | Staging logs its destination. It does not fetch rows and need not exist yet. In incremental models, query it only behind appropriate `is_incremental()` logic. |
| `target` | Active connection/target metadata | Source YAML uses `target.database` / `target.schema`; staging branches logging using `target.name`. Custom naming macros determine final schemas. Never log credentials. |
| `var('name', default)` | Project/command parameter, not a SQL bind parameter | `jw_currency` labels output; `jw_debug` is explicitly converted with `as_bool`. Vars are not SQL-safe by themselves. |
| `env_var('NAME', default)` | Environment configuration; values are strings | `DBT_JW_DEPLOYMENT` labels output. dbt platform variable names are uppercase and begin with `DBT_`. |

Try alternate non-sensitive labels and enable lifecycle logging:

```bash
dbt build --select +jw_mart_daily_revenue+ jw_macro_edge_cases --no-defer --vars '{"jw_currency":"GBP","jw_debug":true}'
```

`jw_currency` changes only a label; it does not convert money. Restore the default with the initial build command. For the env-var example, set `DBT_JW_DEPLOYMENT` in dbt platform's environment-variable settings and rebuild. The default works without setup. Model SQL, compiled SQL, artifacts, and logs can expose substituted values. Never put secrets there; `DBT_ENV_SECRET_*` variables are restricted to supported credential/package contexts.

`jw_sql_literal()` escapes string values, while `jw_channel_revenue()` validates alias-generating inputs against a closed allowlist. For truly dynamic identifiers, use validated names and `adapter.quote()` with careful Snowflake case handling. These are different problems. SQL-expression arguments in this library are trusted repository code, never untrusted user text.

## 4. Reusable macros: narrow, deterministic contracts

The public `jw_` prefix avoids collisions. Three modules separate concerns:

- `primitives.sql`: normalization, literal rendering, safe division, native list contract. No database I/O.
- `generators.sql`: compose SQL expressions and stable projection lists. No database I/O.
- `inspect.sql`: explicitly requested operational database access, kept out of model rendering.

`jw_normalize_text` is reused for channel/status and tested for whitespace and mixed case. `jw_safe_divide` is reused in the mart and tested for fractional, zero, and null denominators. It deliberately returns SQL null on division by zero instead of inventing a numeric business value. `jw_channels` uses `return()` to produce a native Jinja list, not a string that resembles a list.

`jw_channel_revenue` has a defaulted channel expression and optional nonempty unique channel subset. It rejects unsupported alias values. Its stable default schema is online/gate/partner. Querying distinct channels from current data during compilation would make the mart schema unstable and could drop a column on a quiet day.

## 5. Maintainability, testability, onboarding

Read `properties.yml` first for macro inputs, output semantics, and trust boundaries, then open the tiny SQL implementation and tests. Keep the public API small. Keep business policy such as “paid tickets only” in the visible intermediate model; avoid hiding every business rule inside a giant generic macro.

Testing layers:

1. Parse YAML and graph wiring.
2. `jw_macro_edge_cases`: warehouse-executed SQL harness over literal inputs; six assertions cover fractional division, zero/null denominators, normalization, blanks, and apostrophe escaping. This is a singular data test, not dbt's model `unit_tests` feature.
3. Generic tests: primary-key uniqueness/not-null, allowed channel/status values, required inputs, and a paid-ticket-to-staging relationship.
4. `jw_expected_revenue`: full-outer-join fixture assertion catches missing/extra days, wrong totals, cancellation errors, channel allocation errors, incorrect ratios, and label substitutions.
5. Build and preview all three layers. In CI run the same scoped build on an isolated target schema. When changing a macro, include every consumer, not only its defining file.

Review input validation, null semantics, rounding, output types, column order, and compiled SQL in code review. When an API or generated schema must change, coordinate consumers and version/deprecate deliberately. Once shared across projects, move the library into a versioned dbt package with release notes and a compatibility matrix; don't duplicate it into each repository. Add adapter dispatch when there is a real second-adapter implementation to support. This lab intentionally targets Snowflake.

## 6. Dynamic SQL by layer

- **Staging:** a closed mapping generates explicit casts and aliases for seven input columns. No `select *` contract drift. Input rows remain intact, including cancellation.
- **Intermediate:** a short loop emits gross, discount, and net expressions after retaining the full seven-column staging contract. This layer owns the paid-only policy and line-level decimal rounding.
- **Mart:** a macro emits stable conditional sums for the three governed channels, followed by safe per-admission revenue. The grain is exactly one row per date with paid tickets.

Prefer explicit SQL for one-off logic. Use metadata-driven projections where a reviewed contract actually reduces repetitive errors; never turn every SELECT into a hard-to-debug configuration language.

## 7. Debug the generated SQL

```bash
dbt compile --select jw_stg_tickets jw_int_ticket_revenue jw_mart_daily_revenue --no-partial-parse --no-defer --vars '{"jw_debug":true}'
```

In Studio inspect the compiled SQL view. Where generated artifacts are exposed, open:

```text
target/compiled/dbt_practice/models/jinja_workshop/jw_stg_tickets.sql
target/compiled/dbt_practice/models/jinja_workshop/jw_int_ticket_revenue.sql
target/compiled/dbt_practice/models/jinja_workshop/jw_mart_daily_revenue.sql
```

Paths use this project's name, `dbt_practice`. Build-generated materialization SQL may also be available under `target/run/`; logs are in command output and, when available, `logs/dbt.log`. Generated files are for inspection only: make fixes in tracked model/macro files and regenerate. If Studio does not expose `target/`, use its compiled SQL view.

Check that no Jinja delimiters remain, columns are comma-separated, `source`/`ref` resolve to the intended schema, and all three channel aggregates exist. The explicit `depends_on` SQL comment is expected and useful. Debug logs can appear during rendering and may repeat; never infer that a table was built from a log line alone.

Then execute and test, since a clean compile is not sufficient:

```bash
dbt build --select +jw_mart_daily_revenue+ jw_macro_edge_cases --no-defer
```

For changes to an already-deployed workshop model, compare development behavior with its production baseline after the build:

```bash
dbt build --select +jw_mart_daily_revenue+ --defer
dbt compare --select jw_mart_daily_revenue+ --defer
```

A new workshop may have no production baseline; record that limitation rather than treating a comparison failure as equivalence.

## 8. Enterprise anti-pattern clinic

| Anti-pattern | Correction |
|---|---|
| Jinja `if` used to test a row's status | Emit SQL `case` or use SQL `where`; Jinja branches once per rendering. |
| Hard-coded database/schema/model names | Use `ref`, declared `source`, and reviewed environment configuration. |
| `run_query` during parsing, or accessing a missing result | Guard database access with `execute` and check for `none`/empty results; favor pure compilation. |
| Assuming `execute` means a materialization will run | It can be true during compile; keep side effects in explicit operations/hooks. |
| Hiding `ref()` inside an execution-only branch | Keep graph dependencies visible to parsing or add a deliberate `depends_on` SQL comment. |
| Nesting `{{ ... }}` inside a Jinja expression | Call the function directly inside the existing expression. |
| Passing an unquoted Jinja name when an SQL expression string is intended | Use expression strings such as `'net_revenue'`; reserve unquoted names for actual Jinja variables. |
| Using SQL `--` comments to disable Jinja | Use `{# ... #}`; SQL comments are still rendered by Jinja. |
| Treating string `'false'` as a false boolean | Validate/coerce with `as_bool`; nonempty strings are otherwise truthy. |
| Unescaped values or arbitrary SQL from vars | Escape literal values; allowlist identifiers; accept SQL expressions only from trusted source code. |
| Data-driven pivot discovery changes columns every run | Use a reviewed stable dimension/column contract; monitor unexpected values with tests. |
| Swallowing exceptions or replacing missing data with zero universally | Fail with actionable messages; distinguish missing/undefined from genuine zero. |
| A single enormous “do everything” macro | Small composable primitives plus visible model-level business rules. |
| Over-DRY one-line SQL wrappers with no reuse or policy value | Keep straightforward SQL straightforward; extract where repeated policy/logic earns it. |
| Rendering and logging secrets | Keep credentials in supported connection settings; never expose them in SQL or logs. |
| Editing compiled SQL / package code | Fix tracked model/macro/config inputs, then rebuild. |
| Compile-only CI or testing stale built relations | Build the affected dependency slice and run fixture/data tests. |
| Target-based limits or differing schemas hidden in macros | Keep production/development semantics aligned; make sampling explicit and verify final schemas. |

## Hands-on exercises

1. Compile with `jw_debug=true`; locate target and destination in logs, then inspect the generated three channel sums. Explain which parts ran in Jinja and which run in Snowflake.
2. Rebuild with `jw_currency=GBP`; confirm only the label changes and fixture totals still pass. Restore defaults.
3. Read `jw_macro_edge_cases`; predict every result before running the test. Explain why SQL null is a better default than zero for an undefined ratio.
4. In a scratch development query, call the generator with a subset and inspect the output:

```bash
dbt show --inline "select {{ jw_channel_revenue('net_revenue', channels=['online']) }} from {{ ref('jw_int_ticket_revenue') }}" --no-defer --limit 5
```

5. The following are intentional negative tests. Run separately; each must fail compilation with a helpful message. They do not modify tracked files or materialize models:

```bash
dbt compile --inline "select {{ jw_channel_revenue('net_revenue', channels=[]) }}"
dbt compile --inline "select {{ jw_channel_revenue('net_revenue', channels=['online','online']) }}"
dbt compile --inline "select {{ jw_channel_revenue('net_revenue', channels=['unexpected']) }}"
dbt compile --inline "select {{ jw_sql_literal(123) }}"
```

6. Explain why adding a fourth channel requires updating the allowed-values test, stable macro contract, mart documentation, fixture, and exact-output regression assertion together. Don't change the shared default contract merely to demonstrate a loop.

## References

- [Jinja and macros](https://docs.getdbt.com/docs/build/jinja-macros)
- [execute and the parsing context](https://docs.getdbt.com/reference/dbt-jinja-functions/execute)
- [Source properties](https://docs.getdbt.com/reference/source-properties)
- [Data test properties](https://docs.getdbt.com/reference/resource-properties/data-tests)
- [Environment variables](https://docs.getdbt.com/reference/dbt-jinja-functions/env_var)
- [Macro properties](https://docs.getdbt.com/reference/macro-properties)
