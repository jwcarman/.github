# The jwcarman OSS repo standard

What every one of James Carman's open-source Java libraries has, why, and how to check it. It
covers the libraries the `jwcarman` account owns and publishes to Maven Central: accent,
bolt-spring-boot, bulla, codec, continuum, jpa-utils, methodical, migratory, mimeo, nessy, occlude,
odyssey, specular, substrate, varve, who, and oss-parent itself. The Callibrity repositories (mocapi,
ripcurl) are out of scope.

Where this came from: the standard was extracted from Bulla (jwcarman/bulla), the best-structured of
the libraries, plus Specular's mutation testing and who/migratory's CodeQL, and it absorbs the
earlier survey-based proposal (dotfiles `docs/oss-standard.md`, 2026-12-13): its labels,
Dependabot template, repo settings, rulesets and BOM pattern. The design and the plan that built it
are in [`docs/`](docs/).

## The tools that apply it

| Tool | Where | What it does |
|---|---|---|
| `oss-sync` | dotfiles `~/.local/bin` | labels, repo and security settings, rulesets (API, idempotent), and a `chore/oss-standard` PR per repo for `dependabot.yml`. `--dry-run` shows every change. |
| `oss-secrets` | dotfiles `~/.local/bin` | the publish secrets in each repo. Nothing else touches secrets. |
| `oss-repo-standard` | Claude Code skill (claude-config) | audits a repo against this file, and brings its files up to it on a branch: callers, parent POM, docs for agents. Runs `oss-sync` for everything `oss-sync` owns. |

The standard is delivered in three layers:

- **github-defaults**: files in this repo that GitHub uses for every jwcarman repo without its
  own copy.
- **reusable-workflow**: workflows in this repo's `.github/workflows/` that a library calls from
  a ten-line caller file, pinned by commit SHA.
- **oss-parent**: `org.jwcarman:oss-parent`, the parent POM every library's root POM extends.
- **oss-sync**: labels, settings and rulesets, applied through the GitHub API.
- **skill**: items that need per-project judgment, produced by the `oss-repo-standard` Claude
  Code skill.

## How the checks work

Each item has a **Check**: a bash snippet the `oss-repo-standard` audit script runs from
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

**Layer:** github-defaults. GitHub inherits the default forms only when the repo has no
`.github/ISSUE_TEMPLATE/` folder at all; it does not merge file by file. So a library either has
no folder, or keeps the whole folder: its project-specific forms plus copies of the defaults it
still wants and of `config.yml` (which turns off blank issues and links Discussions and security
reporting).

**Fix:** delete `.github/ISSUE_TEMPLATE/` and `.github/pull_request_template.md` when they only
restate the defaults. When a form carries project-specific questions (migratory's bug report
asks which database), keep the folder, with `config.yml` copied from the defaults; the same goes
for a PR template with project-specific checklist items.

**Check:**

