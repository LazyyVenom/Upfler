# Contributing to Upfler

Thanks for your interest in Upfler. This page explains how the repos fit together and where things go. Each code repo has its own CONTRIBUTING.md with setup, code style and the checks to run before a pull request.

## How the repos fit together

| Repo | What lives there | Guide |
|---|---|---|
| [Upfler_Backend](https://github.com/LazyyVenom/Upfler_Backend) | The API, database models, migrations, seeds | [CONTRIBUTING.md](https://github.com/LazyyVenom/Upfler_Backend/blob/master/CONTRIBUTING.md) |
| [Upfler_ReactWeb](https://github.com/LazyyVenom/Upfler_ReactWeb) | The website and web app | [CONTRIBUTING.md](https://github.com/LazyyVenom/Upfler_ReactWeb/blob/master/CONTRIBUTING.md) |
| [Upfler_Mobile](https://github.com/LazyyVenom/Upfler_Mobile) | iPhone and Android apps, Apple Watch companion | [CONTRIBUTING.md](https://github.com/LazyyVenom/Upfler_Mobile/blob/master/CONTRIBUTING.md) |
| [Upfler](https://github.com/LazyyVenom/Upfler) (this repo) | Project overview, local stack, shared policies | this file |

The website and the mobile apps are clients of the same API. A feature that needs new data usually touches more than one repo:

1. Change the API first (models, migration, routes, tests) and open a PR in Upfler_Backend.
2. Then wire up the clients in Upfler_ReactWeb and Upfler_Mobile, in separate PRs that link back to the backend PR.

To run everything locally, follow the [quickstart in the README](README.md#quickstart-run-the-whole-stack-locally).

## Where to open issues

- If you know which part is affected, open the issue in that repo: the API in Upfler_Backend, the website in Upfler_ReactWeb, the phone or watch apps in Upfler_Mobile.
- If you're not sure, or the issue spans several parts (for example a feature idea), open it [here](https://github.com/LazyyVenom/Upfler/issues). We'll move it if needed.
- Search existing issues first, and include steps to reproduce, what you expected and what happened, and the platform and version.
- Security issues never go in a public issue. Email upfler25@gmail.com as described in [SECURITY.md](SECURITY.md).

## Pull requests

- Fork the repo you want to change, branch off `master`, and keep one change per branch.
- Use short, plain, imperative commit messages, for example `Add habit reminders`.
- Run that repo's tests and lint before you open the PR. Each CONTRIBUTING.md lists the commands.
- Describe what changed and why, and link the related issue and any related PRs in the other repos.
- For UI changes, add screenshots.

## Code of Conduct

Everyone taking part in the project is expected to follow the [Code of Conduct](CODE_OF_CONDUCT.md). Report unacceptable behavior to upfler25@gmail.com.

## License

By contributing, you agree that your contributions are licensed under the [AGPL-3.0](LICENSE), the license used by all Upfler repos.
