# frozen_string_literal: true

require_relative "obsidian_case"

class ObsidianReadableTest < Minitest::Test
  include VaultCase

  def readable(text)
    mask = Mask.of(text)
    Readable.text(text, mask, Reference.all(text, mask.text))
  end

  def test_wikilinks_become_words
    {
      "[[Note|alias]]"         => "alias",
      "[[Note]]"               => "Note",
      "[[folder/Note.md]]"     => "Note",
      "[[Note#Heading]]"       => "Note > Heading",
      "[[Note#^block]]"        => "Note",
      "[[#Heading]]"           => "Heading",
      "[[Version 1.2]]"        => "Version 1.2",
      "![[Note]]"              => "Note",
      "![[paper.pdf]]"         => "paper.pdf",
      "![[picture.png]]"       => "",
      "![[picture.png|300]]"   => "",
      "![[picture.png|300x20]]" => "",
      "![[picture.png|A fern]]" => "A fern",
      "[words](Other%20Note.md)" => "words",
      "[](Other%20Note.md)"    => "Other Note",
      "[x](https://example.org)" => "[x](https://example.org)",
      "![x](picture.png)"      => "![x](picture.png)"
    }.each { |text, shown| assert_equal "a #{shown} b", readable("a #{text} b"), text }
  end

  def test_code_stays_as_it_is_and_comments_go
    assert_equal "`[[a]]` b  c\n```\n[[d]]\n```", readable("`[[a]]` b %%[[x]]%% c\n```\n[[d]]\n```")
  end

  def test_the_names_of_blocks_go
    assert_equal "A line.\nTwo 2^10 and\n", readable("A line. ^abc-1\nTwo 2^10 and\n^def")
  end

  def test_words_of_a_value
    assert_equal "Ann Lee and Bo", Readable.plain("[[people/Ann Lee]] and [[Bo Ek|Bo]]")
  end
end
