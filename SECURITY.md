# Security Policy

This policy covers every open-source library by James Carman (@jwcarman) that doesn't publish
its own. A library with a `SECURITY.md` of its own follows that one.

## Supported Versions

| Version | Supported |
| ------- | --------- |
| Latest release | Yes |
| Older releases | Critical fixes on a case-by-case basis |

## Verifying a release

Every artifact on Maven Central carries a GPG signature (`.asc`). Each GitHub release also
carries the jars, their CycloneDX SBOMs, their signatures and a SLSA build provenance
attestation recording which workflow built them from which commit.

Check a jar's provenance with the [GitHub CLI](https://cli.github.com/manual/gh_attestation_verify):

```bash
gh attestation verify <artifact>-<version>.jar --repo jwcarman/<repository>
```

Check a GPG signature:

```bash
gpg --verify <artifact>-<version>.jar.asc <artifact>-<version>.jar
```

Releases are signed with the maintainer's release key:

```
F090 A944 4C52 EE3F 59CF  0410 B0A0 CD5A 0947 944B
```

## Reporting a Vulnerability

**Please do not report security vulnerabilities through public GitHub issues, pull requests,
or discussions.**

Report privately through the repository's **Security** tab → **Report a vulnerability**
(GitHub private vulnerability reporting), or contact @jwcarman on GitHub.

Please include:
- a description of the vulnerability and its impact;
- steps or a test case to reproduce it (synthetic data only);
- affected versions, if known;
- whether it is publicly known;
- any workaround or mitigation you are aware of.

## Our Response Process

1. **Acknowledgment** within **3 business days**.
2. **Investigation** and validation.
3. **Fix** for critical issues within **7–14 business days** where possible.
4. **Disclosure** on a timeline agreed with you.
5. **Credit** in the advisory, if you want it.
