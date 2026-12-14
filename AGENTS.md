# Credential handling

Treat every API key as secret. Never commit, push, print, or embed secret values in source, documentation, logs, examples, or build artifacts. Use environment variables or an ignored local configuration file for development. Keep service credentials on the server. Only filename patterns belong in .gitignore.

Before committing, check staged files with `.githooks/pre-commit`. Before pushing, inspect all outgoing commits for secrets. If a key is found, stop the push, report its location without revealing its value, and recommend rotation. Never bypass push protection.

Enable the local check in a new clone with `git config --local core.hooksPath .githooks` if no other hooks are configured.
