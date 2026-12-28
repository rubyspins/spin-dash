# frozen_string_literal: true

module SpinDash
  LIMIT = 50

  class Job
    attr_reader :id, :key, :handler, :state, :attempts, :max_attempts, :run_at

    def initialize(info)
      @id = info.id.to_s
      @key = info.key.to_s
      @handler = info.handler.to_s
      @state = info.state.to_s
      @attempts = Integer(info.attempts)
      @max_attempts = Integer(info.max_attempts)
      @run_at = Integer(info.run_at)
    end
  end
end
