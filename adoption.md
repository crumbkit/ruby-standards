# Adoption

An application adopts this standard in five steps, the same steps as
crumbkit/standards' adoption.md gives for repo-standards. trew v0.8.0 or
newer reads the files.

1. Commit the index `standards/ruby-standards.toml`. trew's
   `scripts/write-index` writes it:

   ```sh
   scripts/write-index standards=<commit> ruby-standards=<commit> \
     source=crumbkit/ruby-standards >/tmp/index.toml &&
     mv /tmp/index.toml standards/ruby-standards.toml
   ```

2. Commit `ruby-standards.toml`, the adoption map, at the repository's
   root. Its format is below.
3. Name the map in `standards.toml`, declare the suite `gates`, and give
   each CI job a `[[job]]` that lists the rule and the case its result
   judges:

   ```toml
   schema = "trew/standards/v3"
   repository = "<owner>/<application>"
   set = "crumbkit/standards"

   [[adopt]]
   file = "ruby-standards.toml"
   index = "standards/ruby-standards.toml"

   [[suite]]
   name = "gates"
   groups = ["testing"]
   cases = ["lint", "test", "audit", "secrets"]

   [[job]]
   name = "lint"
   judges = ["ruby-standards/BASE-3", "gates/lint"]

   [[job]]
   name = "test"
   judges = ["ruby-standards/BASE-4", "gates/test"]

   [[job]]
   name = "audit"
   judges = ["ruby-standards/BASE-5", "gates/audit"]

   [[job]]
   name = "secrets"
   judges = ["ruby-standards/BASE-6", "gates/secrets"]
   ```

4. Copy `templates/ci.yml` to `.github/workflows/ci.yml` and fill in the
   places the workflow marks. Its `compliance` job passes GitHub's `needs`
   to trew, which gives BASE-3 to BASE-6 and each case of the suite
   `gates` the result of the `lint`, `test`, `audit` or `secrets` job that
   its `[[job]]` names. A job added to the `needs` of `compliance` gets a
   `[[job]]` in the same change. trew judges BASE-1 from the pin in the
   index.
5. Give each rule a reviewer judges, BASE-2, BASE-7 and BASE-8, a
   `[[review]]` in standards.toml. A review goes stale after 90 days.

## The adoption map

The map's `schema` is `"ruby-standards/adoption/v1"`.

| Key | Holds | Required |
| --- | --- | --- |
| `standards` | `{ commit = "<commit>" }`, the commit of this repository the map was last reviewed against | yes |
| `profiles` | `["base"]` | yes |
| `[[binding]]` | `rule`, `owners` (files), `checks`, `note`: where the application meets a rule | for every rule the application meets, and for BASE-7 and BASE-8 the modules that start processes or write files |

## Rules the application does not meet

A rule the application does not meet is an `[[opt_out]]` in
standards.toml, with a reason that says why and what removes it. A rule
whose subject the application lacks, such as BASE-7 in an application that
starts no process, is a `[[not_applicable]]` there. trew's
docs/standards-toml/declarations.md describes both. trew reports every rule
of the profile that no binding, opt-out or not-applicable entry names as
`not_reported`.
