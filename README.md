# jokogames.com

The Joko Games website: the project showcase, player accounts, and the single sign-on (OpenID Connect)
used by every Joko Games game. English only for now (the French texts are kept: see `config/application.rb`).

Rails 8.1, SQLite, Hotwire. Deployed to jokogames.com behind Apache.

## Develop

```powershell
./run.ps1 -Debug   # the development server, on http://localhost:3000
./run.ps1          # the site as in production, without HTTPS nor real e-mails
./run.ps1 -Test    # the tests
./run.ps1 -Check   # RuboCop, Brakeman and the audits of the CI
```

On Linux and macOS: `./run.sh --debug`, `./run.sh --test`... Gems, database and assets are prepared
on the way; `-Help` lists the options.

The projects on the home page are listed in `config/catalog.yml`, texts in `config/locales/`.

## Single sign-on for the games

OpenID Connect provider, issuer `https://jokogames.com` (discovery at `/.well-known/openid-configuration`,
signing keys at `/oauth/discovery/keys`). Games are public clients using the authorization code flow
with PKCE (native builds redirect to `http://127.0.0.1:<any port>/callback`, browser builds to their
`/play/` page) or the device flow (code typed at `/activate`). Access tokens are RS256 JWTs carrying
`sub`, `preferred_username` and `locale`; game servers verify them against the published keys.
Clients are listed in `config/oauth_clients.yml`.

## Release

Pushing to `main` runs lint, security scans and tests. Pushing a `v*` tag also deploys to
jokogames.com (`deploy/deploy.sh`, which runs `deploy/remote.sh` on the server) and publishes a
GitHub release. One-time setup of the CI's deploy key and secrets: `bash deploy/setup-ci.sh`.
