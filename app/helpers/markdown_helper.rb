module MarkdownHelper
  ALLOWED_TAGS = %w[p br a ul ol li strong em code pre h1 h2 h3 h4 h5 h6 blockquote hr].freeze
  ALLOWED_ATTRIBUTES = %w[href title].freeze

  def render_markdown(text)
    html = MarkdownRenderer.render(text.to_s)
    sanitize(html, tags: ALLOWED_TAGS, attributes: ALLOWED_ATTRIBUTES)
  end
end
