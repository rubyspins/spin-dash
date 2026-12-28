# frozen_string_literal: true

require "spin_kick"
require_relative "../spin_dash"

module SpinDash
  class Kick
    def initialize(queue = nil, &provider)
      raise ArgumentError, "Pass one queue or queue provider" if queue.nil? == provider.nil?
      @queue = queue
      @provider = provider
    end

    def counts = queue.counts
    def list_done? = false
    def dismiss_note? = false

    def list(state)
      return [] if state == "done"

      queue.list(state, LIMIT, reveal: false).map { |info| Job.from_info(info) }
    end

    def info(id)
      found = queue.info(id, reveal: false)
      Job.from_info(found) if found
    end

    def retry_failed(id) = queue.retry_failed(id)
    def dismiss(id, _note) = queue.dismiss(id)

    private

    def queue
      provider = @provider
      provider ? provider.call : @queue
    end
  end
end
