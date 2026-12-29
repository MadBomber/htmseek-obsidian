# frozen_string_literal: true

module Htmseek
  module Obsidian
    # A note with its code and its comments blanked, so that nothing is found in
    # them. It has as many bytes as the note: a place in one is the same place in
    # the other
    #
    # text   - the blanked note
    # hidden - [from, to] in bytes of each comment, which no reader sees
    class Mask < Data.define(:text, :hidden)
      FENCE    = /\A[ \t]*(?:>[ \t]*)*(`{3,}(?=[^`]*$)|~{3,})/
      ITEM     = /\A {0,3}(?:[-*+]|\d{1,9}[.)])[ \t]/
      INDENTED = /\A(?: {4}|\t)/
      SIGN     = /`+|<!--|-->|%%|\n(?=[ \t]*\n)/
      COMMENTS = { "%%" => "%%", "<!--" => "-->" }.freeze

      # @param note [String] valid UTF-8 with "\n" between lines
      # @return [Mask]
      def self.of(note)
        bytes = note.b
        blank(bytes, code_blocks(note))
        spans = spans(bytes)
        blank(bytes, spans)
        new(text: bytes.force_encoding(Encoding::UTF_8), hidden: spans.filter_map { |from, to, comment| [ from, to ] if comment })
      end

      # Puts a sign in the place of each byte, but of the ends of lines
      #
      # @param places [Array<Array>] each begins with a byte from and a byte to
      def self.blank(bytes, places)
        places.each { |from, to| bytes[from...to] = bytes[from...to].tr("^\n", "\u0001") }
      end

      # @return [Array<Array(Integer, Integer)>] of the lines that are code
      def self.code_blocks(note)
        blocks = Blocks.new
        at = 0
        note.each_line.filter_map do |line|
          from = at
          at += line.bytesize
          [ from, at ] if blocks.code?(line)
        end
      end

      # Code within a line, and comments, which may be longer
      #
      # @return [Array<Array(Integer, Integer, Boolean)>] from, to, whether it is a comment
      def self.spans(bytes)
        signs = Signs.new(bytes)
        upto = 0
        signs.each.filter_map do |sign, at|
          next if at < upto

          span = signs.span(sign, at)
          upto = span[1] if span
          span
        end.to_a
      end

      # Says line after line whether it is code
      class Blocks
        def initialize
          @fence = nil
          @blank = true
          @indented = false
          @list = false
        end

        # @param line [String]
        # @return [Boolean]
        def code?(line)
          return fenced(line) if @fence

          opening(line) || indented(line)
        end

        private

        def fenced(line)
          mark = line[FENCE, 1]
          @fence = nil if mark&.start_with?(@fence) && line.rstrip.end_with?(mark)
          true
        end

        def opening(line)
          @fence = line[FENCE, 1]
          return false unless @fence

          @indented = false
          @blank = false
          true
        end

        # Four blanks after an empty line begin code, unless a list goes on there
        def indented(line)
          empty = line.strip.empty?
          @indented = !empty && line.match?(INDENTED) && !@list && (@blank || @indented)
          @list = line.match?(ITEM) || (@list && line.match?(/\A[ \t]/)) unless empty
          @blank = empty
          @indented
        end
      end

      # The signs that may open or close something, in their order. Of each only the byte it is at
      # is kept, and one text for all that are written alike: a note may be nothing but signs
      class Signs
        def initialize(bytes)
          @bytes = bytes
          @signs = []
          @ats = []
          @places = Hash.new { |places, sign| places[sign] = [] }
          bytes.scan(SIGN) { note(-Regexp.last_match(0), Regexp.last_match.byteoffset(0).first) }
        end

        # @return [Enumerator] of each sign and the byte it is at
        def each = @signs.each_with_index.lazy.map { |sign, number| [ sign, @ats[number] ] }

        # @return [Array(Integer, Integer, Boolean), nil] what the sign at that place opens
        def span(sign, at)
          return code(sign, at) if sign.start_with?("`")

          close = COMMENTS[sign]
          ending = close && after(close, at + sign.bytesize)
          [ at, ending + close.bytesize, true ] if ending
        end

        private

        def note(sign, at)
          @signs << sign
          @ats << at
          @places[sign] << at
        end

        # A run of ticks is closed by the next one of the same length in the paragraph
        def code(sign, at)
          return if escaped?(at)

          length = sign.bytesize
          ending = after(sign, at + length)
          paragraph = after("\n", at)
          [ at, ending + length, false ] if ending && (!paragraph || ending < paragraph)
        end

        def escaped?(at) = (0...at).reverse_each.take_while { @bytes.getbyte(it) == "\\".ord }.size.odd?

        # @return [Integer, nil] the first place of a sign at or after +from+
        def after(sign, from) = @places.fetch(sign, nil)&.bsearch { it >= from }
      end
    end
  end
end
