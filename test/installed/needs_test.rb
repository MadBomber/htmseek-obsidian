# frozen_string_literal: true

require "htmseek/contracts/installed"
return unless Htmseek::Contracts::Installed.run?(__FILE__)

require "test_helper"
require "support/alone"

# A vault is read by what the files plugin reads a folder with. So the Obsidian plugin declares that it
# needs the files plugin, and this is what the application makes of that.
#
# The application is started in a process without Bundler, which finds no gem by its name: each
# plugin is named by the folder that it is loaded from here.
class ObsidianNeedsTest < ActiveSupport::TestCase
  def obsidian = Htmseek::Plugins.home("obsidian").to_s
  def files    = Htmseek::Plugins.home("files").to_s

  test "without the files plugin the application does not start and says what to install" do
    said = Alone.start(obsidian)

    assert_equal "refused: #{Htmseek::Plugins.lacking("htmseek-obsidian", "files")}", said
    assert_match "Install htmseek-files", said
  end

  # Alone it is refused for the library that it requires, before it registers: that says nothing about the declaration
  test "it declares that it needs the files plugin" do
    assert_equal %w[files], Htmseek.registry.plugin("obsidian").needs
  end

  test "with it the application starts whichever is named first" do
    assert_equal "core files obsidian", Alone.start(obsidian, files)
    assert_equal "core files obsidian", Alone.start(files, obsidian)
  end
end
