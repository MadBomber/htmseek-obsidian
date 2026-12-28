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
      BLANK    = "\u0001"
      FENCE    = /\A[ \t]*(?:>[ \t]*)*(`{3,}(?=[^`]*$)|~{3,})/
      ITEM     = /\A {0,3}(?:[-*+]|\d{1,9}[.)])[ \t]/
      INDENTED = /\A(?: {4}|\t)/
      SIGN     = /`+|<!--|-->|%%|\n(?=[ \t]*\n)/
      COMMENTS = { "%%" => "%%", "<!--" => "-->" }.freeze

      # @param note [String] valid UTF-8 with "\n" between lines
      # @return [Mask]
      def self.of(note)
        bytes = note.b
        code_blocks(note).each { |from, to| blank(bytes, from, to) }
        hidden = []
        spans(bytes).each do |from, to, comment|
          blank(bytes, from, to)
          hidden << [ from, to ] if comment
        end
        new(text: bytes.force_encoding(Encoding::UTF_8), hidden:)
      end

      # Puts a sign in the place of each byte, but of the ends of lines
      def self.blank(bytes, from, to)
        bytes[from...to] = bytes[from...to].tr("^\n", BLANK)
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
        signs.all.filter_map do |sign, at|
          next if at < upto

          span = signs.span(sign, at)
          upto = span[1] if span
          span
        end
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

      # The signs that may open or close something, in their order
      class Signs
        # @return [Array<Array(String, Integer)>] each sign and the byte it is at
        attr_reader :all

        def initialize(bytes)
          @bytes = bytes
          @all = []
          bytes.scan(SIGN) { @all << [ Regexp.last_match(0), Regexp.last_match.byteoffset(0).first ] }
          @places = @all.group_by(&:first).transform_values { |same| same.map(&:last) }
        end

        # @return [Array(Integer, Integer, Boolean), nil] what the sign at that place opens
        def span(sign, at)
          return code(sign, at) if sign.start_with?("`")

          close = COMMENTS[sign]
          ending = close && after(close, at + sign.bytesize)
          [ at, ending + close.bytesize, true ] if ending
        end

        private

        # A run of ticks is closed by the next one of the same length in the paragraph
        def code(sign, at)
          return if escaped?(at)

          ending = after(sign, at + sign.bytesize)
          paragraph = after("\n", at)
          [ at, ending + sign.bytesize, false ] if ending && (!paragraph || ending < paragraph)
        end

        def escaped?(at)
          count = 0
          count += 1 while at > count && @bytes.getbyte(at - count - 1) == "\\".ord
          count.odd?
        end

        # @return [Integer, nil] the first place of a sign at or after +from+
        def after(sign, from) = @places[sign]&.bsearch { it >= from }
      end
    end
  end
end
