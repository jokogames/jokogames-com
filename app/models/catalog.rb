# The projects listed on the home page, read once from config/catalog.yml.
class Catalog
  Project = Data.define(:repo, :name, :href, :color, :tags, :descriptions) do
    def description = descriptions.fetch(I18n.locale.to_s) { descriptions.fetch("en") }
    # Browsers keep public/ files for a year: the address carries the drawing's digest, so a new
    # logo shows at once.
    def logo = "/logos/#{repo}.svg?v=#{Catalog.digest(repo)}"
    def local? = href.start_with?("/")
  end

  def self.projects
    @projects ||= YAML.load_file(Rails.root.join("config/catalog.yml")).map { |project| build(project) }
  end

  def self.digest(repo)
    (@digests ||= {})[repo] ||= Digest::MD5.file(Rails.public_path.join("logos/#{repo}.svg")).hexdigest.first(8)
  end

  def self.build(attrs)
    Project.new(repo: attrs["repo"], name: attrs["name"], href: attrs["href"], color: attrs["color"],
                tags: attrs["tags"], descriptions: attrs["description"])
  end
  private_class_method :build
end
