# frozen_string_literal: true

require "minitest/autorun"
require "fileutils"
require "tmpdir"
# The library of the files plugin, which a vault is read with, is required by its name. A test that needs no Rails
# has no plugins loaded: Ruby finds the library because htmseek-files is a gem of the application's bundle, or in
# the lib folder of a checkout of it that RUBYLIB names before (README.md, "Tests")
require_relative "../lib/htmseek/obsidian"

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

  # The vault that is kept beside the tests may lie in the application, which is never read, and no test changes it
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
