# frozen_string_literal: true

require_relative "obsidian_case"

class ObsidianTagsTest < Minitest::Test
  include VaultCase

  def inline(text) = Tags.inline(Mask.of(text).text)

  def test_tags_of_a_text
    assert_equal %w[tag nested/tag y1984 Projekt/Größe 中文 a-b_c], inline("#tag and #nested/tag.\n#y1984, #Projekt/Größe #中文 (no) #a-b_c!")
    assert_equal %w[in-a-heading todo], inline("## Plan #in-a-heading\n- [ ] #todo")
  end

  def test_what_is_no_tag
    [ "#123", "#2026/01", "# Heading", "## Heading", "a#b", "(#anchor)", "http://x.org/#part", "`#code`", "```\n#code\n```",
      "%%#comment%%", "\\#no", "[[Note #x]]", "[[Note#Heading]]", "[words #x](a.md)", "[x](#part)", "<http://x.org/ #a>", "#" ]
      .each { assert_empty inline(it), it }
  end

  def test_folding
    {
      "Projekt/Größe" => "projekt:grosse", "tag" => "tag", "a_b/C-d" => "a-b:c-d", "Søren/Łódź/æ" => "soren:lodz:ae",
      "café" => "cafe", "projekt/中文" => "projekt", "projekt//x/" => "projekt:x", "--x--" => "x"
    }.each { |name, path| assert_equal path, Tags.fold(name), name }
  end

  def test_a_tag_that_folds_to_nothing
    [ "中文", "中文/notes", "🌱", "_", "-/-" ].each { assert_nil Tags.fold(it), it }
  end

  def test_each_once_as_first_written_and_what_is_left_out
    kept, left = Tags.sorted([ "Projekt", "projekt", "中文", "a/b", "中文", "x" * 200 ])

    assert_equal %w[Projekt a/b], kept
    assert_equal %w[中文], left
  end

  def test_the_tags_of_the_head
    assert_equal %w[a b/c d], Tags.of_head({ "tags" => "a, #b/c d" })
    assert_equal %w[a b], Tags.of_head({ "tags" => [ "a" ], "tag" => "#b" })
    assert_equal [], Tags.of_head({ "tags" => [ 2026, "12" ] })
  end

  def test_no_more_than_the_most
    assert_equal Tags::MOST, Tags.sorted((1..500).map { "t#{it}" }).first.size
  end
end
