# Contributing to UpFler

Thanks for your interest in Upfler. This page explains how the parts fit together and where things go. Each folder has its own CONTRIBUTING.md with setup, code style and the checks to run before a pull request.

## How the parts fit together

| Folder | What lives there | Guide |
|---|---|---|
| [backend](backend) | The API, database models, migrations, seeds | [CONTRIBUTING.md](backend/CONTRIBUTING.md) |
| [website](website) | The website and web app | [CONTRIBUTING.md](website/CONTRIBUTING.md) |
| [mobile](mobile) | iPhone and Android apps, Apple Watch companion | [CONTRIBUTING.md](mobile/CONTRIBUTING.md) |

The website and the mobile apps are clients of the same API. If a feature needs new data, change the API first (models, migration, routes, tests), then the website and the apps.

To run everything locally, follow the [quickstart in the README](README.md#quickstart-run-the-whole-stack-locally).

## Issues

- Open bugs and feature ideas [here](https://github.com/LazyyVenom/Upfler/issues), and say which part they affect.
- Search existing issues first, and include steps to reproduce, what you expected and what happened, and the platform and version.
- Security issues never go in a public issue. Email upfler25@gmail.com as described in [SECURITY.md](SECURITY.md).

## Pull requests

- Fork the repo, branch off `main`, and keep one change per branch.
- Use short, plain, imperative commit messages, for example `Add habit reminders`.
- Run the tests and lint of every folder you changed before you open the PR. Each CONTRIBUTING.md lists the commands.
- Describe what changed and why, and link the related issue.
- For UI changes, add screenshots.

## Code of Conduct

Everyone taking part in the project is expected to follow the [Code of Conduct](CODE_OF_CONDUCT.md). Report unacceptable behavior to upfler25@gmail.com.

## License

By contributing, you agree that your contributions are licensed under the [AGPL-3.0](LICENSE), the license UpFler uses.
