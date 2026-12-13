# frozen_string_literal: true

require_relative "test_helper"

class TradingLookupClientTest < Minitest::Test
  def build_client(routes)
    transport = lambda do |url, _headers|
      response = routes[url]
      raise TradingLookup::Error.new("Unregistered mock URL: #{url}", status: 404, url: url) unless response

      response
    end
    TradingLookup::Client.new(transport: transport)
  end

  def json_response(payload, status: 200)
    TradingLookup::Client::Response.new(status: status, body: JSON.generate(payload), headers: {})
  end

  def text_response(body, status: 200)
    TradingLookup::Client::Response.new(status: status, body: body, headers: {})
  end

  def test_prop_firms_filters_by_firm_and_account_size
    client = build_client(
      "https://tradinglookup.com/data/agent/prop-plans/futures.json" => json_response(
        "market" => "futures",
        "updated" => "2026-12-08",
        "licence" => "CC BY 4.0",
        "firms" => {
          "alpha-futures" => { "slug" => "alpha-futures", "name" => "Alpha Futures", "market" => "futures" },
          "ftmo-futures" => { "slug" => "ftmo-futures", "name" => "FTMO Futures", "market" => "futures" }
        },
        "plans" => [
          { "firm" => "alpha-futures", "plan" => "Standard 50K", "account_size_usd" => 50000, "cost_to_funded_usd" => 99 },
          { "firm" => "alpha-futures", "plan" => "Standard 100K", "account_size_usd" => 100000, "cost_to_funded_usd" => 199 },
          { "firm" => "ftmo-futures", "plan" => "Growth 50K", "account_size_usd" => 50000, "cost_to_funded_usd" => 119 }
        ]
      )
    )

    result = client.prop_firms(market: "futures", firm: "alpha", account_size_usd: 50000)

    assert_equal ["alpha-futures"], result["firms"].keys
    assert_equal 1, result["plans"].length
    assert_equal "Standard 50K", result["plans"][0]["plan"]
    assert_equal "https://tradinglookup.com/prop-firms/", result["canonical_url"]
  end

  def test_prop_firms_rejects_invalid_market
    client = build_client({})
    assert_raises(ArgumentError) { client.prop_firms(market: "equities") }
  end

  def test_cfd_loss_rates_preserves_fca_warning_and_filters
    client = build_client(
      "https://tradinglookup.com/data/agent/cfd-loss-rates.json" => json_response(
        "risk_warning" => "CFDs are complex instruments and come with a high risk of losing money rapidly due to leverage",
        "updated" => "2026-10-13",
        "source_page" => "https://tradinglookup.com/brokers/cfd-loss-rates/",
        "brokers" => [
          { "broker" => "IG", "slug" => "ig", "loss_pct" => 70, "regulator" => "FCA", "legal_entity" => "IG Markets Ltd" },
          { "broker" => "eToro", "slug" => "etoro", "loss_pct" => 51, "regulator" => "CySEC", "legal_entity" => "eToro Ltd" }
        ]
      )
    )

    result = client.cfd_loss_rates(regulator: "FCA")

    assert_equal TradingLookup::CFD_RISK_WARNING, result["risk_warning"]
    assert_equal 1, result["count"]
    assert_equal "ig", result["brokers"][0]["slug"]
  end

  def test_economic_calendar_filters_and_limits
    client = build_client(
      "https://tradinglookup.com/data/agent/economic-releases.json" => json_response(
        "updated" => "2026-12-08",
        "releases" => [
          { "event_id" => "fomc-2026-12-16", "date" => "2026-12-16", "event_slug" => "fomc", "event_name" => "FOMC interest rate decision", "currency" => "USD", "impact" => "high" },
          { "event_id" => "cpi-2026-12-10", "date" => "2026-12-10", "event_slug" => "us-cpi", "event_name" => "US CPI", "currency" => "USD", "impact" => "high" },
          { "event_id" => "ecb-2026-12-17", "date" => "2026-12-17", "event_slug" => "ecb", "event_name" => "ECB rate decision", "currency" => "EUR", "impact" => "high" }
        ]
      )
    )

    result = client.economic_calendar(currency: "USD", impact: "high", from_date: "2026-12-12", limit: 1)

    assert_equal 1, result["count"]
    assert_equal "fomc-2026-12-16", result["releases"][0]["event_id"]
  end

  def test_market_hours_filters_by_exchange
    client = build_client(
      "https://tradinglookup.com/data/market-hours.json" => json_response(
        "as_of" => "2026-12-01",
        "exchanges" => [
          { "slug" => "nyse", "name" => "New York Stock Exchange", "short" => "NYSE", "country" => "US", "tz" => "America/New_York" },
          { "slug" => "lse", "name" => "London Stock Exchange", "short" => "LSE", "country" => "GB", "tz" => "Europe/London" }
        ]
      )
    )

    result = client.market_hours(exchange: "NYSE")

    assert_equal 1, result["exchanges"].length
    assert_equal "nyse", result["exchanges"][0]["slug"]
  end

  def test_uk_crypto_licence_tracker_combines_summary_and_csv
    csv = [
      "\xEF\xBB\xBFfirm_slug,firm_name,tracker_label_code,fca_mlr_status,fca_mlr_entity,fca_frn,checked_at",
      "coinbase,Coinbase,registered,registered,\"CB Payments Ltd\",900635,2026-12-08",
      "other-venue,Other Venue,not_registered,not_registered,,,2026-12-08"
    ].join("\n")

    client = build_client(
      "https://tradinglookup.com/data/crypto-licence-uk-summary.json" => json_response(
        "title" => "UK Crypto Licence Tracker",
        "as_of" => "2026-12-08",
        "count" => 54,
        "fca_registered" => 26,
        "licence" => "CC BY 4.0"
      ),
      "https://tradinglookup.com/data/crypto-licence-uk.csv" => text_response(csv)
    )

    result = client.uk_crypto_licence_tracker(firm: "coinbase", status_code: "registered")

    assert_equal 1, result["count"]
    assert_equal "900635", result["records"][0]["fca_frn"]
    assert_equal 26, result["summary"]["fca_registered"]
  end

  def test_raises_http_error_on_non_2xx
    client = build_client(
      "https://tradinglookup.com/data/catalog.json" => text_response("Server error", status: 500)
    )

    err = assert_raises(TradingLookup::HttpError) { client.catalog }
    assert_equal 500, err.status
  end

  def test_raises_error_on_invalid_json
    client = build_client(
      "https://tradinglookup.com/data/catalog.json" => text_response("{not-json", status: 200)
    )

    assert_raises(TradingLookup::Error) { client.catalog }
  end

  def test_module_level_convenience_wrapper
    transport = lambda do |_url, _headers|
      json_response("dataset_count" => 38, "datasets" => [])
    end

    data = TradingLookup.catalog(transport: transport)
    assert_equal 38, data["dataset_count"]
  end
end
