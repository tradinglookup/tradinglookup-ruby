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

## Canonical Study & Research Hubs

Direct links to verified TradingLookup studies, open datasets, calculators, and machine documentation:

| Study / Hub | Canonical URL | Scope |
| --- | --- | --- |
| Pass Probability Study | https://tradinglookup.com/prop-firms/pass-probability-study/ | 44.4M-path Monte Carlo pass and first-payout cost benchmarks |
| Retail CFD Loss Rates | https://tradinglookup.com/brokers/cfd-loss-rates/ | UK FCA and EU ESMA retail CFD account loss-rate disclosures (2018-2026) |
| State of Retail CFD Losses | https://tradinglookup.com/data/state-of-retail-cfd-losses/ | Longitudinal analysis of retail CFD investor loss persistence |
| Prop Firm Fine Print Index | https://tradinglookup.com/prop-firms/fine-print-index/ | Mechanical 16-term disclosure score and contract-clause audit |
| Prop Firm Payout Proof & Rules | https://tradinglookup.com/prop-firms/payout-proof/ | [Payout proof](https://tradinglookup.com/prop-firms/payout-proof/), [payout rules](https://tradinglookup.com/prop-firms/payout-rules/), and [pass/payout rates](https://tradinglookup.com/prop-firms/pass-and-payout-rates/) |
| Prop Firm Closures & Changes | https://tradinglookup.com/prop-firms/closures-register/ | [Closures register](https://tradinglookup.com/prop-firms/closures-register/) and [rule/fee changelog](https://tradinglookup.com/prop-firms/changes/) |
| Prop Firm Ledgers | https://tradinglookup.com/prop-firms/us-futures/ | [US Futures](https://tradinglookup.com/prop-firms/us-futures/), [Forex](https://tradinglookup.com/prop-firms/forex/), and [Crypto](https://tradinglookup.com/prop-firms/crypto/) prop firms |
| State of Prop Firms & Price Index | https://tradinglookup.com/data/state-of-prop-firms/ | [State of Prop Firms](https://tradinglookup.com/data/state-of-prop-firms/) and [Price Index (2026-12)](https://tradinglookup.com/data/prop-firm-price-index/2026-12/) |
| UK FCA Crypto License Tracker | https://tradinglookup.com/crypto-exchanges/uk-licence-tracker/ | FCA cryptoasset register status, [availability](https://tradinglookup.com/crypto-exchanges/availability/), [spot fees](https://tradinglookup.com/crypto-exchanges/fees/), and [perps](https://tradinglookup.com/crypto-exchanges/perps/) |
| Economic Calendar & Market Hours | https://tradinglookup.com/economic-calendar/ | [Central bank/macro calendar](https://tradinglookup.com/economic-calendar/), [market hours](https://tradinglookup.com/market-hours/), and [holidays](https://tradinglookup.com/market-hours/holidays/) |
| Interactive Calculators & Journals | https://tradinglookup.com/prop-firms/tools/true-cost-calculator/ | [True Cost](https://tradinglookup.com/prop-firms/tools/true-cost-calculator/), [Drawdown](https://tradinglookup.com/prop-firms/tools/drawdown-calculator/), [Consistency Rule](https://tradinglookup.com/prop-firms/tools/consistency-rule-calculator/), [Fee Curve](https://tradinglookup.com/trading-tools/fee-curve-calculator/), and [Trading Journals](https://tradinglookup.com/trading-tools/trading-journals/) |
| Open Data Catalog & MCP Server | https://tradinglookup.com/data/ | CC BY 4.0 datasets and read-only Streamable HTTP MCP endpoint (https://tradinglookup.com/mcp) |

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
