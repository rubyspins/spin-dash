# frozen_string_literal: true

require "spin_jobs"
require_relative "../spin_dash"

module SpinDash
  class Jobs
    def initialize(queue = nil, &provider)
      raise ArgumentError, "Pass one queue or queue provider" if queue.nil? == provider.nil?
      @queue = queue
      @provider = provider
    end

    def counts = queue.counts
    def list_done? = true
    def dismiss_note? = true

    def list(state)
      queue.list(state, LIMIT, reveal: false).map { |info| Job.from_info(info) }
    end

    def info(id)
      number = parse_id(id)
      return nil if number.nil?

      found = queue.info(number, reveal: false)
      Job.from_info(found) if found
    end

    def retry_failed(id)
      number = parse_id(id)
      number.nil? ? false : queue.retry_failed(number)
    end

    def dismiss(id, note)
      number = parse_id(id)
      number.nil? ? false : queue.dismiss(number, note)
    end

    private

    def queue
      provider = @provider
      provider ? provider.call : @queue
    end

    def parse_id(id)
      digits = id.delete_prefix("-")
      boundary = digits == id ? "9223372036854775807" : "9223372036854775808"
      return nil if digits.bytesize > boundary.bytesize
      return nil if digits.bytesize == boundary.bytesize && digits > boundary

      number = id.to_i
      number if number.to_s == id
    end
  end
end
