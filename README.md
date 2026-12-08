# Wallet API

An internal wallet API. Any entity (User, Team, Stock, or any other model) owns one wallet.
Money moves between wallets through an append-only ledger, and a balance is always the sum
of that ledger.

Stack: Ruby 2.6.8, Rails 6.1 (API-only), PostgreSQL, RSpec. It uses no external gems for
sign-in or HTTP.

```sh
bundle install
bin/rails db:create db:migrate db:seed   # seeds alice/bob/admin@example.com, password "password123"
bundle exec rspec
bundle exec rubocop
RAPIDAPI_KEY=... bin/rails server
```

## Architecture

The code is split into these layers:

| Path | Role |
|---|---|
| `app/controllers/end_user/` | Thin controllers. Each validates an Input, calls a Service, and renders an Output |
| `app/inputs/` | Request validation and coercion (`required(:amount).decimal`). Undeclared keys are dropped |
| `app/services/` | Business logic on `AppService`, which raises typed errors (`NotFound`, `Unauthorized`, `InsufficientFunds`, …) |
| `app/repositories/` | Query objects: `filter_by_<key>` filters plus limit/offset pagination |
| `app/permissions/` | Authorization rules (`WalletPermission`) |
| `app/outputs/` | JSON formatting (`ApiOutput`, `ArrayOutput`). `ExceptionOutput` maps each error class to an HTTP status |
| `lib/latest_stock_price/` | A gem-style client library with its own gemspec, loaded via `gem ..., path:` |

## Design

**Generic wallet.** `include Walletable` gives a model `has_one :wallet, as: :owner`, and the
wallet is created together with the owner. `User`, `Team` and `Stock` include it, and any
new model only needs the same one line.

**STI ledger.** `WalletTransaction` has three subclasses, and each one fixes which side of
the movement is empty:

| Type | source_wallet | target_wallet |
|---|---|---|
| `Transactions::Credit` (deposit) | nil | required |
| `Transactions::Debit` (withdraw) | required | nil |
| `Transactions::Transfer` | required | required, and ≠ source |

Model validations enforce these rules. A PostgreSQL `CHECK` constraint enforces them again,
along with `amount > 0`, so even a write that skips validation cannot break them. Rows are
read-only once persisted: a correction is a new transaction, never an edit.

**Balance by summing.** No balance column exists. A balance is
`SUM(amount where target = wallet) − SUM(amount where source = wallet)`, computed in one
query (`WalletTransaction.balance_of`).

**ACID.** Every movement is written inside a DB transaction. A debit or transfer first takes
`SELECT … FOR UPDATE` on the source wallet row, then checks the summed balance, then
inserts. Concurrent debits on the same wallet therefore queue, and the balance check cannot
be raced into an overdraft. Credits only add money, so they take no lock. Each movement
locks at most one row, so it cannot deadlock. A spec runs parallel withdrawals in threads;
it fails with the lock removed and passes with it.

**Money.** Amounts are `numeric(20,2)`, read as `BigDecimal` and rendered as strings
(`"64.50"`). Sub-cent input is rejected. Rails would otherwise round it silently on
assignment.

**Sign-in, without gems.** Passwords are stored as PBKDF2-HMAC-SHA256 hashes (stdlib
`OpenSSL::KDF`) with a per-user salt. `POST /sessions` returns a random bearer token. Only
its SHA-256 digest is stored, and it expires after 12 hours. `DELETE /sessions` revokes it.
An unknown email still runs the full PBKDF2 check, so response time does not reveal which
emails exist.

**Permissions.** A user controls their own wallet and their teams' wallets. Admins control
every wallet, and only admins control Stock wallets. Any existing wallet can receive a
transfer.

## Endpoints

All endpoints except `POST /sessions` require `Authorization: Bearer <token>`.

| Method | Path | Body / query |
|---|---|---|
| POST | `/sessions` | `email`, `password` |
| DELETE | `/sessions` | |
| GET | `/me` | |
| GET | `/wallets` | |
| GET | `/wallets/:id` | |
| GET | `/wallets/:id/transactions` | `type` (credit/debit/transfer), `direction` (incoming/outgoing), `limit`, `offset` |
| POST | `/wallets/:id/deposits` | `amount`, `description` |
| POST | `/wallets/:id/withdrawals` | `amount`, `description` |
| POST | `/wallets/:id/transfers` | `amount`, `target_wallet_id`, `description` |
| GET | `/stock_prices/price` | `symbol` |
| GET | `/stock_prices/prices` | `symbols` (comma-separated) |
| GET | `/stock_prices/price_all` | |

Errors look like `{"error": {"code": 422, "message": "Insufficient funds"}}`.

## LatestStockPrice

`LatestStockPrice.price(symbol)`, `.prices(symbols)` and `.price_all` use `Net::HTTP` with
timeouts and raise typed errors. The API key comes from `RAPIDAPI_KEY`. The RapidAPI listing
has renamed its endpoints over time, so the paths are configurable. The defaults are
`/equities-enhanced?Symbols=` for price and prices, and `/equities` for price_all. See
`lib/latest_stock_price/README.md`.