```sh
# a kept PR template must say something the default doesn't
if [ -f .github/pull_request_template.md ]; then
  canonical .github/pull_request_template.md 2>/dev/null | cmp -s - .github/pull_request_template.md && exit 2
fi
if [ -d .github/ISSUE_TEMPLATE ]; then
  canonical .github/ISSUE_TEMPLATE/config.yml > /tmp/oss-std-config.$$ 2>/dev/null || exit 2
  cmp -s .github/ISSUE_TEMPLATE/config.yml /tmp/oss-std-config.$$ || { rm -f /tmp/oss-std-config.$$; exit 2; }
  rm -f /tmp/oss-std-config.$$
  # a kept folder must hold something of its own
  for f in .github/ISSUE_TEMPLATE/*; do
    canonical "$f" 2>/dev/null | cmp -s - "$f" || exit 0
  done
  exit 2
fi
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

**Fix:** set the parent to the latest `org.jwcarman:oss-parent`, set `java.release` (not
`java.version`: that is the JVM's own system property), and delete
everything the parent now supplies. A library on `spring-boot-starter-parent` switches to
oss-parent and imports `org.springframework.boot:spring-boot-dependencies` as a BOM in
`dependencyManagement`, restoring any plugin configuration the Boot parent supplied.

**Check:**

```sh
sed -n '/<parent>/,/<\/parent>/p' pom.xml | grep -q '<artifactId>oss-parent</artifactId>' || exit 1
```

## ci-workflow

**What:** `.github/workflows/maven.yml` calls the shared `maven-ci.yml` from a job named `build`.

**Why:** one hardened CI definition: `-Pci` build on every supported JDK (JDK 25 unless the repo
documents why not), secretless SonarQube Cloud analysis that skips cleanly on forks and
Dependabot. Branch protection requires the single check `build / build`.

A library can keep a local job beside the shared one (a Spring Boot "latest" matrix, say). If
the shared job `needs:` it, a failed local job leaves `build / build` pending rather than failed,
which blocks the merge without saying why: let the local job report its own required check
instead.

A library with a long build can set `skip-docs-only: true`: `build / build` then passes without a
build when only docs changed. On `main` it does so only if the commit before has passed, since
`maven-publish.yml` trusts that check. Leave it off where the build reads the docs, as bulla's tests
do.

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

**It runs no tests.** It refuses a tagged commit on which `build / build`, the check of the shared
CI, has not passed. Cut a release from a commit that was pushed to main as the newest one, and wait
for its CI; if the release came too early, re-run the publish job once CI is green.

**It refuses a release that needs a snapshot**, as its parent, a dependency or a plugin, pinned to a
timestamp or not: Central deletes snapshots after about 90 days, and a release can't be changed.

**Lands with oss-parent.** The shared publish collects each module's `*-cyclonedx.json`, the name
oss-parent's `release` profile gives the SBOM; a library's own older CycloneDX setup (writing
`target/bom.json`) fails with "no release files found". Switch both items in one change.

**Modules that aren't published** (examples, benchmarks, test fixtures): there is no workflow
input to exclude them. The module sets `<skipPublishing>true</skipPublishing>` (the Central
publishing plugin honours it) and `<cyclonedx.skip>true</cyclonedx.skip>` in its own
`<properties>`, so it neither deploys nor leaves an SBOM for the release files to pick up.

**Fix:** copy the skill's `templates/maven-publish.yml`; the repo needs the secrets
`CENTRAL_TOKEN_USERNAME`, `CENTRAL_TOKEN_PASSWORD`, `GPG_SIGNING_KEY` and
`GPG_SIGNING_KEY_PASSWORD`.

**Check:**

```sh
uses_shared maven-publish.yml && exit 0
[ -f .github/workflows/maven-publish.yml ] && exit 2
exit 1
```

## snapshot-workflow

**What:** a library whose unreleased builds others depend on publishes them: a job in
`.github/workflows/maven.yml` that needs `build` calls the shared `maven-snapshot.yml`. Optional.

**Why:** a dependent project can build against `X.Y.Z-SNAPSHOT` in CI, without a release. Releases
on Maven Central are permanent, and Central limits how many files a namespace publishes in a month.

**Layer:** reusable-workflow (with oss-parent's `release` profile).

**When it publishes:** on a push to `main`, once `build` has passed, if the version ends in
`-SNAPSHOT`. It skips a commit that `main` has moved past with more than docs. With
`skip-docs-only: true` on the `build` job, a push of docs alone publishes nothing. Snapshots are unsigned, and Central
deletes them after about 90 days. Modules with `skipPublishing` stay out, as in a release.

**Fix:** add this job beside `build`, pinned like it. It uses the secrets `CENTRAL_TOKEN_USERNAME`
and `CENTRAL_TOKEN_PASSWORD`.

```yaml
  snapshot:
    needs: build
    if: needs.build.outputs.docs-only != 'true'
    uses: jwcarman/.github/.github/workflows/maven-snapshot.yml@<sha> # <version>
    permissions:
      contents: read
    secrets: inherit
```

A project that depends on a snapshot adds the repository, for snapshots only:

```xml
<repository>
    <id>central-portal-snapshots</id>
    <url>https://central.sonatype.com/repository/maven-snapshots/</url>
    <releases><enabled>false</enabled></releases>
    <snapshots><enabled>true</enabled></snapshots>
