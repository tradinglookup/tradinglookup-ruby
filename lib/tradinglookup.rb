# frozen_string_literal: true

require_relative "tradinglookup/version"
require_relative "tradinglookup/client"

module TradingLookup
  class << self
    def client(**kwargs)
      Client.new(**kwargs)
    end

    def catalog(**kwargs)
      client(**kwargs).catalog
    end

    def prop_firms(market: "futures", firm: nil, account_size_usd: nil, **client_kwargs)
      client(**client_kwargs).prop_firms(market: market, firm: firm, account_size_usd: account_size_usd)
    end

    def cfd_loss_rates(broker: nil, regulator: nil, **client_kwargs)
      client(**client_kwargs).cfd_loss_rates(broker: broker, regulator: regulator)
    end

    def economic_calendar(currency: nil, impact: nil, event: nil, from_date: nil, limit: nil, **client_kwargs)
      client(**client_kwargs).economic_calendar(
        currency: currency,
        impact: impact,
        event: event,
        from_date: from_date,
        limit: limit
      )
    end

    def market_hours(exchange: nil, **client_kwargs)
      client(**client_kwargs).market_hours(exchange: exchange)
    end

    def uk_crypto_licence_tracker(firm: nil, status_code: nil, **client_kwargs)
      client(**client_kwargs).uk_crypto_licence_tracker(firm: firm, status_code: status_code)
    end
  end
end
