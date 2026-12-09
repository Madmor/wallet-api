# Wallet API

An internal wallet API. Any entity (User, Team, Stock, or any other model) owns one wallet.
Money moves between wallets through an append-only ledger, and a balance is always the sum
of that ledger.

Stack: Ruby 2.6.8, Rails 6.1 (API-only), PostgreSQL, RSpec. It uses no external gems for
sign-in or HTTP.

```sh
bundle install
bin/rails db:create db:migrate db:seed   # seeds alice/bob/admin@example.com, password "password123"
                                         # deposits need admin@example.com's token
bundle exec rspec
bundle exec rubocop
RAPIDAPI_KEY=... bin/rails server
```

To try every endpoint, import `wallet-api.postman_collection.json` into Postman and run it
against the seeded server, folder by folder or with the Collection Runner. The sign-in
requests store the tokens and wallet ids for the rest, and each request checks its expected
status.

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
`SELECT … FOR NO KEY UPDATE` on the source wallet row, then checks the summed balance, then
inserts. Concurrent debits on the same wallet therefore queue, and the balance check cannot
be raced into an overdraft. Credits only add money, so they take no lock.

The lock is `FOR NO KEY UPDATE` rather than `FOR UPDATE` because the insert's foreign-key
check takes `FOR KEY SHARE` on both wallets. `FOR UPDATE` blocks that, so opposite transfers
A→B and B→A would deadlock. Should a lock still fail (deadlock or lock timeout), the API
answers 409 and the client can retry. Threaded specs cover both cases: parallel withdrawals
(red without the lock) and opposite transfers (red with `FOR UPDATE`).

**Money.** Amounts are `numeric(20,2)`, read as `BigDecimal` and rendered as strings
(`"64.50"`). Sub-cent input is rejected. Rails would otherwise round it silently on
assignment.

**Sign-in, without gems.** Passwords are stored as PBKDF2-HMAC-SHA256 hashes (stdlib
`OpenSSL::KDF`) with a per-user salt. `POST /sessions` returns a random bearer token. Only
its SHA-256 digest is stored, and it expires after 12 hours. `DELETE /sessions` revokes it.
An unknown email still runs the full PBKDF2 check, so response time does not reveal which
emails exist.

**Permissions.** A user controls their own wallet and their teams' wallets: they can view it,
withdraw from it, and transfer out of it. Every team member has the same rights. Admins
control every wallet, and only admins control Stock wallets. Any existing wallet can receive
a transfer.

Only an admin can deposit (make a Credit), into any wallet. A Credit is money entering the
system from outside, so someone accountable has to record it. If owners could credit their
own wallets, anyone could mint a balance and transfer it on.

**Idempotency.** Deposits, withdrawals and transfers accept an optional `Idempotency-Key`
header. A key is unique per signed-in user and never expires. Sending the same request again
with the same key returns the first transaction with 200 instead of writing a second one. The
same key with a different request returns 422. An advisory lock serialises requests that
share a key, and a unique index backs it up.

**Sign-in throttle.** Five failed sign-ins for one email, or twenty from one IP, within 15
minutes return 429 until the oldest failure ages out. A successful sign-in clears the email's
count, not the IP's. Unknown emails are counted the same way, so the response never reveals
which emails exist. Counts are stored in the database, because `Rails.cache` is a null store
outside production.

**Scope.**
- A transfer target is given by wallet id. The id is shared outside the system; there is no
  wallet directory, so wallets cannot be enumerated.
- A Stock wallet is the cash pool for that stock: buying is a transfer into it, and selling
  is an admin transferring out of it. Share holdings are not modelled, and stock prices are
  informational only.
- A transfer is one ledger row with both wallets, not a debit/credit pair.

**Deposits in production.** Here an admin records a Credit by hand, which stands in for "a
trusted party confirms the money arrived". A real deposit would go through a holding step
first:

1. The user asks to top up. The app records a `TopUp` as `pending` and gets a virtual
   account or QR code from a payment gateway.
2. The user pays the gateway, not the app.
3. The gateway calls a webhook. The app verifies its signature, checks the amount against the
   `TopUp`, and uses the gateway's transaction id as the idempotency key, because gateways
   resend webhooks.
4. In one DB transaction, the `TopUp` becomes `paid` and the Credit is written.

No person is needed on that path. Admins handle the exceptions: approving manual bank
transfers, reconciling credits against the gateway's daily settlement report, and reversing a
mistake with a new row. The ledger would also become double-entry: a Credit would be a
Transfer out of a system settlement wallet, which may go negative, so the balances of all
wallets always sum to zero. A regulated e-money product would also check balance limits
before crediting, and those limits depend on whether the user has passed KYC.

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
| POST | `/wallets/:id/deposits` | `amount`, `description` (admin only) |
| POST | `/wallets/:id/withdrawals` | `amount`, `description` |
| POST | `/wallets/:id/transfers` | `amount`, `target_wallet_id`, `description` |

The three POST endpoints accept an optional `Idempotency-Key` header. A new transaction
returns 201, and a replayed one returns 200.
| GET | `/stock_prices/price` | `symbol` |
| GET | `/stock_prices/prices` | `symbols` (comma-separated) |
| GET | `/stock_prices/price_all` | |

Errors look like `{"error": {"code": 422, "message": "Insufficient funds"}}`. 409 means a
concurrent request held the wallet, so retry. 429 means sign-in is throttled.

## LatestStockPrice

`LatestStockPrice.price(symbol)`, `.prices(symbols)` and `.price_all` use `Net::HTTP` with
timeouts and raise typed errors. The gem has no Rails dependency, and a spec loads it in a
plain `ruby` process to keep it that way. The API key comes from `RAPIDAPI_KEY`. The RapidAPI listing
has renamed its endpoints over time, so the paths are configurable. The defaults are
`/equities-enhanced?Symbols=` for price and prices, and `/equities` for price_all. See
`lib/latest_stock_price/README.md`.

**Upstream status (checked 9 Dec 2026).** No Latest Stock Price upstream currently answers:

| Listing | Result |
|---|---|
| `suneetk92/latest-stock-price` (the one the task links) | Every path returns 404 `{"message":"API doesn't exists"}`: the listing has been removed |
| `prema123/latest-stock-price8` (the only replacement found) | Has only `price_all`. With a subscribed key, its own RapidAPI playground returns 401 `{"message":"Invalid API key"}`, and so does a direct call with the same headers |

The library is therefore tested against stubbed HTTP (`spec/lib/latest_stock_price/client_spec.rb`).
Against the live upstream, all three endpoints answer 502 "Stock price service is unavailable",
which is the designed behaviour for a dead upstream. The host and paths are configuration, so
a working upstream can be pointed to without changing the gem.
