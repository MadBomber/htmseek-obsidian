# frozen_string_literal: true

require_relative "obsidian_case"

class ObsidianMaskTest < Minitest::Test
  include VaultCase

  # @return [String] the text with a dot for each byte that is masked
  def seen(text) = Mask.of(text).text.tr("\u0001", ".")

  def test_fenced_code_is_masked_to_the_end_of_its_fence
    assert_equal "a\n...\n.....\n...\nb", seen("a\n```\n[[x]]\n```\nb")
    assert_equal "....\n...\n.....\n....\nb", seen("````\n```\n[[x]]\n````\nb")
    assert_equal ".....\n...\n.....\nb", seen("> ~~~\n> x\n> ~~~\nb")
  end

  def test_a_fence_that_is_not_closed_reaches_to_the_end
    assert_equal "a\n...\n.....", seen("a\n```\n[[x]]")
  end

  def test_three_ticks_within_a_line_are_no_fence
    assert_equal "....... [[x]]", seen("```a``` [[x]]")
  end

  def test_indented_code_after_a_blank_line_is_masked_but_not_what_a_list_goes_on_with
    assert_equal "a\n\n.........\nb", seen("a\n\n    [[x]]\nb")
    assert_equal "- a\n\n    [[x]]", seen("- a\n\n    [[x]]")
    assert_equal "a\n    [[x]]", seen("a\n    [[x]]")
  end

  def test_inline_code_is_masked_within_one_paragraph
    assert_equal "a ....... b", seen("a `[[x]]` b")
    assert_equal ".......... c", seen("`` a ` b`` c")
    assert_equal "a ` b\n\nc ` d", seen("a ` b\n\nc ` d")
    assert_equal "\\` [[x]] \\`", seen("\\` [[x]] \\`")
  end

  def test_comments_are_masked_and_told_as_hidden
    text = "a %%[[x]]%% b <!-- #y\n\nz --> c"
    mask = Mask.of(text)

    assert_equal [ "%%[[x]]%%", "<!-- #y\n\nz -->" ], mask.hidden.map { |from, to| text.byteslice(from...to) }
    refute_match(/x|y|z/, mask.text)
  end

  def test_a_comment_that_is_not_closed_is_text
    assert_equal "50%% of <!-- it", seen("50%% of <!-- it")
  end

  def test_a_comment_sign_in_code_begins_no_comment
    assert_equal ".... a %%", seen("`%%` a %%")
  end

  def test_the_mask_has_as_many_bytes_as_the_text
    text = "ä `Größe` 中 %%é%%"

    assert_equal text.bytesize, Mask.of(text).text.bytesize
    assert_predicate Mask.of(text).text, :valid_encoding?
  end

  def test_many_signs_that_close_nothing_take_no_long_time
    text = "`a ``b <!-- %" * 20_000
    started = Process.clock_gettime(Process::CLOCK_MONOTONIC)
    Mask.of(text)

    assert_operator Process.clock_gettime(Process::CLOCK_MONOTONIC) - started, :<, 3
  end

  def test_of_the_signs_only_their_places_are_kept_and_one_text_for_all_that_are_alike
    signs = Mask::Signs.new(("` " * 1000).b)

    assert_equal [ 1, 1000 ], [ signs.instance_variable_get(:@signs).uniq(&:object_id).size, signs.each.to_a.size ]
    assert_equal [ [ "`", 0 ], [ "`", 2 ] ], signs.each.first(2)
  end
end
