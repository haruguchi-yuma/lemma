require "yaml"
require "date"

class Post
  attr_reader :title, :date, :slug, :body

  def initialize(title:, date:, slug:, body:)
    @title = title
    @date = date
    @slug = slug
    @body = body
  end

  def self.load(path)
    slug = File.basename(path, ".md")
    _, front_matter, body = File.read(path).split("---\n", 3)

    YAML.safe_load(front_matter, permitted_classes: [Date], symbolize_names: true) => {title:, date:}
    new(title:, date:, slug:, body:)
  end
end
