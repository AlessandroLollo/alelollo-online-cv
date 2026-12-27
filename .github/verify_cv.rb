# Run from the repository root with: bundle exec ruby .github/verify_cv.rb
# The build uses the Git index, so stage any changes you want to test.
require "fileutils"
require "nokogiri"
require "tmpdir"
require "uri"
require "yaml"

BASE = URI("https://alessandrolollo.github.io/alelollo-online-cv/")
# Only these local paths need stand-ins when CI runs from a clean checkout.
EXCLUSION_PROBES = %w[
  AGENTS.md backlog/config.yml backlog/tasks/example.md _previews/example.png
].freeze
INTERNAL_FILES = %w[README.md docker-compose.yml Gemfile Gemfile.lock].freeze

def check_asset(site, parent, reference)
  uri = URI.join(parent, reference)
  return unless uri.host == BASE.host

  path = uri.path.delete_prefix(BASE.path)
  file = File.join(site, path)
  unless uri.path.start_with?(BASE.path) && File.file?(file) && File.size?(file)
    abort "#{parent.path}: missing or misrouted asset #{reference}"
  end
  uri
end

def check_page(site, cv)
  file = File.join(site, "index.html")
  abort "CV: missing generated page #{file}" unless File.file?(file)
  html = File.read(file)
  abort "CV: unrendered Liquid" if html.include?("{{") || html.include?("{%")
  page = Nokogiri::HTML(html)
  name = cv.fetch("sidebar").fetch("name")
  roles = cv.fetch("experiences").fetch("info").map { |job| job.fetch("role") }
  abort "CV: missing name" unless page.at_css("h1")&.text&.strip == name
  abort "CV: missing career profile" if page.css("#profile .summary").text.strip.empty?
  unless roles.any? && page.css("#experience .job-title").map { |h| h.text.strip } == roles
    abort "CV: rendered roles differ from _data/data.yml"
  end

  buttons = page.css("button.pdf-button")
  unless buttons.size == 1 && buttons.first.text.strip == "Save to PDF"
    abort "CV: expected one Save to PDF button"
  end

  portrait = page.at_css("img.avatar")&.[]("src")
  unless portrait == "#{BASE.path}assets/images/#{cv.fetch('sidebar').fetch('avatar')}"
    abort "CV: missing or incorrect portrait"
  end
  unless page.at_css(%(link[rel="stylesheet"][href="#{BASE.path}assets/css/main.css"]))
    abort "CV: missing main stylesheet"
  end
  page.css("img[src], script[src], link[href]").each do |node|
    asset = check_asset(site, BASE, node["src"] || node["href"])
    next unless asset && asset.path.end_with?(".css")

    css = File.read(File.join(site, asset.path.delete_prefix(BASE.path)))
    css.scan(/url\(\s*["']?([^"')\s]+)["']?\s*\)/).flatten.each do |ref|
      check_asset(site, asset, ref)
    end
  end
  puts "CV: content and assets verified"
end

Dir.mktmpdir("verify-cv-") do |tmp|
  source = File.join(tmp, "source")
  site = File.join(tmp, "site")
  system("git", "checkout-index", "--all", "--prefix=#{source}/", exception: true)

  EXCLUSION_PROBES.each do |path|
    file = File.join(source, path)
    next if File.exist?(file)

    FileUtils.mkdir_p(File.dirname(file))
    File.write(file, "Internal test file\n")
  end
  abort ".nojekyll would disable the Pages build" if File.exist?(File.join(source, ".nojekyll"))
  abort "Default GitHub Pages hosting requires no CNAME" if File.exist?(File.join(source, "CNAME"))

  config = YAML.load_file(File.join(source, "_config.yml"))
  unless config["url"] == "#{BASE.scheme}://#{BASE.host}" && config["baseurl"] == BASE.path.chomp("/")
    abort "Expected Jekyll url and baseurl to match #{BASE}"
  end

  system("bundle", "exec", "jekyll", "build", "--strict_front_matter",
         "--destination", site, chdir: source, exception: true)

  private_paths = INTERNAL_FILES + EXCLUSION_PROBES.map { |path| path.split("/").first }
  leaked = Dir.children(site) & private_paths
  abort "Internal files published: #{leaked.join(', ')}" unless leaked.empty?

  if %w[print print.html].any? { |path| File.exist?(File.join(site, path)) }
    abort "The standalone print page must not be published"
  end

  cv = YAML.load_file(File.join(source, "_data/data.yml"))
  check_page(site, cv)
  puts "Publication exclusions verified"
end
