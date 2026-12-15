# Working on ruby-standards

[README.md](README.md) indexes the repository.

- A rule is one table row: its ID, its concern group from crumbkit/standards'
  groups.toml, its statement, its check and where it applies.
- A rule names the cheapest check that can enforce it.
- A rule gives a reason in the profile's Reasons section only when the
  reason is not obvious.
- A rule has one home. Other files cite its ID.
- A new rule names, in its pull request, the failure it prevents in an
  application that adopts it.
- Rule IDs are never renumbered. A withdrawn rule stays in its table, marked
  withdrawn.
- Rules describe general patterns, never the internals of an application
  that adopts them.
- Write plain declarative sentences with a named subject.

Before every push, run:

```sh
sh tests/pins.sh
sh tests/compliance-results.sh
```
