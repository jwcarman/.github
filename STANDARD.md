# The jwcarman OSS repo standard

What every one of James Carman's open-source Java libraries has, why, and how to check it. It
covers the libraries the `jwcarman` account owns and publishes to Maven Central under
`org.jwcarman`.

Where this came from: the standard was extracted from Bulla (jwcarman/bulla), the best-structured of
the libraries, plus Specular's mutation testing and who/migratory's CodeQL. The design and the
plan that built it are in [`docs/`](docs/).

The standard is delivered in three layers:

- **github-defaults**: files in this repo that GitHub uses for every jwcarman repo without its
  own copy.
- **reusable-workflow**: workflows in this repo's `.github/workflows/` that a library calls from
  a ten-line caller file, pinned by commit SHA.
- **oss-parent**: `org.jwcarman:oss-parent`, the parent POM every library's root POM extends.
- **skill**: items that need per-project judgment, produced by the `oss-repo-standard` Claude
  Code skill.

## How the checks work

Each item has a **Check**: a POSIX shell snippet the `oss-repo-standard` audit script runs from
the library's root directory. Its exit status is the item's status:

| Exit | Status |
|---|---|
| 0 | `ok` |
| 1 | `missing` |
| 2 | `diverged` (present, but not in the standard's form) |
| 3 | `n/a` (does not apply to this repo) |
| 4 | `ok (inherited)` (supplied by this repo's defaults) |

The audit script defines these helpers for the snippets:

- `owner`: prints the GitHub owner of the repo's `origin` remote.
- `uses_shared <workflow>`: succeeds if any file in `.github/workflows/` calls
  `jwcarman/.github/.github/workflows/<workflow>@<40-hex SHA>`.
- `canonical <path>`: prints this repo's file `<path>` from `main` to stdout.

---

## community-files

**What:** `CODE_OF_CONDUCT.md`, `SECURITY.md`, `SUPPORT.md` and `CONTRIBUTING.md`.

**Why:** they tell users how to get help, report vulnerabilities privately and contribute, and
OpenSSF Scorecard scores the security policy.

**Layer:** github-defaults. A library keeps its own copy only when it has project-specific
content (Bulla's CONTRIBUTING and SECURITY, for example).

**Fix:** delete copies that only restate the defaults; for project-specific content, keep the
file and make sure it covers everything the default does.

**Check:**

```sh
inherited=0
for f in CODE_OF_CONDUCT.md SECURITY.md SUPPORT.md CONTRIBUTING.md; do
  [ -f "$f" ] || [ -f ".github/$f" ] || [ -f "docs/$f" ] || inherited=1
done
[ "$inherited" = 0 ] && exit 0
[ "$(owner)" = jwcarman ] && exit 4
exit 1
```

## issue-templates-inherited

**What:** the bug report, feature request and question issue forms, and the pull request
template.

**Why:** structured reports save a round trip, and the security warning on the bug form keeps
vulnerabilities out of public issues.

**Layer:** github-defaults. A repo with any file in its own `.github/ISSUE_TEMPLATE/` inherits
none of the default forms, so libraries don't keep their own.

**Fix:** delete `.github/ISSUE_TEMPLATE/` and `.github/pull_request_template.md`, unless they
carry project-specific questions.

**Check:**

```sh
[ -d .github/ISSUE_TEMPLATE ] && exit 2
[ -f .github/pull_request_template.md ] && exit 2
[ "$(owner)" = jwcarman ] && exit 4
exit 1
```

## maven-wrapper

**What:** `mvnw`, `mvnw.cmd` and `.mvn/wrapper/maven-wrapper.properties`.

**Why:** the build uses one Maven version everywhere, and the shared workflows call `./mvnw`.

**Layer:** skill.

**Fix:** `mvn wrapper:wrapper -Dtype=only-script`, then commit the three files.

**Check:**

```sh
[ -x mvnw ] && [ -f .mvn/wrapper/maven-wrapper.properties ] || exit 1
```

## oss-parent

**What:** the root `pom.xml`'s parent is `org.jwcarman:oss-parent` (a multi-module library's
own `<lib>-parent` is the root and extends it).

**Why:** plugin versions, the `ci`, `release`, `pitest` and `license` profiles, and the
release metadata live in one place.

**Layer:** oss-parent.

**Fix:** set the parent to the latest `org.jwcarman:oss-parent`, set `java.version`, and delete
everything the parent now supplies. A library on `spring-boot-starter-parent` switches to
oss-parent and imports `org.springframework.boot:spring-boot-dependencies` as a BOM in
`dependencyManagement`, restoring any plugin configuration the Boot parent supplied.

**Check:**

```sh
sed -n '/<parent>/,/<\/parent>/p' pom.xml | grep -q '<artifactId>oss-parent</artifactId>' || exit 1
```

## ci-workflow

**What:** `.github/workflows/maven.yml` calls the shared `maven-ci.yml` from a job named `ci`.

**Why:** one hardened CI definition: `-Pci` build on every supported JDK, secretless SonarQube
Cloud analysis that skips cleanly on forks and Dependabot. Branch protection requires
`ci / result`.

**Layer:** reusable-workflow.

**Fix:** copy the skill's `templates/maven.yml`.

**Check:**

```sh
uses_shared maven-ci.yml && exit 0
[ -f .github/workflows/maven.yml ] && exit 2
exit 1
```

## publish-workflow

**What:** `.github/workflows/maven-publish.yml` calls the shared `maven-publish.yml` on
`release: created`.

**Why:** tag validation, main-only releases, GPG signing, CycloneDX SBOMs and SLSA build
provenance attached to every GitHub release.

**Layer:** reusable-workflow.

**Fix:** copy the skill's `templates/maven-publish.yml`; the repo needs the secrets
`CENTRAL_TOKEN_USERNAME`, `CENTRAL_TOKEN_PASSWORD`, `GPG_SIGNING_KEY` and
`GPG_SIGNING_KEY_PASSWORD`.

**Check:**

```sh
uses_shared maven-publish.yml && exit 0
[ -f .github/workflows/maven-publish.yml ] && exit 2
exit 1
```

## api-docs-workflow

**What:** `.github/workflows/api-docs.yml` calls the shared `api-docs.yml` on each release.

**Why:** every release's aggregated Javadoc stays published under `api/<version>/`, with
`api/latest/`.

**Layer:** reusable-workflow.

**Fix:** copy the skill's `templates/api-docs.yml`.

**Check:**

```sh
uses_shared api-docs.yml && exit 0
[ -f .github/workflows/api-docs.yml ] && exit 2
exit 1
```

## docs-workflow

**What:** `.github/workflows/docs.yml` calls the shared `docs.yml`.

**Why:** the docs site builds with `mkdocs --strict` and publishes to GitHub Pages with the API
docs beside it.

**Layer:** reusable-workflow.

**Fix:** copy the skill's `templates/docs.yml`.

**Check:**

```sh
uses_shared docs.yml && exit 0
[ -f .github/workflows/docs.yml ] && exit 2
exit 1
```

## scorecard-workflow

**What:** `.github/workflows/scorecard.yml` calls the shared `scorecard.yml`.

**Why:** OpenSSF Scorecard grades the repo's supply-chain practices and publishes the badge.

**Layer:** reusable-workflow.

**Fix:** copy the skill's `templates/scorecard.yml`.

**Check:**

```sh
uses_shared scorecard.yml && exit 0
[ -f .github/workflows/scorecard.yml ] && exit 2
exit 1
```

## codeql-workflow

**What:** `.github/workflows/codeql.yml` calls the shared `codeql.yml`.

**Why:** static analysis for security bugs on every push and PR.

**Layer:** reusable-workflow.

**Fix:** copy the skill's `templates/codeql.yml`.

**Check:**

```sh
uses_shared codeql.yml && exit 0
[ -f .github/workflows/codeql.yml ] && exit 2
exit 1
```

## mutation-workflow

**What:** `.github/workflows/mutation.yml` calls the shared, incremental `mutation.yml` for
every published module, on pushes to main.

**Why:** coverage says a line ran; mutation testing says a test would notice it changing. The
history on the `pitest-history` branch keeps runs incremental instead of hours long.

**Layer:** reusable-workflow (with the oss-parent `pitest` profile).

**Fix:** copy the skill's `templates/mutation.yml`, list the modules, and add the
`STRYKER_DASHBOARD_API_KEY` secret for the badge.

**Check:**

```sh
uses_shared mutation.yml && exit 0
[ -f .github/workflows/mutation.yml ] && exit 2
exit 1
```

## dependabot

**What:** `.github/dependabot.yml` covering the `maven` and `github-actions` ecosystems.

**Why:** dependencies, the parent POM and the pinned workflow SHAs all stay current through
PRs that CI gates. Dependabot config is not inherited from this repo.

**Layer:** skill.

**Fix:** copy the skill's `templates/dependabot.yml`.

**Check:**

```sh
f=.github/dependabot.yml
[ -f "$f" ] || exit 1
grep -q 'package-ecosystem: *"\{0,1\}maven' "$f" && grep -q 'package-ecosystem: *"\{0,1\}github-actions' "$f" || exit 2
```

## actions-pinned

**What:** every `uses:` of a third-party action or workflow is pinned to a full commit SHA with
a version comment, and every workflow sets `permissions:`.

**Why:** a tag can be moved; a SHA can't. Least-privilege tokens limit what a compromised step
can do.

**Layer:** skill.

**Fix:** resolve each tag with `git ls-remote` and pin it; add `permissions: contents: read` at
the top of each workflow.

**Check:**

```sh
ls .github/workflows/*.y*ml >/dev/null 2>&1 || exit 1
if grep -h 'uses:' .github/workflows/*.y*ml | grep -v 'uses: *\./' | grep -vqE '@[0-9a-f]{40}'; then exit 2; fi
for w in .github/workflows/*.y*ml; do grep -q '^permissions:' "$w" || exit 2; done
```

## readme-badges

**What:** the README opens with the badge block: CI, license, Java version, Maven Central,
javadoc, the five SonarQube Cloud badges, OpenSSF Scorecard and the mutation score (one per
module in a multi-module library).

**Why:** a visitor sees the project's health at a glance.

**Layer:** skill.

**Fix:** copy the skill's `templates/readme-badges.md`, filled in.

**Check:**

```sh
[ -f README.md ] || exit 1
n=0
for p in 'actions/workflows' 'maven-central' 'sonarcloud.io' 'scorecard' 'stryker-mutator'; do
  grep -q "$p" README.md && n=$((n + 1))
done
[ "$n" = 5 ] && exit 0
[ "$n" = 0 ] && exit 1
exit 2
```

## changelog

**What:** `CHANGELOG.md` in Keep a Changelog form, with `## [X.Y.Z] - YYYY-MM-DD` headers and
no `v` prefix.

**Why:** users see what changed in each release; the `cutting-oss-release` skill maintains it.

**Layer:** skill.

**Fix:** create it with an `## [Unreleased]` section.

**Check:**

```sh
[ -f CHANGELOG.md ] || exit 1
grep -q '^## \[' CHANGELOG.md || exit 2
```

## llms-txt

**What:** `llms.txt` at the root: a one-paragraph summary, the Maven coordinates, and the rules
an agent needs to use the library correctly.

**Why:** coding agents read it before writing code against the library.

**Layer:** skill (drafted for review).

**Fix:** draft from the skill's `templates/llms.txt.md`.

**Check:**

```sh
[ -f llms.txt ] || exit 1
```

## context7-json

**What:** `context7.json` at the root, claiming the library on Context7.

**Why:** agents that look up documentation through Context7 get this library's current docs.

**Layer:** skill.

**Fix:** copy the skill's `templates/context7.json`, filled in.

**Check:**

```sh
[ -f context7.json ] || exit 1
```

## library-skill

**What:** `skills/<lib>/SKILL.md`, the Claude Code skill the library ships for the agents that
use it.

**Why:** an agent using the library gets its setup, idioms and traps without reading every
page of the docs.

**Layer:** skill (written with the `library-skill` skill).

**Fix:** run the `library-skill` skill.

**Check:**

```sh
ls skills/*/SKILL.md >/dev/null 2>&1 || exit 1
```

## docs-site

**What:** an MkDocs Material site (`mkdocs.yml`, `docs/`) at `https://jwcarman.org/<lib>/`
with getting started, guides and the API docs.

**Why:** the README stays short and the docs have room to explain.

**Layer:** skill.

**Fix:** scaffold `mkdocs.yml` and `docs/index.md` from an existing library's.

**Check:**

```sh
[ -f mkdocs.yml ] || exit 1
```

## docs-theme

**What:** `docs/stylesheets/jwcarman.css` is byte-identical to this repo's
`docs/jwcarman.css`.

**Why:** every library's docs share one look; the copy drifts unless it is checked.

**Layer:** skill.

**Fix:** copy this repo's `docs/jwcarman.css` over it.

**Check:**

```sh
f=docs/stylesheets/jwcarman.css
[ -f mkdocs.yml ] || exit 3
[ -f "$f" ] || exit 1
canonical docs/jwcarman.css | cmp -s - "$f" || exit 2
```

## repo-settings

**What:** private vulnerability reporting on, secret scanning with push protection on, a
ruleset on `main` (pull request, required check `ci / result`, linear history), and Pages
built by GitHub Actions.

**Why:** these can't be expressed in files, and they are what makes the workflows' guarantees
hold (a release from main only means something if main is protected).

**Layer:** skill (applied with `gh` after asking).

**Fix:** the skill's apply mode, item `repo-settings`.

**Check:**

```sh
r=$(git remote get-url origin | sed -E 's#^.*[:/]([^/]+/[^/]+)$#\1#; s#\.git$##')
gh api "repos/$r/private-vulnerability-reporting" -q .enabled 2>/dev/null | grep -q true || exit 1
[ "$(gh api "repos/$r/rulesets" -q length 2>/dev/null)" -gt 0 ] 2>/dev/null || exit 2
```

## fuzzing

**What:** a fuzzing workflow (Jazzer, or ClusterFuzzLite) for code that parses untrusted bytes.

**Why:** parsers fail on inputs nobody thought to write a test for.

**Layer:** skill. Opt-in: only libraries that parse untrusted input (bulla, codec, migratory,
who).

**Fix:** follow Bulla's `fuzz.yml` and `.clusterfuzzlite/`.

**Check:**

```sh
ls .github/workflows/*fuzz*.y*ml .github/workflows/cflite*.y*ml >/dev/null 2>&1 && exit 0
exit 3
```
