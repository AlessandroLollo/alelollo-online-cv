# Alessandro Lollo's online CV

This repository contains the Jekyll site for [Alessandro Lollo's CV](https://alessandrolollo.github.io/alelollo-online-cv/).

## Run locally

```sh
git clone https://github.com/AlessandroLollo/alelollo-online-cv.git
cd alelollo-online-cv
```

With Docker and Docker Compose, start the Jekyll server from the repository root.

```sh
docker compose up
```

Open [the local CV](http://localhost:4000/alelollo-online-cv/) once Jekyll starts listening. The first run downloads the image and installs the gems. Press Ctrl+C to stop the server. To remove the stopped container and its network, run `docker compose down`.

For a native setup, use Ruby 3.1 to match CI and install the Bundler version listed in [Gemfile.lock](Gemfile.lock).

```sh
gem install bundler -v 2.3.19
bundle install
bundle exec jekyll serve
```

The native server uses the same local URL. Restart Jekyll after changing [`_config.yml`](_config.yml).

## Maintain the CV

- Update contact details, the career profile, experience and other CV content in [`_data/data.yml`](_data/data.yml). Ask the owner before making cosmetic content changes and get explicit owner consent for substantive changes.
- The [CV template](_includes/resume.html) assembles the sections. The [main stylesheet](assets/css/main.scss) loads the Sass partials in [`_sass/`](_sass), including the print styles in [`_print.scss`](_sass/_print.scss).

## Verify and preview changes

The [Verify CV workflow](.github/workflows/action.yaml) runs the [Ruby verifier](.github/verify_cv.rb) on pull requests. The verifier builds from the Git index, so stage only the intended changes before running it. It checks rendered CV content, local assets, the GitHub Pages URL configuration and publication exclusions.

```sh
bundle exec ruby .github/verify_cv.rb
```

With the Docker preview running, use this equivalent command in a second terminal at the repository root.

```sh
docker compose exec jekyll bundle exec ruby .github/verify_cv.rb
```

Review the local CV at narrow and wide viewport widths. Check the portrait, links, navigation and layout. Use **Save to PDF** on the CV to open the browser print dialog, select **Save as PDF** and review the A4 preview for page breaks and clipped text. The print styles hide the footer, section navigation and PDF button. Keep local screenshots and PDF previews in `_previews/`. Git ignores this directory and Jekyll excludes it from the site.

## Deploy

GitHub Pages builds the site from the root of `main`. Keep `url` and `baseurl` in [`_config.yml`](_config.yml) aligned with the project URL. After merging an approved pull request with a passing Verify CV check, confirm the Pages deployment succeeded and open the [published CV](https://alessandrolollo.github.io/alelollo-online-cv/) to check the page and its assets.

## Track work in Backlog.md

Use Backlog.md for CV work. In the maintainer's checkout, find or create the task before starting and record approvals, verification and status on that task. Use the Backlog CLI to update records.

```sh
backlog agent-instructions
backlog task list
```

The maintainer's `backlog/` directory and local `AGENTS.md` live in the working copy. A fresh clone contains the site and CI configuration. Use the maintainer's Backlog workspace to access the existing task history.

## Credits and licensing

The site adapts [Orbit](https://themes.3rdwavemedia.com/bootstrap-templates/free/orbit-free-resume-cv-bootstrap-theme-for-developers/) by Xiaoying Riley of 3rd Wave Media, via the [Online CV Jekyll port](https://github.com/sharu725/online-cv). See the [theme license](LICENSE.md), [CC BY 3.0](https://creativecommons.org/licenses/by/3.0/) and the [Font Awesome license](assets/plugins/font-awesome/LICENSE.txt).
