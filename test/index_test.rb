# frozen_string_literal: true

require_relative "obsidian_case"

class ObsidianIndexTest < Minitest::Test
  include VaultCase

  KEYS = [ "Note.md", "a/Twin.md", "b/Twin.md", "b/deep/Twin.md", "work/Only Here.md", "work/plans/Note.md",
           "Über uns/Größe.md", "中文/笔记.md", "files/paper.pdf", "Version 1.2.md", "x/a/Page.md", "Page/sub.md" ].freeze

  def index = @index ||= Index.new(KEYS)

  def resolve(target, from: "Note.md") = index.resolve(target, from:)

  def test_a_name_is_found_wherever_it_is
    assert_equal "work/Only Here.md", resolve("Only Here")
    assert_equal "work/Only Here.md", resolve("Only Here.md")
    assert_equal "中文/笔记.md", resolve("笔记")
    assert_equal "Version 1.2.md", resolve("Version 1.2")
    assert_equal "files/paper.pdf", resolve("paper.pdf")
  end

  def test_case_and_the_way_an_umlaut_is_written_do_not_matter
    assert_equal "Über uns/Größe.md", resolve("GRÖßE".downcase.capitalize)
    assert_equal "Über uns/Größe.md", resolve("über uns/größe")
    assert_equal "Über uns/Größe.md", resolve("Gro\u0308ße")
  end

  def test_the_exact_path_counts_first
    assert_equal "Note.md", resolve("note", from: "work/plans/x.md")
    assert_equal "b/deep/Twin.md", resolve("b/deep/Twin")
  end

  def test_then_the_one_beside_the_note
    assert_equal "b/Twin.md", resolve("Twin", from: "b/x.md")
  end

  def test_then_the_shortest_path
    assert_equal "a/Twin.md", resolve("Twin")
    assert_equal "b/deep/Twin.md", resolve("deep/Twin")
    assert_equal "a/Twin.md", resolve("Twin", from: "work/x.md")
  end

  def test_of_two_that_are_equally_short_the_one_below_the_note_s_folder
    index = Index.new([ "a/one/N.md", "b/two/N.md" ])

    assert_equal "b/two/N.md", index.resolve("N", from: "b/x.md")
    assert_equal "a/one/N.md", index.resolve("N", from: "x.md")
  end

  def test_a_folder_in_the_name_must_be_whole
    assert_equal "x/a/Page.md", resolve("a/Page")
    assert_equal "ge/Page.md", resolve("ge/Page")
  end

  def test_a_name_that_nobody_has_leads_to_the_key_it_may_get
    assert_equal "Later.md", resolve("Later")
    assert_equal "new/Later.md", resolve("new/Later.md")
    assert_equal "Later.pdf", resolve("Later.pdf")
  end

  def test_no_path_out_of_the_vault
    [ "../Note", "a/../../Note", "/etc/passwd", "/Note", "a/./../../b", "C:\\x", "a\\b", "~/x", "a\0b" ].each { assert_nil resolve(it), it }
  end

  def test_a_path_that_goes_up_is_counted_from_the_note
    assert_equal "Note.md", resolve("../Note", from: "work/x.md")
    assert_equal "a/Twin.md", resolve("../a/Twin.md", from: "b/x.md")
    assert_equal "work/plans/Later.md", resolve("../plans/Later", from: "work/deep/x.md")
    assert_nil resolve("../../Note", from: "work/x.md")
    assert_nil resolve("../picture.png", from: "work/x.md")
  end

  def test_what_is_no_document
    [ "picture.png", "film.MP4", "board.canvas", "files/sound.mp3", "" ].each { assert_nil resolve(it), it }
  end

  def test_a_dot_and_a_slash_mean_beside_the_note
    assert_equal "b/Twin.md", resolve("./Twin", from: "b/x.md")
  end
end
