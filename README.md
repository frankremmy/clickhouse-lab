# Where should a shop's reports run?

**Status:** finished, 29 December 2026

In WooCommerce support, I worked with shops that ran their sales reports from the same MySQL database that took their orders. This lab puts the same five million made-up orders in MySQL and in ClickHouse, and asks the same questions of both.

It's a learning lab on one laptop. The data is generated, and the timings are for this machine only.

## Stages

| # | Stage | Status |
|---|---|---|
| 1 | Start both databases, load the orders and check the two copies match | Done, 29 December 2026 |
| 2 | Run the same sales report in both | Done, 29 December 2026 |
| 3 | Find one customer's orders in both, and explain the difference | Done, 29 December 2026 |
| 4 | Break ClickHouse with too many small inserts, then fix it | Done, 29 December 2026 |

## Results

### Stage 1: do the two copies match?

ClickHouse read the orders straight from MySQL. I compared the row count and the total revenue before timing anything.

| | MySQL 8.4 | ClickHouse 26.8 |
|---|---|---|
| Orders | 5,000,000 | 5,000,000 |
| Revenue | 775,115,233.17 | 775,115,233.17 |

### Stage 2: the sales report

Completed orders and revenue for each country, run three times in each database. All ten countries gave identical numbers in both.

| Run | MySQL | ClickHouse |
|---|---|---|
| 1 | 1.35 s | 0.113 s |
| 2 | 1.36 s | 0.085 s |
| 3 | 1.31 s | 0.105 s |

On the middle result of each, ClickHouse was about 13 times faster. The full output is in [`evidence/2-mysql-report.txt`](evidence/2-mysql-report.txt) and [`evidence/2-clickhouse-report.txt`](evidence/2-clickhouse-report.txt).

### Stage 3: one customer's orders

I expected MySQL to win this one, because it has an index on `customer_id`. It did. Both databases returned the same 26 orders.

| Run | MySQL | ClickHouse | Rows ClickHouse read |
|---|---|---|---|
| 1 | under 0.01 s | 0.041 s | 5,000,000 |
| 2 | under 0.01 s | 0.016 s | 202,641 |
| 3 | under 0.01 s | 0.011 s | 202,641 |

**MySQL** used its `by_customer` index and expected to read 26 rows to find 26 orders.

**ClickHouse** had no shortcut. Its copy is sorted by date (`ORDER BY (created_at, id)`), so one customer's orders are scattered through the whole table. The plan shows it couldn't rule out any of the 612 blocks. A date is different: asking for December 2026 onwards needed only 27 blocks, because those orders sit next to each other.

**The second and third runs were quicker for another reason.** ClickHouse remembers which blocks had no match for a filter (its query condition cache), so it skipped most of them when the same question came again. That helps with a repeated search, but not with the first search for each new customer.

So the sort order matters as much as the choice of database. If a shop's main question were "show me this customer's orders", I'd sort the ClickHouse table by customer first, or leave that question to MySQL.

The output is in the `3-` files in [`evidence`](evidence).

### Stage 4: too many small inserts

Each insert into ClickHouse creates a new group of files on disk, called a part, and ClickHouse merges the parts in the background. I paused the merging and lowered the limit from the default 3,000 parts to 30, so the problem would show up in seconds. Then I sent 50 orders, one insert each.

ClickHouse accepted 30 and refused the 31st with `TOO_MANY_PARTS`.

| Step | Parts | Orders |
|---|---|---|
| After 30 separate inserts | 30 | 30 |
| After turning merging back on and running `OPTIMIZE` | 1 | 30 |
| After one more insert, carrying 50 orders | 2 | 80 |

Merging cleared the backlog, but the lasting fix is to send orders in batches: 50 orders in one insert added one part, not 50.

This version of ClickHouse groups small inserts together by default (`async_insert`). It didn't help here, because my script waited for each order to be saved before sending the next, so there was never more than one to group.

The output is in the `4-` files in [`evidence`](evidence).

## What this means for a shop

- Take orders, and look up single customers, in MySQL.
- Run the big reports in ClickHouse, on a copy.
- Send new orders to ClickHouse in batches, not one at a time.
- Compare the row count and revenue in both before trusting any report.

## What broke

**MySQL stopped while the orders were loading.** Docker had run out of memory, because this lab was sharing 8 GB with a Kubernetes lab. MySQL's log showed no normal shutdown, only crash recovery when it started again. I raised Docker's limit to 12 GB and checked the row count and revenue before carrying on.

**The orders weren't in ClickHouse.** MySQL still had all five million, but the ClickHouse check failed with `UNKNOWN_TABLE`. I ran the copy again and both totals matched. Without that check, I'd only have found out when the report failed.

## Limits

- One laptop, three runs of each query, and made-up orders spread evenly across customers, countries and dates. Real shops are less tidy.
- MySQL had no index that helps the sales report. The right one would narrow the gap.
- The two databases had different memory limits: 1.2 GB for MySQL and 2 GB for ClickHouse.

## Run it

Needs Docker with about 4 GB of memory free. Copy `.env.example` to `.env` and choose a password first. Git ignores `.env`, so the password stays on your machine.

```bash
cp .env.example .env
docker compose up -d --wait
./my < sql/1-mysql-orders.sql
./ch < sql/2-generate-orders.sql
./ch < sql/3-clickhouse-orders.sql
./ch "$(cat sql/report.sql)"       # stage 2
./ch < sql/4-live-orders.sql        # stage 4
./insert-one-by-one.sh
```

`./my` runs a query in MySQL and `./ch` runs one in ClickHouse.

To look at the data in a database viewer, connect to `127.0.0.1` with the password from `.env`. Both ports are open to your own computer only.

| | Port | User | Database |
|---|---|---|---|
| MySQL | 13306 | `root` | `shop` |
| ClickHouse | 18123 | `lab` | `shop` |

To remove everything, including the data:

```bash
docker compose down -v
```
