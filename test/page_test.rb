# frozen_string_literal: true

require_relative "obsidian_case"

class ObsidianPageTest < Minitest::Test
  include VaultCase

  INDEX = [ "a/Note.md", "a/Ferns.md", "Moss.md" ].freeze

  def page(text, key: "a/Note.md") = Page.from(text, key:, index: Index.new(INDEX))

  def links(text) = page(text).links.map(&:to_a)

  def test_links_lead_to_keys
    text = "[[Ferns]] [[ferns|again]] ![[Moss]] [m](Moss.md) [[Later]] [[Ferns#x]]"

    assert_equal [ [ "a/Ferns.md", "link" ], [ "Moss.md", "embed" ], [ "Moss.md", "link" ], [ "Later.md", "link" ] ], links(text)
  end

  def test_no_link_to_itself_to_a_picture_or_out_of_the_vault
    assert_empty links("[[Note]] [[#Here]] ![[x.png]] [[/etc/passwd]] ![[../../x]] [x](../../Moss.md)")
    assert_equal [ [ "Moss.md", "link" ] ], links("[[../Moss]] [x](../Moss.md)")
  end

  def test_the_head_is_no_part_of_the_text_and_holds_no_links_or_tags
    read = page("---\nrelated: '[[Moss]]'\nnote: '#no'\ntags: [kept]\n---\nBody.")

    assert_equal [ "Body.", [], %w[kept] ], [ read.text, read.links, read.tags ]
  end

  def test_the_title_is_the_file_s_name_unless_the_head_says_another
    assert_equal "Note", page("# Something else\nBody.").title
    assert_equal "# Something else\nBody.", page("# Something else\nBody.").text
    assert_equal "Body.", page("# Note\nBody.").text
    assert_equal "Other", page("---\ntitle: Other\n---\n# Other\nBody.").title
  end

  def test_tags_of_head_and_text_once_each
    read = page("---\ntags: Projekt\n---\n#projekt #a/b #中文 #123")

    assert_equal %w[Projekt a/b 中文], read.tags
  end

  def test_the_text_is_written_as_it_is_read
    assert_equal "See the ferns. #tag", page("See [[Ferns|the ferns]]. #tag %%[[Moss]]%%").text
  end

  def test_the_names_that_a_text_links_to
    assert_equal [ "Ferns", "Moss.md", "x.png" ], Page.targets("---\na: '[[No]]'\n---\n[[Ferns]] [[Ferns|b]] [m](Moss.md) [[#h]] ![[x.png]]")
  end

  def test_a_file_that_is_no_note
    note = Htmseek::Files::Note.from("Words of a PDF.", name: "paper.pdf", markdown: false)
    read = Page.of_file(note)

    assert_equal [ "paper", "Words of a PDF.", [], [] ], [ read.title, read.text, read.links, read.tags ]
  end

  def test_a_big_note_full_of_signs_takes_no_long_time
    text = "[[a]] [b](c.md) #d `e ^f [[ %% <!-- [ ( " * 20_000
    started = Process.clock_gettime(Process::CLOCK_MONOTONIC)
    page(text)

    assert_operator Process.clock_gettime(Process::CLOCK_MONOTONIC) - started, :<, 10
  end

  def test_the_title_of_the_file_s_name_is_cleaned_as_the_files_plugin_cleans_one
    assert_equal [ "A b", 300 ], [ page("Body.", key: "a/A\u0007 \t b.md").title, page("Body.", key: "#{"x" * 400}.md").title.length ]
  end

  def test_an_address_with_a_line_s_end_in_it_is_no_link
    assert_empty links("[x](a%0Ab.md) [y](a%00b.md)")
  end
end