</repository>
```

**Check:**

```sh
uses_shared maven-snapshot.yml && exit 0
exit 3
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

**Fix:** copy the skill's `templates/codeql.yml`. Delete a `.github/codeql/codeql-config.yml`
whose only setting is `paths-ignore: '**/src/test/**'`: that is the shared workflow's default
(`paths-ignore` input).

**Check:**

```sh
uses_shared codeql.yml && exit 0
[ -f .github/workflows/codeql.yml ] && exit 2
exit 1
```

## coverage-per-module

**What:** each module's coverage comes from its own unit tests. No coverage aggregation: no
`jacoco:report-aggregate`, no `*-coverage` module, no `sonar.coverage.jacoco.xmlReportPaths`
pointing a module at another module's report. A module that isn't shipped (a conformance or demo
app, examples, benchmarks) may be left out of coverage with `sonar.coverage.exclusions` in its own
POM.

**Why:** a class is covered when its own module's tests prove its behaviour. Aggregation counts a
line as covered because some other module's tests (often integration tests) happened to run it,
which raises the number without testing anything. A low per-module figure is the signal to write
that module's tests, not to merge reports.

**Layer:** skill.

**Fix:** delete the aggregation module and the aggregate report path, then write unit tests in the
module whose coverage drops until its own JaCoCo report is where it was.

**Check:**

```sh
grep -rl --include=pom.xml -e 'report-aggregate' -e 'jacoco-aggregate' . | grep -q . && exit 2
grep -q 'sonar.coverage.jacoco.xmlReportPaths' pom.xml && exit 2
exit 0
```

## mutation-workflow

