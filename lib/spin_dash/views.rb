# frozen_string_literal: true

require_relative "style"

module SpinDash
  module Views
    LABELS = { "pending" => "Waiting", "running" => "Running", "failed" => "Failed", "done" => "Finished" }.freeze

    def self.layout(title, selected, list_done, content)
      current = selected == "overview" ? ' aria-current="page"' : ""
      navigation = %(<a href="?"#{current}>Overview</a>)
      LABELS.each do |state, label|
        next if state == "done" && !list_done

        current = selected == state ? ' aria-current="page"' : ""
        navigation << %(<a href="?state=#{state}"#{current}>#{label}</a>)
      end
      <<~HTML
        <!doctype html>
        <html lang="en">
        <head>
          <meta charset="utf-8">
          <meta name="viewport" content="width=device-width, initial-scale=1">
          <title>#{Road.h(title)} · SpinDash</title>
          <style>#{STYLE}</style>
        </head>
        <body>
          <header><div><strong>SpinDash</strong><nav aria-label="Job queues">#{navigation}</nav></div></header>
          <main id="content"><h1>#{Road.h(title)}</h1>#{content}</main>
        </body>
        </html>
      HTML
    end

    def self.overview(counts, list_done)
      cards = +""
      LABELS.each do |state, label|
        count = Road.h(counts.fetch(state, 0))
        cards << if state == "done" && !list_done
                   "<li>Finished total<strong>#{count}</strong></li>"
                 else
                   %(<li><a href="?state=#{state}">#{label}<strong>#{count}</strong></a></li>)
                 end
      end
      layout("Job queues", "overview", list_done, %(<ul class="counts">#{cards}</ul>))
    end

    def self.list(state, jobs, list_done, notice)
      title = LABELS.fetch(state)
      message = notice.empty? ? "" : %(<p class="notice" role="status">#{Road.h(notice)}</p>)
      content = if jobs.empty?
                  "<p>No jobs in this queue.</p>"
                else
                  rows = +""
                  jobs.each do |job|
                    id = Road.query_component(job.id)
                    rows << %(<li><a href="?id=#{Road.h(id)}">#{Road.h(job.key)}</a>)
                    rows << %(<span class="meta">#{Road.h(job.handler)} · #{Road.h(job.attempts)}/#{Road.h(job.max_attempts)} attempts</span></li>)
                  end
                  %(<ul class="jobs">#{rows}</ul>)
                end
      layout(title, state, list_done, "#{message}<p>Showing up to the first #{LIMIT} jobs.</p>#{content}")
    end

    def self.detail(job, list_done, dismiss_note, csrf)
      fields = <<~HTML
        <dl class="panel">
          <dt>Key</dt><dd>#{Road.h(job.key)}</dd>
          <dt>Handler</dt><dd>#{Road.h(job.handler)}</dd>
          <dt>State</dt><dd>#{Road.h(LABELS.fetch(job.state, job.state))}</dd>
          <dt>Attempts</dt><dd>#{Road.h(job.attempts)} / #{Road.h(job.max_attempts)}</dd>
          <dt>Run at</dt><dd>#{Road.h(Time.at(job.run_at / 1000).utc.strftime("%Y-%m-%d %H:%M:%S UTC"))}</dd>
        </dl>
      HTML
      forms = job.state == "failed" ? actions(job.id, dismiss_note, csrf) : ""
      layout("Job ##{job.id}", "", list_done, fields + forms)
    end

    def self.actions(id, dismiss_note, csrf)
      return '<p class="notice">Enable Road sessions in the host app to retry or dismiss jobs.</p>' if csrf.empty?

      hidden = %(#{csrf}<input type="hidden" name="id" value="#{Road.h(id)}">)
      note = dismiss_note ? '<label for="note">Dismiss note (optional)</label><textarea id="note" name="note" rows="2"></textarea>' : ""
      <<~HTML
        <section class="panel actions" aria-labelledby="actions">
          <h2 id="actions">Failed job actions</h2>
          <form method="post" action="?">
            #{hidden}
            <button name="operation" value="retry">Retry job</button>
          </form>
          <form method="post" action="?">
            #{hidden}
            #{note}
            <button class="dismiss" name="operation" value="dismiss">Dismiss job</button>
          </form>
        </section>
      HTML
    end
  end
end
