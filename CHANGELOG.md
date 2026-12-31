# Changelog

## Unreleased

- `bin/strict` refuses new dynamic calls when the gem is compiled. The gem's behavior does not change.
- Needs Ruby 3.4 or later. Ruby 3.2 has reached the end of its life, and 3.3 does in March 2027.

## [0.1.2] - 2026-12-31

- The gem's files have no `# frozen_string_literal: true`: run Ruby with `--enable-frozen-string-literal` to freeze string literals, as Spinel does.

## [0.1.1] - 2026-12-29

- Needs Road 0.17.1 or later. 0.1.0 accepted only Road 0.16, so Bundler refused it beside a newer one.

## [0.1.0] - 2026-12-28

- Mount a Road jobs dashboard behind the host’s authorization check.
- Inspect SpinJobs and SpinKick queues, and retry or dismiss failed jobs with CSRF protection.
- Show only the capabilities of the selected queue and keep job payloads and full error messages private.