**What:** `.github/workflows/mutation.yml` calls the shared `mutation.yml`, and
`arcmutate-licence.txt` sits at the repository root, identical to the copy in this repository.
PIT with [Arcmutate](https://www.arcmutate.com): a pull request mutates only the lines it changed
and gets a summary comment and annotations on surviving mutants; a push to `main`, a weekly
schedule and a manual run mutate everything, incrementally, keeping Arcmutate's history on the
`pitest-history` branch.

**Why:** coverage says a line ran; mutation testing says a test would notice it changing.
Changed-lines runs and kept history keep it from taking hours.

**Layer:** reusable-workflow (with oss-parent's `pitest-maven` configuration, which needs the
licence: without it every PIT run fails with "No licence found").

**Fix:** in the pull request that moves the library onto oss-parent 1.2.0 or later:
- copy the skill's `templates/mutation.yml`;
- add `arcmutate-licence.txt`, copied from this repository, so the first mutation run finds it
  (`oss-sync` adds the licence only to libraries already on oss-parent, and renews it after);
- move any pitest configuration a profile adds (a `pit` or `pitest` profile with `jvmArgs`, a
  `-javaagent`, extra classpath elements) into the plain build, and delete the profile: the
  shared workflow runs PIT with no profile, so profile-only settings are silently lost;
- update docs that mention the old profile (`git grep -n -- '-Ppit'`).

The licence covers packages under `org.jwcarman`, so a library with another base package can't
use it.

**Check:**

```sh
[ -f arcmutate-licence.txt ] || exit 1
canonical arcmutate-licence.txt | cmp -s - arcmutate-licence.txt || exit 2
uses_shared mutation.yml && exit 0
[ -f .github/workflows/mutation.yml ] && exit 2
exit 1
```

## dependabot

**What:** `.github/dependabot.yml` in the standard form, for the `maven` and `github-actions`
ecosystems, weekly on Monday 09:00 America/New_York, `reviewers: [jwcarman]`:

- maven: labels `dependencies`, `automated`; commit prefix `deps`; up to 10 PRs; the standard
  groups `testing` (`org.junit*`, `org.assertj*`, `org.mockito*`) and `build-plugins`
  (`org.apache.maven.plugins*`, `org.jacoco*`, `org.sonarsource*`, `com.diffplug.spotless*`),
  minor and patch.
- github-actions: labels `dependencies`, `github-actions`, `automated`; commit prefix `ci`; up to 5
  PRs. This is what keeps the pinned SHAs of the shared workflows current.
- Slots the repo owns: its `ignore:` entries (each with a comment saying why and when to remove it),
  extra groups, and extra ecosystems (who's `npm`, labelled `dependencies`, `javascript`).

**Why:** dependencies, the parent POM and the shared workflows all stay current through PRs that
CI gates. Dependabot config is not inherited from this repo.

**Layer:** oss-sync (renders the template and keeps the repo's slots).

**Fix:** `oss-sync <owner/repo>`.

**Check:**

```sh
f=.github/dependabot.yml
[ -f "$f" ] || exit 1
grep -q 'package-ecosystem: *"\{0,1\}maven' "$f" && grep -q 'package-ecosystem: *"\{0,1\}github-actions' "$f" || exit 2
grep -q '"\{0,1\}automated' "$f" && grep -q '"\{0,1\}github-actions"\{0,1\} *$' "$f" || exit 2
grep -q 'jwcarman' "$f" || exit 2
```

## labels

**What:** the 12 standard labels: GitHub's 9 defaults (bug, documentation, duplicate,
enhancement, good first issue, help wanted, invalid, question, wontfix) plus `dependencies`
(0366d6), `automated` (ededed) and `github-actions` (000000). Repos with an npm ecosystem add
`javascript`.

**Why:** Dependabot only applies labels that exist; a missing one is an error on every PR.

**Layer:** oss-sync.

**Fix:** `oss-sync <owner/repo>`.

**Check:**

```sh
r=$(git remote get-url origin | sed -E 's#^.*[:/]([^/]+/[^/]+)$#\1#; s#\.git$##')
have=$(gh label list -R "$r" --limit 200 --json name -q '.[].name' 2>/dev/null) || exit 1
for l in dependencies automated github-actions bug documentation enhancement question; do
  grep -qx "$l" <<< "$have" || exit 1
done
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

## maven-cache

**What:** a workflow of the library's own that runs Maven (beyond the shared ones' callers) caches
`~/.m2` the way the shared `maven-ci.yml` does, not with `setup-java`'s `cache: maven`, and
passes the same resolver retry settings in `MAVEN_ARGS` and the same `wget` ones in `~/.wgetrc`.

**Why:** Maven Central throttles GitHub's shared runners with HTTP 429. `cache: maven` restores
only an exact match of the poms' hash, so any pom change starts every job with an empty
repository, all at once. The shared pattern restores the newest cache and fetches only the
difference, saves from the default branch only (pull requests read it), leaves snapshots out,
and raises Maven's three retries of a 429 to ten. The Maven wrapper downloads Maven with `wget`
before those settings can apply, and `wget` gives up on the first 429 unless told otherwise.

**Layer:** skill.

**Fix:** in each such workflow, drop `cache: maven` and copy from `maven-ci.yml` the `MAVEN_ARGS`
env, the `Retry the Maven wrapper's download` and `Restore the Maven cache` steps and, for a
workflow that runs on the default branch, the two steps that save it. Give its key a name of its own
(`maven-v1-<os>-<job>-`), keeping the fallback `maven-v1-<os>-`.

**Check:**

```sh
ls .github/workflows/*.y*ml >/dev/null 2>&1 || exit 3
grep -lqE '^\s*cache:\s*maven\s*$' .github/workflows/*.y*ml && exit 2
exit 0
```

## readme-badges

**What:** the README opens with the badge block: CI, license, Java version, Maven Central,
javadoc, the five SonarQube Cloud badges and OpenSSF Scorecard. Mutation results are reported on
each pull request instead of as a badge.

**Why:** a visitor sees the project's health at a glance.

**Layer:** skill.

**Fix:** copy the skill's `templates/readme-badges.md`, filled in.

**Check:**

```sh
[ -f README.md ] || exit 1
n=0
for p in 'actions/workflows' 'maven-central' 'sonarcloud.io' 'scorecard'; do
  grep -q "$p" README.md && n=$((n + 1))
done
[ "$n" = 4 ] && exit 0
[ "$n" = 0 ] && exit 1
exit 2
```

## readme-acknowledgements

**What:** a library that runs the mutation workflow has an `## Acknowledgements` section in its
README, just above `## License`, thanking Arcmutate for the free licence.

**Why:** Arcmutate gives these libraries its licence free of charge; the README says so and says
thank you.

**Layer:** skill.

**Fix:** copy the skill's `templates/readme-acknowledgements.md` above `## License`.

**Check:**

```sh
[ -f arcmutate-licence.txt ] || exit 3
[ -f README.md ] || exit 1
grep -q '^## Acknowledgements' README.md || exit 1
awk '/^## Acknowledgements/{f=1;next} /^## /{f=0} f' README.md | grep -q 'arcmutate.com' || exit 2
exit 0
```

## changelog

**What:** `CHANGELOG.md` in Keep a Changelog form, with `## [X.Y.Z] - YYYY-MM-DD` headers and
no `v` prefix.

**Why:** users see what changed in each release; the `cutting-oss-release` skill maintains it.

**Layer:** skill.

**Fix:** copy the skill's `templates/CHANGELOG.md`, filled in.

**Check:**

```sh
[ -f CHANGELOG.md ] || exit 1
grep -q '^## \[' CHANGELOG.md || exit 2
```

## llms-txt

**What:** `llms.txt` at the root: a one-paragraph summary, the Maven coordinates, and the rules
an agent needs to use the library correctly. Every page it links to, and every page in the docs
site's menu, is also listed under `llmstxt` in `mkdocs.yml`.

**Why:** coding agents read it before writing code against the library. Only the pages listed under
`llmstxt` get the Markdown copy that `llms.txt` links to, and a place in the site's own index; for
the others, the link is dead.

**Layer:** skill (drafted for review).

**Fix:** draft from the skill's `templates/llms.txt.md`. Add a page that is missing to the
`llmstxt` sections, with a few words on what it answers.

**Check:**

```sh
[ -f llms.txt ] || exit 1
[ -f mkdocs.yml ] || exit 0
# a/index.md and a.md are published at the same address
pages() { grep -v '://' | grep -oE '[A-Za-z0-9_./*-]+\.md' | sed -E 's#(.)/index\.md$#\1.md#'; }
listed=$(awk '/^ *- llmstxt:/ {on=1; next} on && /^[a-z_]+:/ {exit} on' mkdocs.yml | pages)
menu=$(awk '/^nav:/ {on=1; next} on && /^[a-z_]+:/ {exit} on' mkdocs.yml | pages)
linked=$(grep -oE 'https://jwcarman\.org/[^ )]+/index\.md' llms.txt | sed -E 's#https://jwcarman\.org/[^/]+/##' | pages)
for page in $linked ${listed:+$menu}; do
  for entry in $listed; do case $page in $entry) continue 2 ;; esac; done
  echo "not listed under llmstxt: $page" >&2
  exit 2
done
```

## context7-json

**What:** `context7.json` at the root, claiming the library on Context7: `url` and `public_key` together,
and rules of at most 255 characters each.

**Why:** agents that look up documentation through Context7 get this library's current docs. Context7
skips a longer rule, and a `url` without its `public_key`, with only a line in its parse log.

**Layer:** skill.

**Fix:** copy the skill's `templates/context7.json`, filled in. Its `public_key` belongs to the
jwcarman account, is the same in every library, and is meant to be public. Split a rule that is too long.
For a library that is new on Context7: merge the file first, add and claim the library there, set it to read its
configuration from `context7.json` and not from the dashboard, and refresh it. Then compare the rules Context7
shows with the file, since it can leave one out without an error.

**Check:**

```sh
[ -f context7.json ] || exit 1
jq -e 'has("url") and has("public_key") and all(.rules[]?; length <= 255)' context7.json || exit 2
```

## docs-site

**What:** an MkDocs Material site (`mkdocs.yml`, `docs/`) at `https://jwcarman.org/<lib>/`
with getting started, guides and the API docs. The shared `docs.yml` installs what
`docs/requirements.txt` lists, and `exclude_docs` in `mkdocs.yml` keeps that file off the site.

**Why:** the README stays short and the docs have room to explain.

**Layer:** skill.

**Fix:** copy the skill's `templates/mkdocs.yml`, `templates/docs-index.md` (to `docs/index.md`) and
`templates/docs-requirements.in` (to `docs/requirements.in`), filled in, and generate
`docs/requirements.txt` with the command at the top of `requirements.in`. Turn on GitHub Pages with
GitHub Actions as its source (the repository's Settings, Pages), or the docs workflow cannot deploy.

**Check:**

```sh
[ -f mkdocs.yml ] || exit 1
[ -f docs/requirements.in ] && [ -f docs/requirements.txt ] || exit 2
grep -qE '^ +/requirements\.\*' mkdocs.yml || exit 2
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

## link-previews

**What:** a docs link shared on LinkedIn, Slack or X shows a title, a description and an image:

- `docs/overrides/main.html` is byte-identical to this repo's, and `mkdocs.yml` names
  `docs/overrides` as the theme's `custom_dir`. It writes the Open Graph tags on every page.
- `docs/assets/social-card.png` is the library's own share image, a PNG of 1200 x 630 pixels.
- `mkdocs.yml` sets `site_url` and `site_description`. A page people are likely to share has its own
  `description` in its front matter; the others use `site_description`.

**Why:** without the tags a shared link is a bare title, and most sites do not show an SVG.

**Layer:** skill.

**Fix:** copy this repo's `docs/overrides/main.html`, make the image with the `oss-brand-kit`
skill's `social_card.py`, and in `mkdocs.yml` set `custom_dir: docs/overrides` under `theme:` and
add `overrides/` to `exclude_docs`.

**Check:**

```sh
f=docs/overrides/main.html
png=docs/assets/social-card.png
[ -f mkdocs.yml ] || exit 3
[ -f "$f" ] && [ -f "$png" ] || exit 1
canonical "$f" | cmp -s - "$f" || exit 2
grep -Eq '^  custom_dir: docs/overrides/?$' mkdocs.yml || exit 2
grep -q '^site_url: .*/$' mkdocs.yml && grep -q '^site_description: .' mkdocs.yml || exit 2
# a PNG's width and height are bytes 16 to 23
[ "$(od -An -tx1 -j16 -N8 "$png" | tr -d ' \n')" = 000004b000000276 ] || exit 2
```

## site-analytics

**What:** every page of the docs site carries the Cloudflare Web Analytics counter of jwcarman.org. The
shared `docs/overrides/main.html` writes it, so a site that has the current copy has the counter.

**Why:** page views show which docs people read. One token covers every site under jwcarman.org, and it
is public, since every page carries it. The counter sets no cookies.

**Layer:** skill.

**Fix:** copy this repo's `docs/overrides/main.html`, and in `mkdocs.yml` set
`custom_dir: docs/overrides` under `theme:` and add `overrides/` to `exclude_docs`.

**Check:**

```sh
f=docs/overrides/main.html
[ -f mkdocs.yml ] || exit 3
[ -f "$f" ] || exit 1
grep -Eq '^  custom_dir: docs/overrides/?$' mkdocs.yml || exit 2
canonical "$f" | cmp -s - "$f" || exit 2
```

## repo-settings

**What:**

| Setting | Standard |
|---|---|
| Private vulnerability reporting | on |
| Secret scanning, push protection | on |
| Dependabot alerts and security updates | on |
| Delete branch on merge | on |
| Merge commits | off (squash and rebase only) |
| Wiki, Projects | off (docs live in `docs/`) |
| Ruleset `Protect main` | no deletion, no force-push, linear history, PR required (0 approvals, stale reviews dismissed, threads resolved, squash/rebase only), required check `build / build`, no bypass actors |
| Ruleset `Release tags are immutable` | `refs/tags/[0-9]*.[0-9]*.[0-9]*`: no deletion, no update, no force-push |
| Pages | built by GitHub Actions (repos with a docs site) |

Exceptions: bulla's `Protect main` has an admin bypass (feature work goes straight to main), and
jpa-utils keeps its `Copilot review for default branch` ruleset.

**Why:** these can't be expressed in files, and they are what makes the workflows' guarantees
hold: a release from main only means something if main is protected.

**Layer:** oss-sync. It creates a ruleset only when none of that name exists and never updates
one, so a repo whose `Protect main` still requires the old check `build` is updated by hand (the
skill does it with `gh api`, after asking).

**Fix:** `oss-sync <owner/repo>`, then fix the required check name if it predates `build / build`.

**Check:**

```sh
r=$(git remote get-url origin | sed -E 's#^.*[:/]([^/]+/[^/]+)$#\1#; s#\.git$##')
gh api "repos/$r/private-vulnerability-reporting" -q .enabled 2>/dev/null | grep -q true || exit 1
j=$(gh api "repos/$r" 2>/dev/null) || exit 1
[ "$(jq -r .delete_branch_on_merge <<< "$j")" = true ] || exit 2
[ "$(jq -r .allow_merge_commit <<< "$j")" = false ] || exit 2
names=$(gh api "repos/$r/rulesets" -q '.[].name' 2>/dev/null)
grep -qx 'Protect main' <<< "$names" && grep -qx 'Release tags are immutable' <<< "$names" || exit 2
id=$(gh api "repos/$r/rulesets" -q '.[] | select(.name=="Protect main") | .id')
gh api "repos/$r/rulesets/$id" -q '.rules[] | select(.type=="required_status_checks") | .parameters.required_status_checks[].context' | grep -qx 'build / build' || exit 2
```

## bom-flatten

**What:** a `*-bom` module has the repo's root POM as its `<parent>`, and binds
`flatten-maven-plugin` (`<flattenMode>bom</flattenMode>`, executions `flatten` at
`process-resources` and `flatten-clean` at `clean`). The plugin's version comes from oss-parent.
The BOM is listed before the modules that read its flattened POM.

**Why:** the published BOM carries only dependency management, and the publish workflow needs no
`-DprocessAllModules`.

**Layer:** skill.

**Fix:** copy the skill's `templates/bom-pom.xml` to `<lib>-bom/pom.xml`, filled in, with one entry for
each published module.

**Check:**

```sh
bom=$(ls -d *-bom 2>/dev/null | head -1)
[ -n "$bom" ] || exit 3
grep -q '<parent>' "$bom/pom.xml" && grep -q '<flattenMode>bom</flattenMode>' "$bom/pom.xml" || exit 2
```

## fuzzing

**What:** a fuzzing workflow (Jazzer, or ClusterFuzzLite) for code that parses untrusted bytes.

**Why:** parsers fail on inputs nobody thought to write a test for.

**Layer:** skill. Opt-in: only libraries that parse untrusted input (bulla, codec, migratory,
who).

**Fix:** follow Bulla's `fuzz.yml` and `.clusterfuzzlite/`.

**Check:**

```sh
compgen -G '.github/workflows/*fuzz*.y*ml' >/dev/null && exit 0
compgen -G '.github/workflows/cflite*.y*ml' >/dev/null && exit 0
exit 3
```

---

## Open questions

Carried over from the earlier proposal; undecided, so not yet part of the standard.

- **Sonar quality gate:** wait for the gate in CI (`-Dsonar.qualitygate.wait=true`, so the job
  fails when the gate fails), or keep analysis informational as the shared workflow does today?
- **Dependabot `reviewers`:** GitHub may be moving this to CODEOWNERS; unverified.
- **Coverage thresholds:** every library has a JaCoCo `check`; the limits differ and were never
  compared.
- **Repo-specific drift for James to decide:** continuum and nessy suppress Sonar rules through
  `sonar.issue.ignore.multicriteria`; migratory and who ignore `org.springframework.boot:*` and
  `io.opentelemetry.instrumentation:*` in Dependabot with no version bound; bolt-spring-boot builds
  on JDK 21.
