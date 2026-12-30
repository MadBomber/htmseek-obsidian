# frozen_string_literal: true

require "minitest/autorun"
require "fileutils"
require "tmpdir"
# By itself this test has no plugins loaded: the library of the files plugin, which a vault is read
# with, is found as Htmseek::Plugins.load lets it be found (and as a gem will)
$LOAD_PATH.push(File.expand_path("../../../plugins/files/lib", __dir__)).uniq!
require_relative "../../../plugins/obsidian/lib/htmseek/obsidian"

# The vault that is kept beside the tests, and one of its own for a test
module VaultCase
  FIXTURE = File.join(__dir__, "vault")

  def self.included(test) = test.include(Htmseek::Obsidian)

  def teardown
    FileUtils.remove_entry(@dir) if @dir
    super
  end

  # @return [String] an empty folder, by its real path
  def dir = @dir ||= File.realpath(Dir.mktmpdir("htmseek-obsidian"))

  # The vault that is kept beside the tests lies in the application, which is never read
  #
  # @return [String] a copy of it
  def fixture = @fixture ||= File.join(dir, "fixture").tap { FileUtils.cp_r(FIXTURE, it) }

  # @return [String] the full path of what was written
  def write(key, content = "Some words.\n")
    File.join(dir, key).tap do |path|
      FileUtils.mkdir_p(File.dirname(path))
      File.binwrite(path, content)
    end
  end
end
