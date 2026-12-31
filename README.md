# ruby-standards

These are the rules that Ruby applications follow: Rails apps deployed as
web and worker processes. The standard holds only what such applications
need today, and grows a rule when an application shows the need for one.
Each rule says what to do, names the cheapest check that enforces it, and
gives a reason when the reason is not obvious.

The rules are a draft. Nothing here is versioned or tagged yet.

[rust-standards](https://github.com/crumbkit/rust-standards),
[typescript-standards](https://github.com/crumbkit/typescript-standards) and
[swift-standards](https://github.com/crumbkit/swift-standards) are the
companion sets for other languages. Every rule names one concern group from
[crumbkit/standards](https://github.com/crumbkit/standards)' `groups.toml`,
so a compliance report can show one concern across all of them.

## Index

```text
README.md                    what the standard is, this index and the profile
DOCS.md                      the index of the docs, which AGENTS.md links
AGENTS.md                    rules for editing this repository
adoption.md                  how an application adopts the standard, and the ruby-standards.toml format
profiles/
├── base.md                  BASE-*  every Ruby application
└── pins.toml                where an application pins its Ruby release (BASE-1), which trew reads
templates/
└── ci.yml                   one workflow with the jobs lint, test, audit, secrets,
                             standards and compliance
bin/pins                     checks profiles/pins.toml, and judges its pins against a project with --project
tests/
├── own-pins/                projects that this repository's pins are judged against
├── pins/                    pins.toml fixtures for tests/pins.sh
├── pins.sh                  tests bin/pins and checks profiles/pins.toml
├── pins.expected            the pins this repository's pins.toml names
└── template-ci.sh           checks templates/ci.yml and adoption.md's [[job]] entries
standards.toml               this repository's own adoption of repo-standards
repo-standards.toml          its map
standards/repo-standards.toml its index
.github/workflows/ci.yml     checks each rule's group, writes the index, runs the tests,
                             and judges the docs tree and standards.toml
.github/dependabot.yml       the weekly pull requests that move this repository's pins
```

## Profiles

`base` is the one profile. Every Ruby application adopts it.

## Licence

These standards are available under either the [MIT licence](LICENSE-MIT)
or the [Apache License, Version 2.0](LICENSE-APACHE), at your option.
