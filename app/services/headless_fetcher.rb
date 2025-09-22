# frozen_string_literal: true
require "open3"
require "timeout"

class HeadlessFetcher
  # Returns rendered HTML string, or nil on failure/timeout.
  # On Windows, a stuck browser launch can block forever — so we kill it after timeout_sec.
  def self.get_rendered_html(url, timeout_sec: 20)
    cmd = %W[node ./script/render.js #{url}]
    html = +""
    err  = +""
    pid  = nil

    begin
      Timeout.timeout(timeout_sec) do
        Open3.popen3(*cmd) do |stdin, stdout, stderr, wait_thr|
          pid = wait_thr.pid
          stdin.close

          # Read both streams concurrently so large output can't block.
          t_out = Thread.new { html << (stdout.read.to_s) }
          t_err = Thread.new { err  << (stderr.read.to_s) }
          t_out.join; t_err.join

          status = wait_thr.value
          if status.success? && !html.strip.empty?
            return html
          else
            Rails.logger.warn("[HeadlessFetcher] exit=#{status.exitstatus} stderr=#{err}")
            return nil
          end
        end
      end
    rescue Timeout::Error
      Rails.logger.warn("[HeadlessFetcher] timeout after #{timeout_sec}s; killing Node pid=#{pid}")
      begin
        Process.kill(9, pid) if pid
      rescue => kill_err
        Rails.logger.warn("[HeadlessFetcher] kill error: #{kill_err.class} #{kill_err.message}")
      end
      nil
    rescue => e
      Rails.logger.warn("[HeadlessFetcher] exception=#{e.class} #{e.message}")
      nil
    end
  end
end
