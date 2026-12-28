# frozen_string_literal: true

require_relative "obsidian_case"

class ObsidianHeadTest < Minitest::Test
  include VaultCase

  def head(meta, properties: Head::PROPERTIES) = Head.of(meta, properties:)

  def test_dates_authors_and_aliases
    read = head({ "date" => "2026-02-03", "created" => Date.new(2026, 1, 2), "author" => "[[people/Ann Lee]]",
                  "authors" => [ "Bo Ek", "Ann Lee" ], "aliases" => [ "Farn", "Fern [[x|y]]" ] })

    assert_equal [ Date.new(2026, 2, 3), Date.new(2026, 1, 2) ], [ read.date, read.created ]
    assert_equal [ "Ann Lee", "Bo Ek" ], read.authors
    assert_equal [ "Farn", "Fern y" ], read.aliases
  end

  def test_the_day_it_was_created_is_its_date_when_there_is_no_other
    assert_equal Date.new(2026, 1, 2), head({ "created" => "2026-01-02" }).date
    assert_nil head({ "created" => "soon" }).date
    assert_nil head({}).created
  end

  def test_the_alias_of_one_and_a_title
    read = head({ "alias" => "Farn", "title" => "All about [[Ferns]]" })

    assert_equal [ [ "Farn" ], "All about Ferns" ], [ read.aliases, read.title ]
    assert_nil head({ "title" => { "a" => 1 } }).title
  end

  def test_named_keys_become_properties
    read = head({ "status" => "draft", "type" => %w[book note], "rating" => 5, "done" => false, "secret" => "x",
                  "project" => { "a" => 1 } }, properties: %w[status type rating done project missing])

    assert_equal [ "status: draft", "type: book", "type: note", "rating: 5", "done: false" ], read.properties
  end

  def test_the_keys_of_a_setting_are_added_to_the_fixed_ones
    assert_equal Head::PROPERTIES + %w[rating source], Head.keys("Rating, source, status,")
    assert_equal Head::PROPERTIES, Head.keys("")
    assert_equal Head::PROPERTIES.size + Head::MOST_KEYS, Head.keys((1..100).map { "k#{it}" }.join(",")).size
  end

  def test_values_are_not_trusted
    read = head({ "title" => "t" * 1000, "aliases" => (1..100).map { "a#{it}" }, "status" => "s" * 1000 })

    assert_equal Head::LONGEST, read.title.length
    assert_equal Head::MOST, read.aliases.size
    assert_equal Head::LONGEST, read.properties.first.length
  end
end
