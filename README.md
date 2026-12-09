# jokogames.com

The Joko Games website: the project showcase, player accounts, and the single sign-on (OpenID Connect)
used by every Joko Games game. English and French, picked from the browser or the FR/EN switch.

Rails 8.1, SQLite, Hotwire. Deployed to jokogames.com behind Apache.

## Develop

```sh
bundle install
bin/rails db:prepare
bin/dev            # http://localhost:3000
bin/rails test
bin/rubocop
```

The projects on the home page are listed in `config/catalog.yml`, texts in `config/locales/`.

## Release

Pushing to `main` runs lint, security scans and tests. Pushing a `v*` tag also publishes a GitHub release.
