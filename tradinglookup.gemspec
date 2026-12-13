# frozen_string_literal: true

require_relative "lib/tradinglookup/version"

Gem::Specification.new do |spec|
  spec.name = "tradinglookup"
  spec.version = TradingLookup::VERSION
  spec.authors = ["TradingLookup"]
  spec.email = ["data@tradinglookup.com"]

  spec.summary = "Zero-dependency Ruby client for TradingLookup CC BY 4.0 open financial datasets."
  spec.description = "Stdlib-only, read-only Ruby client for TradingLookup public datasets covering prop firms, retail CFD loss rates, economic calendar releases, global market hours, and UK FCA cryptoasset register records."
  spec.homepage = "https://tradinglookup.com/data/"
  spec.license = "MIT"
  spec.required_ruby_version = ">= 2.6.0"

  spec.metadata["homepage_uri"] = "https://tradinglookup.com/data/"
  spec.metadata["documentation_uri"] = "https://tradinglookup.com/mcp"
  spec.metadata["source_code_uri"] = "https://github.com/tradinglookup/tradinglookup-ruby"
  spec.metadata["changelog_uri"] = "https://github.com/tradinglookup/tradinglookup-ruby/blob/main/CHANGELOG.md"
  spec.metadata["bug_tracker_uri"] = "https://github.com/tradinglookup/tradinglookup-ruby/issues"

  spec.files = Dir.glob("{lib}/**/*.rb") + ["README.md", "LICENSE", "CHANGELOG.md"]
  spec.require_paths = ["lib"]
end
