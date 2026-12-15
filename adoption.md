# Adoption

An application adopts this standard in five steps, the same steps as
crumbkit/standards' adoption.md gives for repo-standards. trew v0.5.0 or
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
3. Name the map in `standards.toml`, which is `trew/standards/v2`:

   ```toml
   [[adopt]]
   file = "ruby-standards.toml"
   index = "standards/ruby-standards.toml"

   [[suite]]
   name = "gates"
   groups = ["testing"]
   cases = ["lint", "test", "audit", "secrets"]
   ```

4. Copy `templates/ci.yml` to `.github/workflows/ci.yml` and
   `templates/compliance-results.sh` to `scripts/compliance-results.sh`,
   and fill in the places the workflow marks. The `results` job gives
   BASE-3 to BASE-6 the results of the `lint`, `test`, `audit` and
   `secrets` jobs, and gives the suite `gates` one case per job. trew
   judges BASE-1 from the pin in the index.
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
