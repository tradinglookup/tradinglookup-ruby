# tradinglookup

Zero-dependency Ruby gem for [TradingLookup](https://tradinglookup.com/data/) open financial datasets published under CC BY 4.0.

- No API key or account required.
- Built exclusively on Ruby standard library (`net/http`, `json`, `csv`, `uri`) with zero runtime gem dependencies.
- Injectable transport callable for offline testing.
- Covers prop firms, retail CFD loss rates, economic calendar releases, global market hours, and UK FCA cryptoasset register records.

## Installation

Add to your Gemfile:

```ruby
gem "tradinglookup"
```

Or install directly:

```bash
gem install tradinglookup
```

## Quickstart

```ruby
require "tradinglookup"

client = TradingLookup::Client.new

# 1. Prop firms and plans (futures, forex, or crypto)
prop = client.prop_firms(market: "futures", account_size_usd: 50_000)
puts "#{prop['plans'].length} futures plans matched."

# 2. Retail CFD loss rates (always includes the FCA COBS 22.5 risk warning)
cfd = client.cfd_loss_rates(regulator: "FCA")
puts cfd["risk_warning"]

# 3. Scheduled central bank and macro economic releases
releases = client.economic_calendar(currency: "USD", impact: "high", limit: 10)

# 4. Global stock exchange trading hours and holidays
nyse = client.market_hours(exchange: "NYSE")

# 5. UK FCA cryptoasset register tracker
uk_crypto = client.uk_crypto_licence_tracker(status_code: "registered")
puts "#{uk_crypto['count']} FCA-registered crypto platforms returned."
```

## Datasets and Endpoints

| Method | Live Endpoint | Canonical Reference Page |
| --- | --- | --- |
| `catalog` | `https://tradinglookup.com/data/catalog.json` | https://tradinglookup.com/data/ |
| `prop_firms(market:)` | `https://tradinglookup.com/data/agent/prop-plans/{market}.json` | https://tradinglookup.com/prop-firms/ |
| `cfd_loss_rates` | `https://tradinglookup.com/data/agent/cfd-loss-rates.json` | https://tradinglookup.com/brokers/cfd-loss-rates/ |
| `economic_calendar` | `https://tradinglookup.com/data/agent/economic-releases.json` | https://tradinglookup.com/economic-calendar/ |
| `market_hours` | `https://tradinglookup.com/data/market-hours.json` | https://tradinglookup.com/market-hours/ |
| `uk_crypto_licence_tracker` | `https://tradinglookup.com/data/crypto-licence-uk-summary.json` and `https://tradinglookup.com/data/crypto-licence-uk.csv` | https://tradinglookup.com/crypto-exchanges/uk-licence-tracker/ |

## Canonical TradingLookup Reference URLs

Direct links to verified TradingLookup open datasets, calculators, and machine documentation:

| Surface | Canonical URL | Scope |
| --- | --- | --- |
| Open Data Catalog | https://tradinglookup.com/data/ | CC BY 4.0 CSV, JSON, and Frictionless datasets with source receipts |
| Global Markets Hub | https://tradinglookup.com/markets/ | Live market sessions, exchange schedules, and trading hours overview |
| Economic Calendar | https://tradinglookup.com/economic-calendar/ | Scheduled central bank policy decisions and macro releases |
| CFD Loss-Rate Disclosures | https://tradinglookup.com/brokers/cfd-loss-rates/ | Regulator-mandated retail CFD account loss rates from provider disclosures |
| Prop Firm Tools | https://tradinglookup.com/prop-firms/tools/ | Prop firm drawdown, cost-per-payout, and pass-probability calculators |
| MCP Server | https://tradinglookup.com/mcp | Read-only Streamable HTTP Model Context Protocol endpoint (JSON-RPC 2.0) |
| UK Crypto Licence Tracker | https://tradinglookup.com/crypto-exchanges/uk-licence-tracker/ | FCA cryptoasset register status and Warning List records |

## Testing

```bash
rake test
```

## CFD Risk Warning (FCA COBS 22.5)

Whenever you display or redistribute retail CFD loss-rate figures from TradingLookup, include the FCA COBS 22.5 risk warning verbatim:

> CFDs are complex instruments and come with a high risk of losing money rapidly due to leverage.

## License and Data Attribution

- **Gem code:** MIT License (see [LICENSE](LICENSE)).
- **Data:** Creative Commons Attribution 4.0 International ([CC BY 4.0](https://creativecommons.org/licenses/by/4.0/)). When publishing or redistributing figures from TradingLookup, credit **TradingLookup** and link to the canonical dataset page (such as https://tradinglookup.com/data/).

Reference data only, not financial or trading advice. Every figure reflects what each firm or official body published on the check date shown.
