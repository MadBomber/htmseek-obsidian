# frozen_string_literal: true

require_relative "obsidian_case"

class ObsidianVaultTest < Minitest::Test
  include VaultCase

  # What stands in for the program that reads PDFs
  class Pdf
    def available? = true
    def text(_io) = "Seeds of ferns.".b
  end

  KEYS = [
    "Empty.md", "Garden/Deep/Way out.md", "Garden/Ferns.md", "Garden/Index.md", "Garden/Planting plan.md", "Home.md",
    "Kitchen/Index.md", "attachments/seed list.pdf", "Über uns/Größe.md", "中文/笔记.md"
  ].freeze

  def vault(path = FIXTURE, **options) = Vault.new(path, pdftotext: Pdf.new, templates: "Templates", **options)

  def keys(listing) = listing.files.map(&:key).sort

  def stamps(vault) = vault.listing.files.to_h { [ it.key, it.stamp ] }

  def test_what_is_listed_and_what_is_left_out
    listing = vault.listing

    assert_equal KEYS, keys(listing)
    assert listing.complete
    assert_equal KEYS.size + 1, keys(vault(templates: "").listing).size
  end

  def test_a_note_with_links_of_all_kinds
    page = vault.read("Home.md")

    assert_equal "Home", page.title
    assert_equal [ [ "Garden/Ferns.md", "link" ], [ "Kitchen/Index.md", "link" ], [ "Über uns/Größe.md", "link" ],
                   [ "中文/笔记.md", "link" ], [ "Garden/Planting plan.md", "link" ], [ "attachments/seed list.pdf", "embed" ],
                   [ "Garden/Ferns.md", "embed" ], [ "Not yet written.md", "link" ] ], page.links.map(&:to_a)
    assert_equal %w[garden Projekt/Größe], page.tags
    assert_equal %w[中文], page.left_out
    assert_equal [ "Ann Lee" ], page.authors
    assert_equal [ "status: growing" ], page.properties
    assert_includes page.text, "The ferns and the kitchen, Größe, 笔记 > Seeds and [the plan]".sub("[the plan]", "the plan")
    assert_includes page.text, "`[[Code]]`"
    refute_includes page.text, "fern photo"
  end

  def test_two_notes_of_one_name_are_told_apart_by_where_the_link_is
    assert_equal [ "Garden/Index.md" ], vault.read("Garden/Ferns.md").links.map(&:to)
    assert_equal [ "Garden/Ferns.md" ], vault.read("Kitchen/Index.md").links.map(&:to)
  end

  def test_paths_out_of_the_vault_lead_nowhere
    assert_empty vault.read("Garden/Deep/Way out.md").links
  end

  def test_a_pdf_is_read_as_the_files_plugin_reads_it
    assert_equal [ "seed list", "Seeds of ferns." ], vault.read("attachments/seed list.pdf").to_h.values_at(:title, :text)
  end

  def test_nothing_that_is_left_out_is_read
    [ ".obsidian/app.json", ".trash/Old.md", "Templates/Daily note.md", "templates/Daily note.md", "Board.canvas",
      "attachments/fern photo.png", "Sketch.excalidraw.md", "../obsidian_case.rb", "Nothing.md" ].each do |key|
      assert_raises(Htmseek::Files::Missing, key) { vault.read(key) }
    end
  end

  def test_an_empty_note_and_a_binary_one_have_nothing_to_keep
    write("a.md", "")
    write("b.md", "\0\0\0\0x")

    %w[a.md b.md].each { |key| assert_raises(Htmseek::Files::Nothing, key) { vault(dir).read(key) } }
  end

  def test_a_link_out_of_the_folder_is_not_followed
    write("a.md", "[[secret]]")
    File.symlink(File.join(FIXTURE, "Home.md"), File.join(dir, "secret.md"))

    assert_equal %w[a.md], keys(vault(dir).listing)
    assert_raises(Htmseek::Files::Missing) { vault(dir).read("secret.md") }
  end

  def test_a_name_in_the_other_way_of_writing_umlauts_is_found
    write("Gro\u0308ße.md")
    write("a.md", "[[Größe]]")

    assert_equal [ "Gro\u0308ße.md" ], vault(dir).read("a.md").links.map(&:to)
  end

  def test_the_stamp_stays_until_a_name_leads_elsewhere
    write("a.md", "[[Later]]")
    before = stamps(vault(dir))

    assert_equal before, stamps(vault(dir))

    write("Later.md")
    assert_equal before["a.md"], stamps(vault(dir))["a.md"], "the link already leads to Later.md"

    File.delete(File.join(dir, "Later.md"))
    write("sub/Later.md")
    refute_equal before["a.md"], stamps(vault(dir))["a.md"]
  end

  def test_the_stamp_changes_with_the_note_and_with_the_keys_that_are_asked_for
    write("a.md", "one")
    before = stamps(vault(dir))["a.md"]

    refute_equal before, stamps(vault(dir, properties: "rating"))["a.md"]
    write("a.md", "three")
    refute_equal before, stamps(vault(dir))["a.md"]
  end

  def test_what_was_written_down_saves_reading_a_note_again
    write("a.md", "[[Later]]")
    first = vault(dir).listing.files.first
    known = { "a.md" => first.memo }
    again = vault(dir).tap { |vault| def vault.links_in(_key) = raise("read again") }

    assert_equal first, again.listing(known:).files.first
  end

  def test_what_was_written_down_is_of_no_use_once_the_note_has_changed
    write("a.md", "[[One]]")
    known = { "a.md" => vault(dir).listing.files.first.memo }
    write("a.md", "[[One]] [[Two]]")

    assert_equal %w[One Two], vault(dir).listing(known:).files.first.memo["t"]
  end

  def test_a_memo_stays_small_or_is_none
    write("a.md", (1..400).map { "[[A rather long name of a note #{it}]]" }.join(" "))

    assert_nil vault(dir).listing.files.first.memo
  end

  def test_a_file_that_may_not_be_read_is_in_doubt
    path = write("a.md")
    File.chmod(0o000, path)
    skip "root reads all" if Process.uid.zero?

    assert_equal "it may not be read", vault(dir).listing.files.first.doubt
  ensure
    File.chmod(0o644, path)
  end

  def test_a_folder_that_is_not_there
    assert_raises(Htmseek::Files::NoFolder) { vault(File.join(dir, "gone")).listing }
  end
end
