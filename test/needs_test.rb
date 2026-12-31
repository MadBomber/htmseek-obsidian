# frozen_string_literal: true

require_relative "obsidian_case" # loads the library, and with it that of the files plugin
require "support/alone" # of the application: its test folder is where Ruby looks in a run of its tests

# A vault is read by what the files plugin reads a folder with
class ObsidianNeedsTest < Minitest::Test
  HERE = File.expand_path("..", __dir__)

  # Alone starts a process without Bundler, which finds no gem by its name: it is given the folder of the
  # files plugin. This process knows it by the library that it has loaded, and not by where Ruby looks now:
  # a test of the application that loads other plugins takes the gems of the bundle away from there
  #
  # @param loaded [Array<String>] the files that Ruby has loaded
  # @return [String] the folder of the files plugin whose library this process has loaded
  def files(loaded = $LOADED_FEATURES)
    library = loaded.find { it.end_with?("/lib/htmseek/files.rb") } or flunk "The library of htmseek-files is not loaded"
    File.expand_path("../../..", library)
  end

  def test_the_folder_of_the_files_plugin_is_three_above_its_library
    assert_equal "/gems/htmseek-files-1", files([ "/gems/rake/lib/rake.rb", "/gems/htmseek-files-1/lib/htmseek/files.rb" ])
    assert File.exist?(File.join(files, "lib/htmseek-files.rb")), files
  end

  # The sentence is the application's and is tested there, so only what it has to name is asked
  def test_without_the_files_plugin_the_application_does_not_start_and_says_what_to_install
    said = Alone.start(HERE)

    assert said.start_with?("refused: "), said
    assert_includes said, "htmseek-obsidian needs the plugin files"
    assert_includes said, "htmseek-files"
  end

  def test_with_it_the_application_starts_whichever_is_named_first
    assert_equal "core files obsidian", Alone.start(HERE, files)
    assert_equal "core files obsidian", Alone.start(files, HERE)
  end

  def test_the_library_of_the_files_plugin_is_required_by_its_name
    library = File.read(File.join(HERE, "lib/htmseek/obsidian.rb"))

    assert_includes library, %(require "htmseek/files"\n)
    refute_match(%r{require_relative "\.\./}, library)
  end

  def test_the_gem_depends_on_the_gem_of_the_files_plugin
    spec = Gem::Specification.load(File.join(HERE, "htmseek-obsidian.gemspec"))

    assert_includes spec.runtime_dependencies.map(&:name), "htmseek-files"
  end
end
