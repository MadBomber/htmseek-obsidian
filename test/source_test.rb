# frozen_string_literal: true

require_relative "source_case"

# A vault as a source: what a note gives the core, and what an odd or hostile vault does not get
class ObsidianSourceTest < Minitest::Test
  include VaultSourceCase

  def keys(source = source_of) = source.list.entries.map(&:key).sort

  def links(key, source = source_of) = document(key, source).links.map { [ it.to, it.kind ] }

  def test_a_folder_without_obsidian_s_own_is_no_vault
    write("a.md")
    source = source_of(dir)

    assert_match "no Obsidian vault", assert_raises(Htmseek::Unavailable) { source.list }.message
    assert_match "no folder", assert_raises(Htmseek::Unavailable) { source_of(File.join(dir, "gone")).list }.message
    assert_equal [ "Give the full path of a folder, such as /home/me/notes." ], Htmseek::Obsidian::Source.check("vault")
    assert_empty Htmseek::Obsidian::Source.check("/home/me/vault")
  end

  def test_what_a_note_gives
    read = document("Home.md", source_of(vault_at(fixture)))

    assert_equal [ "Home", Date.new(2026, 1, 2), [ "Ann Lee" ] ], [ read.title, read.date, read.people.map(&:name) ]
    assert_equal({ "property" => [ "status: growing" ], "aliases" => [ "Start" ], "created" => Date.new(2026, 1, 2) }, read.facets)
    assert_equal [ %w[obsidian_tags garden garden], %w[obsidian_tags Projekt/Größe Projekt/Größe], %w[obsidian_tags 中文 中文] ], read.terms.map { it.to_h.values }
    assert_includes read.links, Htmseek::Link.new(to: "Garden/Ferns.md", kind: "link")
    assert_includes read.links, Htmseek::Link.new(to: "attachments/seed list.pdf", kind: "embed")
    assert_includes read.text, "The ferns and the kitchen, Größe, 笔记 > Seeds and the plan."
    refute_match(/\[\[(?!Code|Fenced)/, read.text, "a link reads as its words, but in code")
    assert_equal "Garden", document("Garden/Ferns.md", source_of(vault_at(fixture))).facets["folder"]
  end

  def test_obsidian_s_own_files_the_trash_and_the_templates_are_no_documents
    listed = keys(source_of(vault_at(fixture)))

    assert_empty listed.grep(/\A\.|Templates|canvas|excalidraw|png/)
    assert_includes keys(source_of(vault_at(fixture), templates: "Elsewhere")), "Templates/Daily note.md"
    assert_raises(Htmseek::Gone) { source_of(vault_at(fixture)).fetch(Htmseek::Entry.new(key: ".obsidian/app.json")) }
  end

  def test_a_name_that_two_notes_share_means_the_one_beside_the_note_then_the_shortest_path
    %w[a/Twin.md b/Twin.md b/deep/Twin.md].each { write(it) }
    write("b/from.md", "[[Twin]]")
    write("c/from.md", "[[twin]] [[b/deep/TWIN|words]]")

    assert_equal [ [ "b/Twin.md", "link" ] ], links("b/from.md")
    assert_equal [ [ "a/Twin.md", "link" ], [ "b/deep/Twin.md", "link" ] ], links("c/from.md"), "the first by name, and whatever the letters' case"
  end

  def test_further_properties_are_a_setting
    write("a.md", "---\nstatus: draft\nrating: 5\ndone: true\n---\nWords.")

    assert_equal [ "status: draft" ], document("a.md").facets["property"]
    assert_equal [ "status: draft", "rating: 5", "done: true" ], document("a.md", source_of(properties: "Rating, done")).facets["property"]
    assert_equal [ "", "", "a,b" ], [ "none", " None ", "a,b" ].map { Htmseek::Obsidian::Source.properties(it) }
  end

  def test_a_link_out_of_the_vault_is_not_followed
    outside = File.join(File.realpath(Dir.mktmpdir("htmseek-outside")), "secret.md")
    File.write(outside, "A secret.")
    write("a.md", "[[secret]] and [[shut/inner]]")
    File.symlink(outside, File.join(dir, "secret.md"))
    File.symlink(File.dirname(outside), File.join(dir, "shut"))
    source = source_of

    assert_equal %w[a.md], keys(source)
    assert_raises(Htmseek::Gone) { source.fetch(Htmseek::Entry.new(key: "secret.md")) }
    assert_raises(Htmseek::Gone) { source.fetch(Htmseek::Entry.new(key: "shut/secret.md")) }
  ensure
    FileUtils.remove_entry(File.dirname(outside))
  end

  def test_a_note_does_not_link_to_itself_and_a_path_that_goes_up_stays_in_the_vault
    write("garden/a.md", "[[a]] [[garden/a]] [[#Here]] [[../Top]] [[../../etc/passwd]] [x](../../../x.md) [[/etc/passwd]]")

    assert_equal [ [ "Top.md", "link" ] ], links("garden/a.md")
  end

  def test_ten_thousand_links_in_one_note
    write("a.md", (1..10_000).map { "[[Note #{it}]]" }.join(" "))
    started = Process.clock_gettime(Process::CLOCK_MONOTONIC)
    read = document("a.md")

    assert_equal Htmseek::Obsidian::Reference::MOST, read.links.size
    assert_operator Process.clock_gettime(Process::CLOCK_MONOTONIC) - started, :<, 10
  end

  def test_a_head_that_is_no_yaml_or_is_a_bomb_is_left_in_the_text
    bomb = "a: &a [x, x, x, x, x, x, x, x, x]\nb: &b [*a, *a, *a, *a, *a, *a, *a, *a, *a]\nc: [*b, *b, *b, *b, *b, *b, *b, *b, *b]"
    write("bomb.md", "---\n#{bomb}\n---\nWords of the bomb.")
    write("object.md", "---\nthing: !ruby/object:OpenStruct\n  table: {}\n---\nWords of the object.")
    write("broken.md", "---\ntitle: [unclosed\n: :\n---\nWords of the broken one.")
    write("deep.md", "---\na: #{"[" * 20_000}\n---\nWords of the deep one.")

    %w[bomb object broken deep].each do |name|
      read = document("#{name}.md")

      assert_equal [ name, {}, [] ], [ read.title, read.facets, read.people ], name
      assert_match(/\A---\n.*Words of the/m, read.text, name)
    end
  end

  def test_a_binary_file_named_as_a_note_and_an_empty_note_are_skipped
    write("binary.md", "\x89PNG\r\n\x1A\n\0\0\0\rIHDR\0\0".b * 50)
    write("empty.md", "---\ntitle: Nothing\n---\n")
    write("a.md", "![[binary]] [[empty]]")
    source = source_of

    assert_equal [ [ "it is not a text file", true ], [ "no text in it", false ] ],
                 (%w[binary.md empty.md].map { |key| assert_raises(Htmseek::Skip) { document(key, source) }.then { [ it.message, it.keep? ] } })
    assert_equal [ [ "binary.md", "embed" ], [ "empty.md", "link" ] ], links("a.md", source)
  end

  def test_a_picture_that_a_note_embeds_is_no_document_and_a_pdf_is_one
    write("files/photo.png", "\x89PNG".b)
    write("files/paper.pdf", "%PDF-1.4")
    write("a.md", "![[photo.png|A fern in shade]] ![[photo.png|300]] ![[paper.pdf]] ![[film.mp4]]")
    source = source_of

    assert_equal %w[a.md files/paper.pdf], keys(source)
    read = document("a.md", source)
    assert_equal [ [ "files/paper.pdf", "embed" ] ], read.links.map { [ it.to, it.kind ] }
    assert_equal "A fern in shade  paper.pdf", read.text
  end

  def test_a_tag_is_given_as_it_is_written_and_a_sign_in_code_an_address_or_a_heading_is_none
    write("a.md", "---\ntags: [Projekt/Größe, c++, garden//beds/]\n---\n# A #heading-tag\n\n## Part\n\n#shade and `#code` at https://example.org/a#part\n\n```\n#fenced\n```\n[[Other#Heading]] #2026")

    assert_equal %w[Projekt/Größe garden/beds heading-tag shade], document("a.md").terms.map(&:code)
  end

  def test_a_note_of_more_than_a_megabyte_is_skipped
    write("large.md", "[[Other]] " + ("` " * 524_288))

    assert_equal %w[large.md], keys
    assert_equal [ "it is larger than 1 MB", true ], assert_raises(Htmseek::Skip) { document("large.md") }.then { [ it.message, it.keep? ] }
  end

  # Writes a note of so many signs of each kind and reads it
  #
  # @return [Array(Integer, Float)] the bytes of its text, and the seconds that the processor worked on it: on a
  #   busy computer the clock on the wall says more about the others
  def read_signs(count)
    write("signs.md", "%%" * count + " `" * count)
    started = Process.clock_gettime(Process::CLOCK_PROCESS_CPUTIME_ID)
    [ document("signs.md").text.bytesize, Process.clock_gettime(Process::CLOCK_PROCESS_CPUTIME_ID) - started ]
  end

  # Four times the signs take about four times as long. Were each looked up among all others, it would be sixteen
  def test_what_a_note_of_nothing_but_signs_costs_grows_with_its_size_and_no_faster
    (_, some), (bytes, many) = read_signs(62_500), read_signs(250_000)

    assert_equal 499_999, bytes, "the comments are gone, the ticks close no code"
    assert_operator many / some, :<, 9
  end
end
