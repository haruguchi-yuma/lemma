require "yaml"
require "date"

Post = Data.define(:title, :date, :slug, :body) do
  def self.load(path)
    slug = File.basename(path, ".md")
    _, front_matter, body = File.read(path).split("---\n", 3)

    YAML.safe_load(front_matter, permitted_classes: [Date], symbolize_names: true) => {title:, date:}
    new(title:, date:, slug:, body:)
  end
end
