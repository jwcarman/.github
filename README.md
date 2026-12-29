# jwcarman/.github

The shared foundation of James Carman's open-source Java libraries:

- [`STANDARD.md`](STANDARD.md): what every library has, why, and how to check it.
- Default community files (Code of Conduct, Security Policy, Support, Contributing, issue forms,
  PR template), which GitHub uses for every `jwcarman` repository without its own.
- Reusable workflows in [`.github/workflows/`](.github/workflows/): CI, publishing to Maven
  Central, API docs and docs site, OpenSSF Scorecard, CodeQL and incremental mutation testing.
  Each is exercised by `selftest.yml` against the fixture projects in [`fixtures/`](fixtures/).
- [`docs/jwcarman.css`](docs/jwcarman.css): the canonical docs theme.
- [`docs/overrides/main.html`](docs/overrides/main.html): the link-preview tags and page-view counter
  every docs site adds.

Libraries call the workflows pinned to a release's commit SHA, and Dependabot proposes bumps.
