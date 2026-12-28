# frozen_string_literal: true

module SpinDash
  LIMIT = 50

  class Job
    attr_reader :id, :key, :handler, :state, :attempts, :max_attempts, :run_at

    def self.from_info(info)
      new(info.id.to_s, info.key.to_s, info.handler.to_s, info.state.to_s,
          info.attempts.to_i, info.max_attempts.to_i, info.run_at.to_i)
    end

    def initialize(id, key, handler, state, attempts, max_attempts, run_at)
      @id = id
      @key = key
      @handler = handler
      @state = state
      @attempts = attempts
      @max_attempts = max_attempts
      @run_at = run_at
    end
  end
end
