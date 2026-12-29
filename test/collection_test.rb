# frozen_string_literal: true

require "test_helper"
require "support/shelves"
require_relative "obsidian_case"
require_relative "../web/web_case"

# Step 6.4's "done when": a collection with two vaults and a website narrows by any of them. Also by a tag and
# by a property of the notes, and the links between the notes of a vault are in the picture of the Graph tab
class ObsidianCollectionTest < ActiveSupport::TestCase
  include Shelves
  include VaultCase
  include FakeWebsite

  setup do
    @client = Htmseek::Web::Source.instance_method(:client)
    replace_client { Htmseek::Http::Client.new(pause: 0, spelling: Htmseek::Web::Address.method(:tidy)) }
    nothing_else
    serve("/sitemap.xml", urlset("#{HOME}a" => "2026-01-01"))
    serve("/a", html("Hostas", "Hostas like shade, the website of the vault test says."))
    @collection = make_collection
    @garden  = attach("obsidian", "Garden", vault("garden",
                                                  "Ferns.md"     => "---\nstatus: growing\ntags: [shade]\n---\nFerns like shade, see [[Moss]] and the [[Recipes|kitchen]].\n",
                                                  "beds/Moss.md" => "Moss keeps water, the vault test says. #shade/deep ![[Ferns]]\n"))
    @kitchen = attach("obsidian", "Kitchen", vault("kitchen",
                                                   "Recipes.md" => "---\nstatus: draft\n---\nA soup of nettles, the vault test says. #food\n",
                                                   "Ferns.md"   => "Ferns are not eaten, the kitchen says.\n"))
    @site    = attach("web", "Website", HOME, "least_letters" => 0)
    [ @garden, @kitchen, @site ].each { read(it) }
  end

  teardown { replace_client(@client) }

  # The one that asks the network, by one that does not wait
  def replace_client(method = nil, &block)
    Htmseek::Web::Source.remove_method(:client)
    Htmseek::Web::Source.define_method(:client, method || block)
  end

  # @return [String] the path of a vault with these notes
  def vault(name, notes)
    notes.each { |key, text| write("#{name}/#{key}", text) }
    File.join(dir, name).tap { FileUtils.mkdir_p(File.join(it, ".obsidian")) }
  end

  def attach(kind, name, where, own_settings = {})
    ::Source.create(collection_id: @collection.id, kind:, name:, where:, every_hours: 24, own_settings:)
  end

  def set(filter = "") = Htmseek::ResultSet.new(Htmseek::Query.read(filter), @collection.refresh)

  # @return [Array<String>] the titles that a filter leaves
  def found(filter = "") = set(filter).hits.map(&:title).sort

  def number(source, key) = source.documents_dataset.first(key:).id

  test "a collection with two vaults and a website narrows by any of them, by a tag and by a property" do
    assert_equal %w[Ferns Ferns Hostas Moss Recipes], found
    assert_equal %w[Ferns Moss], found("f=facet.source.#{@garden.id}")
    assert_equal %w[Ferns Recipes], found("f=facet.source.#{@kitchen.id}")
    assert_equal %w[Hostas], found("f=facet.source.#{@site.id}")

    assert_equal %w[Ferns Moss], found("f=term..obsidian%3Ashade"), "a tag, with what is below it"
    assert_equal %w[Moss], found("f=term..obsidian%3Ashade%3Adeep")
    assert_equal %w[Recipes], found("f=term..obsidian%3Afood")
    assert_equal %w[Recipes], found("f=facet.property.#{ERB::Util.url_encode("status: draft")}")
    assert_equal %w[Moss], found("f=facet.folder.beds")

    counts = set.counts
    assert_equal({ "Garden" => 2, "Kitchen" => 2, "Website" => 1 }, counts.facets.find { it.of == "facet.source" }.values.to_h { [ it.text, it.count ] })
    assert_equal({ "status: draft" => 1, "status: growing" => 1, "none" => 2 }, counts.facets.find { it.of == "facet.property" }.values.to_h { [ it.text, it.count ] })
    assert_equal({ "shade" => 2, "food" => 1 }, counts.terms.find { it.label == "Obsidian tags" }.values.to_h { [ it.text, it.count ] })
  end

  test "the links between the notes of one vault are in the picture, and none leads into the other vault" do
    ferns, moss = number(@garden, "Ferns.md"), number(@garden, "beds/Moss.md")
    picture = Htmseek::Drawing.new(set).to_h

    assert_equal 5, picture[:documents].size
    assert_equal [ [ ferns, moss, "link" ], [ moss, ferns, "embed" ] ].sort, picture[:links].map { it.values_at(:from, :to, :kind) }.sort
    assert_equal [ "Recipes.md" ], ::Link.where(document_id: ferns).select_map(:to_key) - [ "beds/Moss.md" ], "kept by its key, and never drawn: the kitchen is another source"
    assert_match "see Moss and the kitchen.", ::Document[ferns].versions.max_by(&:number).text
  end
end
