# base

Every Ruby application follows these rules.

## drift

| ID | Group | Rule | Check | Where it applies |
| --- | --- | --- | --- | --- |
| BASE-1 | `language-version` | Pin the Ruby release. `.ruby-version` holds one exact release, such as `4.0.9`, on its first line, and CI installs the release it names. Every other file that names a Ruby release, such as the Gemfile's `ruby` line, `.tool-versions`, `mise.toml`, a Dockerfile or a deploy config, names the same release. | trew judges the pin in `profiles/pins.toml`; review for the other files | `.ruby-version`, `Gemfile`, `Gemfile.lock`, `.tool-versions`, `mise.toml`, `**/Dockerfile*`, `fly.toml`, `.github/workflows/**` |
| BASE-2 | `dependencies` | Pin every build input. `Gemfile.lock` is committed, and CI installs from it without changing it. A gem that comes from git names a `ref` or `tag` in the Gemfile. CI pins each GitHub Action to a full commit, and CI and the Dockerfile install every other tool at a stated version. Dependabot proposes updates to the bundler and github-actions pins at least weekly. | review | `Gemfile`, `Gemfile.lock`, `.github/workflows/**`, `.github/dependabot.yml`, `**/Dockerfile*` |

## tool

| ID | Group | Rule | Check | Where it applies |
| --- | --- | --- | --- | --- |
| BASE-3 | `build` | Lint and format every Ruby file with RuboCop on every pull request, and fail on any offence. RuboCop is a locked gem in the Gemfile's development and test groups. `.rubocop.yml` sets `NewCops: enable` and a `TargetRubyVersion` equal to the `x.y` of BASE-1's release. RuboCop's layout cops are the formatter, and `bundle exec rubocop -a` applies them. Offences that were present when the repository adopted this rule may be listed in `.rubocop_todo.yml`, and that file only shrinks. A pull request that adds to it, or turns a cop off in `.rubocop.yml`, says why. An inline `rubocop:disable` names one cop and gives its reason on the same line. | `bundle exec rubocop`, the `lint` job of `templates/ci.yml` | `**/*.rb`, `**/*.rake`, `Gemfile`, `Rakefile`, `config.ru`, `.rubocop.yml`, `.rubocop_todo.yml` |
| BASE-4 | `testing` | Run the whole test suite on every pull request and every push to main, against the database engine that production uses, run as a CI service. A failing example fails the job. CI never retries a failed example. | `bin/rake`, the `test` job of `templates/ci.yml`; review for retries | `spec/**`, `test/**`, `.rspec`, `Rakefile`, `.github/workflows/**` |
| BASE-5 | `dependencies` | Ship no gem with a known advisory. `bundle exec bundle-audit check --update` runs on every pull request and daily on main. An advisory the application accepts is listed under `ignore` in `.bundler-audit.yml`, with a comment that says why it does not apply and the date by which someone reviews it again. | `bundle-audit`, the `audit` job of `templates/ci.yml` | `Gemfile`, `Gemfile.lock`, `.bundler-audit.yml`, `.github/workflows/**` |
| BASE-6 | `security` | Commit no secret. gitleaks scans each pull request's commits, and a daily run scans the tree on main. A production secret reaches the application through an environment variable that it reads with `ENV.fetch`, or through Rails credentials whose key is not in git. `.env` is ignored by git, and `.env.example` names each variable without a real value. A test value that gitleaks flags is either replaced by an obvious fake or listed by fingerprint in `.gitleaksignore`, under a comment that says why it is not a secret. | gitleaks, the `secrets` job of `templates/ci.yml`; review for the rest | `**` |

## review

| ID | Group | Rule | Where it applies |
| --- | --- | --- | --- |
| BASE-7 | `effects` | Start a child process only from a module that the adoption map names in a binding of this rule. Pass the command and each argument separately, as in `system("curl", "--max-time", "10", url)` or `Open3.capture3(...)`, and never as one shell string, in backticks or with `%x`. Give every child a deadline after which it is killed. | `app/**`, `lib/**`, `config/**`, `bin/**` |
| BASE-8 | `effects` | Write files only from a module that the adoption map names in a binding of this rule. A write that replaces a file writes a temporary file in the same folder and renames it over the target. Data that must outlive a deploy or a restart goes in the database or in object storage, never in the application's own filesystem. | `app/**`, `lib/**`, `config/**` |

## Reasons

- BASE-1: An unpinned or doubly written Ruby release lets CI, a laptop and
  production run different releases, and a pull request then fails for a
  change it did not make. trew judges only `.ruby-version`, so one file
  carries the release that the report shows, and review keeps the others
  equal to it.
- BASE-2: A git gem without a ref moves to the newest commit of its branch at
  the next `bundle update`. An action pinned to a tag runs whatever the tag
  points at today.
- BASE-3: A lint that runs only on a laptop is skipped exactly when it
  matters. A todo file lets a repository adopt the rule on the day it starts,
  without a pull request that rewrites every file.
- BASE-4: A retry turns a flaky test into a passing one and hides it. A
  test database of another engine passes queries that production refuses.
- BASE-5: An advisory can be published after a gem is locked, so a check on
  pull requests alone misses advisories against code already on main.
- BASE-6: A secret in git history stays readable after the commit that
  removes it. A scanner that flags test values on every run is soon ignored,
  so each accepted test value is listed once, with its reason.
- BASE-7: A shell string turns any interpolated value into shell syntax,
  and a child with no deadline can hold a worker forever. One named owner per
  effect lets a reviewer find every process start in one place.
- BASE-8: A half-written file left by a crash is read as a whole one unless
  the write ends in a rename. Application hosts that rebuild the filesystem
  on each deploy lose anything written there.
