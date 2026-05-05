# celerix

Instant-payments processor for FedNow / TCH RTP rails. Real-time gross
settlement of credit transfers carried in ISO 20022 `pacs.008` messages,
with synchronous `pacs.002` acknowledgement, `pacs.004` payment return,
and `camt.056` cancellation-request handling. Posts dual-entry general
ledger and maintains per-participant settlement-account balances under
a 24x7x365 operating window.

## Modules

| Module      | Responsibility                                          |
|-------------|---------------------------------------------------------|
| `CELRMAIN`  | Message dispatcher, queue read, response writer         |
| `CELRPARS`  | `pacs.008` / `camt.056` parser (ISO 20022 XML subset)   |
| `CELRBLDR`  | `pacs.002` / `pacs.004` response builder                |
| `CELRROUT`  | Participant routing & directory lookup (FedNow PMD)     |
| `CELRLIQ `  | Liquidity / settlement-account check & posting          |
| `CELRDUP `  | Idempotency / duplicate-detection cache                 |
| `CELRSANC`  | OFAC / sanctions screening                              |
| `CELRLIMS`  | Per-participant velocity & per-message limits           |
| `CELRGL  `  | General-ledger posting (DB2)                            |
| `CELRRTRN`  | Return generation (R-transactions, AC04/AM05/etc.)      |
| `CELRCXL `  | Cancellation request workflow                           |
| `CELRDATE`  | Operating-window / business-day helpers                 |
| `CELRAUDT`  | Audit trail & SOE writer                                |

## Build

Compile with IBM Enterprise COBOL 6.3 under z/OS, link against DB2 12
SQL stub `DSNELI`. Driver JCL in `jcl/`. Online region uses CICS TS 5.6
with `CELRMAIN` as the dispatcher transaction (`CELR`).

## Operating window

Continuous. End-of-cycle ledger cut runs at 19:00 ET each business day;
non-settlement days follow Federal Reserve calendar but the rails are
open 24x7. All persisted timestamps are UTC.

## Currency

USD only on the FedNow/TCH rails. Amount fields are ISO 20022
`ActiveCurrencyAndAmount` carried internally as packed decimal with two
implied fractional digits.

## Limits

Default per-message cap is the network limit (configurable). Velocity
and aggregate caps are evaluated per originating participant per
rolling minute.

## Idempotency

The end-to-end identifier (`EndToEndId`) is the idempotency key. A
rolling 24-hour cache rejects duplicate keys with `AC01` /
`DUPL` reject reasons.
