# frozen_string_literal: true

require_relative "obsidian_case"

# A vault is read by what the files plugin reads a folder with. What HTMseek makes of that, when the files plugin is
# not installed, is tested there with this plugin installed (test/plugins/installed/obsidian/needs_test.rb)
class ObsidianLibraryTest < Minitest::Test
  HERE = File.expand_path("..", __dir__)

  def test_the_library_of_the_files_plugin_is_required_by_its_name
    library = File.read(File.join(HERE, "lib/htmseek/obsidian.rb"))

    assert_includes library, %(require "htmseek/files"\n)
    refute_match(%r{require_relative "\.\./}, library)
  end
end
