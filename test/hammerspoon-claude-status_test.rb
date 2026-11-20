# frozen_string_literal: true

require 'minitest/autorun'
require 'tmpdir'
require 'open3'
require 'rbconfig'

class HammerspoonClaudeStatusTest < Minitest::Test
  def setup
    @dir = Dir.mktmpdir('claude-status-test')
    @helper = File.expand_path('../bin/hammerspoon-claude-status', __dir__)
    File.write(File.join(@dir, 'osascript'), <<~RUBY)
      #!#{RbConfig.ruby}
      STDIN.read
      if ENV['TEST_ERROR']
        warn ENV['TEST_ERROR']
        exit 1
      elsif ['true', 'false'].include?(ARGV.last)
        puts ENV['TEST_TABS'] if ENV['TEST_TABS']
      else
        warn ENV['TEST_BADGE'] if ENV['TEST_BADGE']
      end
    RUBY
    File.chmod(0o755, File.join(@dir, 'osascript'))
  end

  def teardown
    FileUtils.remove_entry(@dir)
  end

  def run_helper(*args, **env)
    Open3.capture3({ 'PATH' => "#{@dir}:#{ENV['PATH']}" }.merge(env), RbConfig.ruby, @helper, *args)
  end

  def test_existing_badge_output
    stdout, stderr, status = run_helper('TEST_BADGE' => '3')
    assert_equal 0, status.exitstatus
    assert_equal "3\n", stdout
    assert_empty stderr
  end

  def test_existing_no_badge_output
    stdout, stderr, status = run_helper('--app', 'Slack')
    assert_equal 1, status.exitstatus
    assert_equal "none\n", stdout
    assert_empty stderr
  end

  def test_ghostty_alerts_preserve_individual_tab_ids
    stdout, stderr, status = run_helper('--app', 'Ghostty', 'TEST_TABS' => "tab-one\ntab-two")
    assert_equal 0, status.exitstatus
    assert_equal "tab-one\ntab-two\n", stdout
    assert_empty stderr
  end

  def test_ghostty_without_alerts
    stdout, stderr, status = run_helper('--app', 'Ghostty')
    assert_equal 1, status.exitstatus
    assert_equal "none\n", stdout
    assert_empty stderr
  end

  def test_ghostty_focus_succeeds_without_an_alert
    stdout, stderr, status = run_helper('--app', 'Ghostty', '--focus')
    assert_equal 0, status.exitstatus
    assert_empty stdout
    assert_empty stderr
  end

  def test_ghostty_error_is_not_a_quiet_terminal
    stdout, stderr, status = run_helper('--app', 'Ghostty', 'TEST_ERROR' => 'Automation denied')
    assert_equal 2, status.exitstatus
    assert_empty stdout
    assert_equal "Automation denied\n", stderr
  end

  def test_badge_error_is_not_a_badge
    stdout, stderr, status = run_helper('TEST_ERROR' => 'Accessibility denied')
    assert_equal 2, status.exitstatus
    assert_empty stdout
    assert_equal "Accessibility denied\n", stderr
  end
end
