# Run from the repository root with: bundle exec ruby .github/verify_cv.rb
# The build uses the Git index, so stage any changes you want to test.
require "fileutils"
require "nokogiri"
require "tmpdir"
require "uri"
require "yaml"

BASE = URI("https://alessandrolollo.github.io/alelollo-online-cv/")
INTERNAL = %w[
  AGENTS.md CURRENT_IMPLEMENTATION.md README.md docker-compose.yml Gemfile
  Gemfile.lock backlog/config.yml backlog/tasks/example.md _previews/example.png
  cv.json images/profile.jpg resume.js styles.css
].freeze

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

def check_page(site, route, cv)
  file = File.join(site, route == "/" ? "index.html" : "print.html")
  abort "#{route}: missing generated page #{file}" unless File.file?(file)
  html = File.read(file)
  abort "#{route}: unrendered Liquid" if html.include?("{{") || html.include?("{%")
  page = Nokogiri::HTML(html)
  name = cv.fetch("sidebar").fetch("name")
  roles = cv.fetch("experiences").fetch("info").map { |job| job.fetch("role") }
  abort "#{route}: missing CV name" unless page.at_css("h1")&.text&.strip == name
  abort "#{route}: missing career profile" if page.css("#profile .summary").text.strip.empty?
  unless roles.any? && page.css("#experience .job-title").map { |h| h.text.strip } == roles
    abort "#{route}: rendered roles differ from _data/data.yml"
  end

  url = URI.join(BASE, route.delete_prefix("/"))
  portrait = page.at_css("img.avatar")&.[]("src")
  unless portrait == "#{BASE.path}assets/images/#{cv.fetch('sidebar').fetch('avatar')}"
    abort "#{route}: missing or incorrect portrait"
  end
  unless page.at_css(%(link[rel="stylesheet"][href="#{BASE.path}assets/css/main.css"]))
    abort "#{route}: missing main stylesheet"
  end
  page.css("img[src], script[src], link[href]").each do |node|
    asset = check_asset(site, url, node["src"] || node["href"])
    next unless asset && asset.path.end_with?(".css")

    css = File.read(File.join(site, asset.path.delete_prefix(BASE.path)))
    css.scan(/url\(\s*["']?([^"')\s]+)["']?\s*\)/).flatten.each do |ref|
      check_asset(site, asset, ref)
    end
  end
  puts "#{route}: CV content and assets verified"
end

Dir.mktmpdir("verify-cv-") do |tmp|
  source = File.join(tmp, "source")
  site = File.join(tmp, "site")
  system("git", "checkout-index", "--all", "--prefix=#{source}/", exception: true)

  # Exercise the exclusions even when local-only files are absent in CI.
  INTERNAL.each do |path|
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

  leaked = Dir.children(site) & INTERNAL.map { |path| path.split("/").first }
  abort "Internal files published: #{leaked.join(', ')}" unless leaked.empty?

  cv = YAML.load_file(File.join(source, "_data/data.yml"))
  ["/", "/print"].each { |route| check_page(site, route, cv) }
  puts "Publication exclusions verified"
end
