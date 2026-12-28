require "rouge"

class Highlighter
  def call(code, lang)
    lexer = Rouge::Lexer.find(lang) || Rouge::Lexers::PlainText
    Rouge::Formatters::HTML.new.format(lexer.lex(code))
  end
end
