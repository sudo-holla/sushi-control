# Security policy

## Reporting a vulnerability

Please report suspected vulnerabilities privately using **Report a vulnerability** on the [security advisories page](https://github.com/sudo-holla/sushi-control/security/advisories). Do not put exploit details, credentials, model prompts, logs containing secrets or personal information in a public issue.

Include the affected Sushi Control version or commit, macOS version, relevant Sushi version, reproduction steps and potential impact. Use test data and redact credentials and identifying paths. We will review reports on a best-effort basis and coordinate any disclosure through the private report.

Sushi Control is a macOS companion for Sushi. Report vulnerabilities in the Sushi inference engine itself to its maintainers through the appropriate [upstream security process](https://github.com/beamivalice/sushi/security).

## Supported code

The current `main` branch is the focus for fixes. Release archives include SHA-256 checksums. The v0.2.0 Apple Silicon build is ad-hoc signed and has no Apple notarization. Checksums detect archive changes but do not authenticate the publisher.
