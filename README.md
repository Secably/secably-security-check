# Secably Security Check

A GitHub Action that fails your build when your site's **TLS certificate is
about to expire** or its **HTTP security headers are weak**. It wraps the
open-source [`secably`](https://github.com/Secably/secably-cli) CLI, so the
checks run entirely inside your runner — no account, no API key, nothing sent
anywhere.

Drop it into a scheduled workflow and you'll never again find out about an
expired certificate from your users.

## Usage

```yaml
name: Security check
on:
  schedule:
    - cron: '0 6 * * *'   # every morning
  workflow_dispatch:

jobs:
  secably:
    runs-on: ubuntu-latest
    steps:
      - uses: Secably/secably-security-check@v1
        with:
          url: your-domain.com
          fail-if-expires: 21      # fail if the cert expires within 21 days
          headers-min-grade: B     # fail if security headers grade below B
```

That's it. The job turns red — and you get a GitHub error annotation plus a job
summary — the moment either gate is crossed.

## Inputs

| Input | Default | Description |
|---|---|---|
| `url` | — (required) | Site URL or host, e.g. `example.com` or `https://example.com`. |
| `fail-if-expires` | `14` | Fail if the TLS certificate expires within this many days. `0` or empty skips the TLS gate. |
| `headers-min-grade` | `C` | Fail if the HTTP security-header grade is below this letter (A–F). Empty skips the headers gate. |
| `checks` | `ssl,headers` | Comma-separated checks to run: `ssl`, `headers`, `dns`, `subdomains`. Only `ssl` and `headers` can fail the build; `dns` and `subdomains` are informational. |
| `secably-version` | latest | Pin a specific [`secably`](https://pypi.org/project/secably/) version, e.g. `0.1.0`. |

## What it checks

- **TLS** — connects, reads the leaf certificate, reports the issuer, validity
  window, days remaining and negotiated protocol, and flags expired,
  not-yet-valid, untrusted or obsolete-protocol certificates.
- **Security headers** — grades the response A–F on HSTS, Content-Security-Policy,
  X-Frame-Options, X-Content-Type-Options, Referrer-Policy and Permissions-Policy,
  and points out headers that leak your stack (`Server`, `X-Powered-By`, …).

Add `dns` (records + SPF/DMARC/DNSSEC posture) and `subdomains` (via Certificate
Transparency) to the `checks` list to print those in the log as well.

## Examples

Gate a deploy on both certificate and headers, only `ssl` allowed to fail:

```yaml
- uses: Secably/secably-security-check@v1
  with:
    url: https://app.example.com
    fail-if-expires: 30
    headers-min-grade: ''      # report headers but don't fail on them
```

Inventory a domain's subdomains and email posture on a schedule (informational):

```yaml
- uses: Secably/secably-security-check@v1
  with:
    url: example.com
    checks: dns,subdomains
    fail-if-expires: '0'
```

## Beyond CI

A CI run is a snapshot at deploy time. Certificates still expire, new subdomains
still appear, and ports still open up between deploys. [Secably](https://secably.com/?utm_source=github-action&utm_medium=github&utm_campaign=secably-security-check)
runs these same checks continuously against your domains and alerts you when
something changes — the always-on companion to this build-time gate.

## License

MIT — see [LICENSE](LICENSE).
