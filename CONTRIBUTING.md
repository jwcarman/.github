# Contributing

Thanks for your interest in contributing! Pull requests, issues, and feedback are welcome. This
guide covers every open-source library by James Carman (@jwcarman) that doesn't publish its
own `CONTRIBUTING.md`.

## How to Contribute

### Reporting Bugs

Open an issue with the *Bug Report* form and include:
- a clear description of the problem;
- steps to reproduce it;
- expected and actual behavior;
- the library version and Java version (and Spring Boot version, if relevant).

**Security issues go to the [Security Policy](SECURITY.md), not to issues.**

### Requesting Features

Check whether a request already exists. If not, open an issue describing the feature, why it
is useful, and a concrete use case.

### Submitting a Pull Request

1. **Fork** the repository and branch from `main`.
2. Make your changes, with tests.
3. Run what CI runs:
   ```bash
   ./mvnw -Pci clean verify
   ```
4. Open a pull request and fill in the template.

For anything larger than a small fix, open an issue first to discuss the approach.

## Building

You need the JDK the README names. The Maven wrapper brings its own Maven.

```bash
./mvnw clean verify          # compile, format check, unit and integration tests
./mvnw -Pci clean verify     # what CI runs: adds JaCoCo coverage, license headers,
                             # dependency analysis and enforcer rules
./mvnw spotless:apply        # fix formatting (google-java-format)
./mvnw -Plicense license:format   # add missing license headers
```

Mutation testing (PIT) runs in CI on every push to `main`. To run it locally:

```bash
./mvnw -Ppitest test-compile org.pitest:pitest-maven:mutationCoverage
```

Local runs are incremental: PIT keeps its history in `~/.pitest-history/`, so later runs only
re-test what changed.

## GitHub Actions workflows

Every workflow follows the same rules (OpenSSF Scorecard checks most of them):

- **Actions pinned by full commit SHA**, with the version in a comment:
  `uses: actions/checkout@3d3c42e5aac5ba805825da76410c181273ba90b1 # v7.0.1`.
- **Least privilege:** `permissions: contents: read` at the top level; each job asks only for
  what it needs, with a comment saying why.
- **No untrusted input in `run:` scripts:** pass values such as a release tag through `env:`.
- **Lint** with [`actionlint`](https://github.com/rhysd/actionlint) before committing.

Most workflows are thin callers of the shared ones in
[jwcarman/.github](https://github.com/jwcarman/.github/tree/main/.github/workflows).

## Code Style and Conventions

- **Formatting:** Google Java Format, enforced by Spotless.
- **License headers:** Apache 2.0 headers on all source files.
- **No `@SuppressWarnings`**, `//NOSONAR` or other suppression. Fix the underlying issue.
- **No star imports**, static ones included, and no fully-qualified type names in code.
- **Tests:** JUnit 5 and AssertJ, `snake_case` method names with
  `@DisplayNameGeneration(DisplayNameGenerator.ReplaceUnderscores.class)`, and a `@Nested`
  class per behaviour.

### SonarQube Cloud rules contributors trip on

CI analyzes every pull request on SonarQube Cloud. These come up most often:

- **S5778:** an `assertThatThrownBy` or `assertThrows` lambda holds exactly one call that can
  throw. Build its arguments before the lambda.
- **S5976:** tests that differ only in their inputs become one `@ParameterizedTest`.
- **S1144:** no unused private methods, fields or constructors.
- **S3776:** keep cognitive complexity low; extract methods instead of nesting.
- **S5838:** use AssertJ's dedicated assertions, such as `hasToString(x)` rather than
  `assertThat(a.toString()).isEqualTo(x)`.
- **S6206:** a class that could be a record is one.
- **S7467:** unused catch or pattern variables are `_`.
- **S2093:** try-with-resources for anything closeable.

### Commit Messages

Follow conventional commit format:
- `feat: add a new option`
- `fix: reject a malformed input`
- `docs: explain the configuration`
- `test: cover the empty case`
- `refactor: extract the parser`

## Community Standards

By participating, you agree to abide by the [Code of Conduct](CODE_OF_CONDUCT.md).

## License

By contributing, you agree that your contributions will be licensed under the Apache License
2.0.
