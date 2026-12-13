# frozen_string_literal: true

require "csv"
require "json"
require "net/http"
require "uri"
require_relative "version"

module TradingLookup
  DEFAULT_BASE_URL = "https://tradinglookup.com"
  CC_BY_4_0_LICENSE = "https://creativecommons.org/licenses/by/4.0/"
  CFD_RISK_WARNING = "CFDs are complex instruments and come with a high risk of losing money rapidly due to leverage."
  PROP_MARKETS = %w[futures forex crypto].freeze

  class Error < StandardError
    attr_reader :status, :url

    def initialize(message, status: nil, url: nil)
      super(message)
      @status = status
      @url = url
    end
  end

  class HttpError < Error; end

  # Stdlib-only, read-only client for TradingLookup CC BY 4.0 open datasets.
  #
  # Canonical open data catalog: https://tradinglookup.com/data/
  # Model Context Protocol endpoint: https://tradinglookup.com/mcp
  class Client
    Response = Struct.new(:status, :body, :headers, keyword_init: true)

    attr_reader :base_url, :timeout, :user_agent

    def initialize(
      base_url: DEFAULT_BASE_URL,
      timeout: 15,
      user_agent: "tradinglookup-ruby/#{VERSION}",
      transport: nil
    )
      cleaned = base_url.to_s.strip.sub(%r{/+\z}, "")
      raise ArgumentError, "base_url must be a non-empty string" if cleaned.empty?
      raise ArgumentError, "timeout must be positive" if timeout.to_f <= 0

      @base_url = cleaned
      @timeout = timeout.to_f
      @user_agent = user_agent
      @transport = transport
    end

    # Fetch the master CC BY 4.0 dataset catalog from /data/catalog.json.
    def catalog
      get_json("/data/catalog.json")
    end

    # Fetch prop firm rules and plans from /data/agent/prop-plans/{market}.json.
    def prop_firms(market: "futures", firm: nil, account_size_usd: nil)
      norm_market = market.to_s.strip.downcase
      unless PROP_MARKETS.include?(norm_market)
        raise ArgumentError, "Unsupported prop market #{market.inspect}. Expected one of: #{PROP_MARKETS.join(', ')}."
      end

      data = get_json("/data/agent/prop-plans/#{norm_market}.json")
      firms = data["firms"].is_a?(Hash) ? data["firms"].dup : {}
      plans = data["plans"].is_a?(Array) ? data["plans"].dup : []

      if firm && !firm.to_s.strip.empty?
        needle = normalize(firm)
        firms = firms.select do |_slug, record|
          normalize(record["slug"]).include?(needle) || normalize(record["name"]).include?(needle)
        end
        matched_slugs = firms.keys
        plans = plans.select { |plan| matched_slugs.include?(plan["firm"]) }
      end

      unless account_size_usd.nil?
        size = account_size_usd.to_i
        plans = plans.select { |plan| plan["account_size_usd"].to_i == size }
      end

      canonical_url = norm_market == "futures" ? "#{@base_url}/prop-firms/" : "#{@base_url}/prop-firms/#{norm_market}/"

      data.merge(
        "market" => norm_market,
        "firms" => firms,
        "plans" => plans,
        "canonical_url" => canonical_url,
        "license" => data["licence"] || CC_BY_4_0_LICENSE
      )
    end

    # Fetch retail CFD account loss rates from /data/agent/cfd-loss-rates.json.
    # Always includes the verbatim FCA COBS 22.5 risk warning.
    def cfd_loss_rates(broker: nil, regulator: nil)
      data = get_json("/data/agent/cfd-loss-rates.json")
      brokers = data["brokers"].is_a?(Array) ? data["brokers"].dup : []

      if broker && !broker.to_s.strip.empty?
        needle = normalize(broker)
        brokers = brokers.select do |row|
          normalize(row["broker"]).include?(needle) ||
            normalize(row["slug"]).include?(needle) ||
            normalize(row["legal_entity"]).include?(needle)
        end
      end

      if regulator && !regulator.to_s.strip.empty?
        reg_needle = normalize(regulator)
        brokers = brokers.select { |row| normalize(row["regulator"]).include?(reg_needle) }
      end

      data.merge(
        "risk_warning" => ensure_cfd_warning(data["risk_warning"]),
        "count" => brokers.length,
        "brokers" => brokers,
        "source_page" => data["source_page"] || "#{@base_url}/brokers/cfd-loss-rates/",
        "license" => data["licence"] || CC_BY_4_0_LICENSE
      )
    end

    # Fetch scheduled central bank and macro releases from /data/agent/economic-releases.json.
    def economic_calendar(currency: nil, impact: nil, event: nil, from_date: nil, limit: nil)
      if from_date && !from_date.to_s.match?(/\A\d{4}-\d{2}-\d{2}\z/)
        raise ArgumentError, "from_date must use YYYY-MM-DD format"
      end
      if !limit.nil? && limit.to_i < 1
        raise ArgumentError, "limit must be at least 1"
      end

      data = get_json("/data/agent/economic-releases.json")
      releases = data["releases"].is_a?(Array) ? data["releases"].dup : []

      if currency && !currency.to_s.strip.empty?
        cur = currency.to_s.strip.upcase
        releases = releases.select { |row| row["currency"].to_s.upcase == cur }
      end

      if impact && !impact.to_s.strip.empty?
        imp = impact.to_s.strip.downcase
        releases = releases.select { |row| row["impact"].to_s.downcase == imp }
      end

      if event && !event.to_s.strip.empty?
        evt = normalize(event)
        releases = releases.select do |row|
          %w[event_slug event_name short agency].any? { |k| normalize(row[k]).include?(evt) }
        end
      end

      if from_date
        from_str = from_date.to_s
        releases = releases.select { |row| row["date"].to_s.empty? || row["date"].to_s >= from_str }
      end

      releases = releases.first(limit.to_i) unless limit.nil?

      data.merge(
        "count" => releases.length,
        "releases" => releases,
        "source_page" => data["source_page"] || "#{@base_url}/economic-calendar/",
        "license" => data["licence"] || CC_BY_4_0_LICENSE
      )
    end

    # Fetch global stock exchange trading hours and holidays from /data/market-hours.json.
    def market_hours(exchange: nil)
      data = get_json("/data/market-hours.json")
      exchanges = data["exchanges"].is_a?(Array) ? data["exchanges"].dup : []

      if exchange && !exchange.to_s.strip.empty?
        needle = normalize(exchange)
        exchanges = exchanges.select do |ex|
          %w[slug short name country].any? { |k| normalize(ex[k]).include?(needle) }
        end
      end

      data.merge(
        "exchanges" => exchanges,
        "canonical_url" => "#{@base_url}/market-hours/",
        "license" => CC_BY_4_0_LICENSE
      )
    end

    # Fetch UK FCA cryptoasset register summary and per-firm records from
    # /data/crypto-licence-uk-summary.json and /data/crypto-licence-uk.csv.
    def uk_crypto_licence_tracker(firm: nil, status_code: nil)
      summary = get_json("/data/crypto-licence-uk-summary.json")
      records = fetch_csv("/data/crypto-licence-uk.csv")

      if firm && !firm.to_s.strip.empty?
        needle = normalize(firm)
        records = records.select do |row|
          normalize(row["firm_slug"]).include?(needle) ||
            normalize(row["firm_name"]).include?(needle) ||
            normalize(row["fca_mlr_entity"]).include?(needle)
        end
      end

      if status_code && !status_code.to_s.strip.empty?
        code = status_code.to_s.strip.downcase
        records = records.select { |row| row["tracker_label_code"].to_s.downcase == code }
      end

      {
        "title" => summary["title"] || "UK Crypto Licence Tracker",
        "as_of" => summary["as_of"],
        "headline_short" => summary["headline_short"],
        "summary" => summary,
        "count" => records.length,
        "records" => records,
        "canonical_url" => "#{@base_url}/crypto-exchanges/uk-licence-tracker/",
        "license" => summary["licence"] || CC_BY_4_0_LICENSE
      }
    end

    # Fetch and decode a JSON endpoint relative to base_url.
    def get_json(path)
      url = build_url(path)
      response = request_get(url, "Accept" => "application/json")
      begin
        parsed = JSON.parse(response.body)
      rescue JSON::ParserError => e
        raise Error.new("Invalid JSON response from #{url}: #{e.message}", status: response.status, url: url)
      end

      unless parsed.is_a?(Hash) || parsed.is_a?(Array)
        raise Error.new("Unexpected JSON payload from #{url}", status: response.status, url: url)
      end

      parsed
    end

    # Fetch and parse a CSV dataset relative to base_url into an array of hashes.
    def fetch_csv(path)
      url = build_url(path)
      response = request_get(url, "Accept" => "text/csv, text/plain;q=0.9")
      cleaned = response.body.to_s.sub(/\A\xEF\xBB\xBF/, "")
      CSV.parse(cleaned, headers: true).map(&:to_h)
    rescue CSV::MalformedCSVError => e
      raise Error.new("Invalid CSV response from #{url}: #{e.message}", status: response.status, url: url)
    end

    private

    def build_url(path)
      trimmed = path.to_s.strip
      return trimmed if trimmed.start_with?("https://", "http://")

      "#{@base_url}/#{trimmed.sub(%r{\A/+}, '')}"
    end

    def request_get(url, extra_headers = {})
      headers = { "User-Agent" => @user_agent }.merge(extra_headers)
      response = if @transport
                   @transport.call(url, headers)
                 else
                   perform_net_http(url, headers, 5)
                 end

      status = response.status.to_i
      unless status >= 200 && status < 300
        raise HttpError.new("HTTP #{status} requesting #{url}", status: status, url: url)
      end

      response
    end

    def perform_net_http(url, headers, redirects_remaining)
      uri = URI.parse(url)
      http = Net::HTTP.new(uri.host, uri.port)
      http.use_ssl = (uri.scheme == "https")
      http.open_timeout = @timeout
      http.read_timeout = @timeout

      request = Net::HTTP::Get.new(uri.request_uri)
      headers.each { |key, value| request[key] = value }

      res = http.request(request)
      if res.is_a?(Net::HTTPRedirection) && res["location"] && redirects_remaining > 0
        next_url = URI.join(url, res["location"]).to_s
        return perform_net_http(next_url, headers, redirects_remaining - 1)
      end

      Response.new(
        status: res.code.to_i,
        body: res.body.to_s.dup.force_encoding("UTF-8"),
        headers: res.each_header.to_h
      )
    rescue SocketError, IOError, SystemCallError, Timeout::Error, OpenSSL::SSL::SSLError => e
      raise Error.new("Network error requesting #{url}: #{e.message}", url: url)
    end

    def normalize(value)
      value.to_s.downcase.gsub(/[^a-z0-9]+/, " ").strip
    end

    def ensure_cfd_warning(raw_warning)
      text = raw_warning.to_s.strip
      prefix = "CFDs are complex instruments and come with a high risk of losing money rapidly due to leverage"
      return CFD_RISK_WARNING if text.empty? || !text.include?(prefix) || text == prefix

      text
    end
  end
end
