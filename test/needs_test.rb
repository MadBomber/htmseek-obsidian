# frozen_string_literal: true

require "minitest/autorun"
require_relative "../../support/alone"

# A vault is read by what the files plugin reads a folder with
class ObsidianNeedsTest < Minitest::Test
  def test_without_the_files_plugin_the_application_does_not_start_and_says_what_to_install
    assert_equal "refused: htmseek-obsidian needs the plugin files, which is not installed. " \
                 "Install htmseek-files where HTMSEEK_PLUGINS looks (plugins/ unless it is set), or take htmseek-obsidian out.",
                 Alone.start("plugins/obsidian")
  end

  def test_with_it_the_application_starts_whichever_is_named_first
    assert_equal "core files obsidian", Alone.start("plugins/obsidian", "plugins/files")
    assert_equal "core files obsidian", Alone.start("plugins/files", "plugins/obsidian")
  end

  def test_the_library_of_the_files_plugin_is_required_by_its_name
    library = File.read(File.join(Alone::ROOT, "plugins/obsidian/lib/htmseek/obsidian.rb"))

    assert_includes library, %(require "htmseek/files"\n)
    refute_match(%r{require_relative "\.\./}, library)
  end
end
