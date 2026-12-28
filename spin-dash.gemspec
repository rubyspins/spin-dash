# frozen_string_literal: true

require_relative "lib/spin_dash/version"

Gem::Specification.new do |spec|
  spec.name = "spin-dash"
  spec.version = SpinDash::VERSION
  spec.authors = ["SpinDash contributors"]
  spec.summary = "A job queue dashboard for Road apps"
  spec.description = "Mount a job queue dashboard behind your Road app’s login check."
  spec.license = "MIT"
  spec.homepage = "https://github.com/rubyspins/spin-dash"
  spec.metadata = {
    "source_code_uri" => spec.homepage,
    "changelog_uri" => "#{spec.homepage}/blob/main/CHANGELOG.md",
    "rubygems_mfa_required" => "true"
  }
  spec.required_ruby_version = ">= 3.3"

  # Explicit file list works before the first git commit and ships both require spellings.
  spec.files = [
    "CHANGELOG.md",
    "LICENSE",
    "README.md",
    "spin.toml",
    "spin-dash.rb",
    "spin_dash.rb",
    *Dir.glob("lib/**/*.rb", base: __dir__).sort,
    *Dir.glob("sig/**/*.rbs", base: __dir__).sort
  ].uniq
  spec.require_paths = ["lib"]
  spec.add_dependency "spin-road", "~> 0.16.0"
  # rbs -I sig validate checks the signatures in sig/ (bin/verify runs it).
  spec.add_development_dependency "rbs", ">= 3.4", "< 5"
end
