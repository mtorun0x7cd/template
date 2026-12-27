# Security policy

## Scope

<!-- TEMPLATE BEGIN: say what this repository holds and runs, and which versions receive security fixes. -->

This repository is a template for new repositories. It ships no software for use: it holds documentation, configuration, scripts, a pre-commit hook and workflows, which every repository created from it inherits. Only the current state of the default branch is maintained; there are no versions.

<!-- TEMPLATE END -->

## What to report privately

<!-- TEMPLATE: add what else should not be reported in public for this project. -->

- A secret, a credential or personal data committed to this repository by mistake, in a file or in the history.
- A weakness in the workflows under `.github/`, in the hook under `.githooks/` or in the scripts under `tools/` and `docs/social/` that could let someone change what this repository runs or publishes.
- An action pinned here at a version with a published vulnerability.

## How to report

<!-- TEMPLATE: keep both routes only where private vulnerability reporting is enabled. -->

Use GitHub's private vulnerability reporting (the Security and quality tab, then Report a vulnerability), or write to [info@mtorun0x7cd.com](mailto:info@mtorun0x7cd.com), naming the file, the problem and how to see it. Do not open a public issue for it.

## What is not a vulnerability

<!-- TEMPLATE: add the design limits and the development-only defaults of the project. -->

A placeholder that has the form of a credential, such as `<api-token>`, is not a credential. A weakness in an action itself belongs to the repository of that action.

## What to expect

<!-- TEMPLATE: state what a reporter can expect, without promising a response time. -->

I will confirm receipt as soon as I have read your report; how long a fix takes depends on the vulnerability.
