# Building the fork on GitHub Actions

1. Settings > Secrets and variables > Actions > New repository secret: `TG_API_ID` and `TG_API_HASH`
   (from https://my.telegram.org/apps).
2. Actions > "Build unsigned IPA (Demo Assets fork)" > Run workflow. A push to `main` also starts it.
3. When it finishes, download the IPA from the run's Artifacts. It is signed with the repository's self-signed
   fake identity, so re-sign it with your Apple ID (Sideloadly, AltStore) to install on an iPhone.

The first build takes hours; later ones reuse the Bazel cache. See DEMO_ASSETS_FORK.md for what the fork adds.
