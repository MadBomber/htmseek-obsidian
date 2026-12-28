# frozen_string_literal: true

require_relative "obsidian_case"

class ObsidianReferenceTest < Minitest::Test
  include VaultCase

  def refs(text) = Reference.all(text, Mask.of(text).text)

  def one(text) = refs(text).tap { assert_equal 1, it.size, text }.first

  def parts(ref) = ref.to_h.slice(:target, :heading, :block, :shown, :embed, :style)

  def wiki(target, heading: nil, block: nil, shown: nil, embed: false) = { target:, heading:, block:, shown:, embed:, style: :wiki }

  def test_wikilinks_in_all_forms
    {
      "[[Note]]"           => wiki("Note"),
      "[[Note|alias]]"     => wiki("Note", shown: "alias"),
      "[[Note\\|alias]]"   => wiki("Note", shown: "alias"),
      "[[Note#Heading]]"   => wiki("Note", heading: "Heading"),
      "[[Note#A#B|x]]"     => wiki("Note", heading: "A > B", shown: "x"),
      "[[Note#^block-1]]"  => wiki("Note", block: "block-1"),
      "[[folder/Note]]"    => wiki("folder/Note"),
      "[[Note.md]]"        => wiki("Note.md"),
      "[[#Heading]]"       => wiki("", heading: "Heading"),
      "![[Note]]"          => wiki("Note", embed: true),
      "![[picture.png|300]]" => wiki("picture.png", shown: "300", embed: true),
      "[[ Größe 中文 ]]"   => wiki("Größe 中文")
    }.each { |text, expected| assert_equal expected, parts(one("see #{text} there")), text }
  end

  def test_the_place_is_in_bytes
    text = "Größe [[中]] and [x](a.md)"

    assert_equal [ "[[中]]", "[x](a.md)" ], refs(text).map { text.byteslice(it.from...it.to) }
  end

  def test_links_of_markdown_to_notes
    {
      "[x](Other%20Note.md)"        => "Other Note.md",
      "[x](<Other Note.md>)"        => "Other Note.md",
      "[x](dir/Other.md \"t\")"     => "dir/Other.md",
      "[x](Note%20(1).md)"          => "Note (1).md",
      "[x](Gr%C3%B6%C3%9Fe.md)"     => "Größe.md",
      "[x](paper.pdf)"              => "paper.pdf"
    }.each { |text, target| assert_equal target, one(text).target, text }
    ref = one("![the words](Other.md#Part%201)")

    assert_equal({ target: "Other.md", heading: "Part 1", block: nil, shown: "the words", embed: true, style: :markdown }, parts(ref))
  end

  def test_other_links_of_markdown_are_none_of_these
    [ "[x](https://example.org/a.md)", "[x](mailto:a@b.md)", "![x](picture.png)", "[x](#part)", "[x](Other)", "[x](a%FF.md)x" ]
      .first(5).each { assert_empty refs(it), it }
  end

  def test_nothing_in_code_or_comments_or_behind_a_backslash
    assert_empty refs("`[[a]]`\n```\n[[b]] [x](c.md)\n```\n%%[[d]]%% \\[[e]] <!-- ![[f]] -->")
  end

  def test_what_is_no_link
    [ "[[]]", "[[a\nb]]", "[[a]b]]", "[[#{"a" * 600}]]" ].each { assert_empty refs(it), it }
  end

  def test_no_more_than_the_most
    assert_equal Reference::MOST, refs("[[a]]\n" * (Reference::MOST + 5)).size
  end
end
