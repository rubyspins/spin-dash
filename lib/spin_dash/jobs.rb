# frozen_string_literal: true

require "spin_jobs"
require_relative "../spin_dash"

module SpinDash
  class Jobs
    def initialize(queue)
      @queue = queue
    end

    def counts = @queue.counts
  end
end
