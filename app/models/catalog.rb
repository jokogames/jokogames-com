# The projects listed on the home page, read once from config/catalog.yml.
class Catalog
  Project = Data.define(:repo, :name, :href, :tags, :descriptions, :curseforge) do
    def description = descriptions.fetch(I18n.locale.to_s) { descriptions.fetch("en") }
    # Browsers keep public/ files for a year: the address carries the drawing's digest, so a new
    # logo shows at once.
    def logo = "/logos/#{repo}.svg?v=#{Catalog.digest(repo)}"
    def local? = href.start_with?("/")
  end

  Section = Data.define(:key, :projects)

  def self.sections
    @sections ||= YAML.load_file(Rails.root.join("config/catalog.yml")).map do |key, projects|
      Section.new(key: key.to_s, projects: projects.map { |p| build(p) })
    end
  end

  def self.digest(repo)
    (@digests ||= {})[repo] ||= Digest::MD5.file(Rails.public_path.join("logos/#{repo}.svg")).hexdigest.first(8)
  end

  def self.addon(repo)
    sections.find { |s| s.key == "addons" }&.projects&.find { |p| p.repo == repo }
  end

  def self.build(attrs)
    attrs = attrs.deep_stringify_keys
    Project.new(repo: attrs["repo"], name: attrs["name"], href: attrs["href"],
                tags: attrs["tags"], descriptions: attrs["description"], curseforge: attrs["curseforge"])
  end
  private_class_method :build
end
