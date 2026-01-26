require "kramdown"

module MarkdownRenderer
  def self.render(text)
    Kramdown::Document.new(text.to_s).to_html
  end
end
