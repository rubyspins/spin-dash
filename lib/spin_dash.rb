# frozen_string_literal: true

require "road"
require_relative "spin_dash/version"
require_relative "spin_dash/job"

module SpinDash
  @adapter = nil
  @login = nil

  def self.setup(adapter, &login)
    raise ArgumentError, "SpinDash requires a login check" unless login

    @adapter = adapter
    @login = login
    nil
  end

  def self.configured? = !@login.nil?

  def self.allowed?
    login = @login
    !login.nil? && login.call == true
  end

  def self.adapter = @adapter

  class App < Road
    before do
      set_header "cache-control", "no-store"
      halt 503, "Dashboard unavailable" unless SpinDash.configured?
      halt 403, "Forbidden" unless SpinDash.allowed?
    end

    get "/" do
      html "<h1>Jobs</h1><p>Waiting: #{SpinDash.adapter.counts.fetch("pending", 0)}</p>"
    end
  end
end
