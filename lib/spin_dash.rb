# frozen_string_literal: true

require "road/session"
require_relative "spin_dash/version"
require_relative "spin_dash/job"
require_relative "spin_dash/views"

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
    MESSAGES = {
      "retried" => "Job queued for retry.",
      "dismissed" => "Job dismissed.",
      "changed" => "This job is no longer failed or is no longer available."
    }.freeze

    before do
      halt 503, "Dashboard unavailable" unless SpinDash.configured?
      halt 403, "Forbidden" unless SpinDash.allowed?
    end

    after { set_header "cache-control", "no-store" }

    get "/" do
      # Query-only links preserve the current mount prefix.
      queue = SpinDash.adapter
      list_done = queue.list_done?
      id = query["id"]
      state = query["state"]
      if id
        job = queue.info(id)
        halt 404, "Job is no longer available" unless job

        csrf = job.state == "failed" && current_csrf_token ? csrf_tag : ""
        html Views.detail(job, list_done, queue.dismiss_note?, csrf)
      elsif state
        halt 404, "Queue state is unavailable" unless Views::LABELS.key?(state) && (state != "done" || list_done)

        notice = MESSAGES.fetch(query["result"].to_s, "")
        html Views.list(state, queue.list(state), list_done, notice)
      else
        html Views.overview(queue.counts, list_done)
      end
    end

    post "/" do
      halt 403, "Invalid CSRF token" unless current_csrf_token
      verify_csrf!

      queue = SpinDash.adapter
      id = form["id"]
      halt 400, "Job id is required" if id.nil? || id.empty?

      result = case form["operation"]
               when "retry"
                 queue.retry_failed(id) ? "retried" : "changed"
               when "dismiss"
                 queue.dismiss(id, form["note"].to_s) ? "dismissed" : "changed"
               else
                 halt 400, "Unknown job operation"
               end
      redirect "?state=failed&result=#{result}", 303
    end
  end
end
