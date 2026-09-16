# ZLB Easy Access Plugin

| Discourse version | Status                                                                                                                                                                              |
| ----------------- | ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `release`         | [![Daily build](https://github.com/voebb/zlb-easy-access/actions/workflows/daily-build.yml/badge.svg)](https://github.com/voebb/zlb-community/actions/workflows/daily-build.yml)    |
| `latest`          | [![Weekly build](https://github.com/voebb/zlb-easy-access/actions/workflows/weekly-build.yml/badge.svg)](https://github.com/voebb/zlb-community/actions/workflows/weekly-build.yml) |

This plugin allows users to access discourse without confirming their email address.

It also adds some measurements to make this safer:

- Users with unconfirmed email address cannot advance their initial trust level.
- Users with unconfirmed email address, where emails hard bounce are suspended after a configurable bounce threshold.
- Suspended, unconfirmed users are deleted after a configurable timeframe.
- Admins can see on the user show page, if the user was confirmed and resend the confirmation email if they are not.

## Development

The plugin requires the Discourse app around it for local development.

### Setup

1. [Set up Discourse for local development](https://meta.discourse.org/t/set-up-a-local-discourse-development-environment/182882)
2. Clone this repo into the `discourse/plugins/` folder
3. Migrate the database including migrations from plugins: `LOAD_PLUGINS=1 bin/rails db:migrate`

### Tests

From the root of the `discourse` repo, run:

- `bin/rspec [<plugins/zlb-easy-assess/path-to-spec-files>]` to run Ruby tests
- `bin/qunit [<path-to-tests>]` to run JavaScript tests

Visit http://localhost:4200/tests to run JavaScript acceptance tests in the browser.

### Linting & Formatting

From the root of the `discourse` repo, run:

- `bin/lint plugins/zlb-easy-access` for linting
- `bin/lint --fix plugins/zlb-easy-access` for formatting

## Deployment

| Environment | URL                         | Deploy method  |
| ----------- | --------------------------- | -------------- |
| staging     | https://staging.wiblio.org/ | automatic      |
| production  | https://wiblio.org/         | manual trigger |

Pushing to the `main` and any `d-compat/*` branch automatically triggers a deployment to the `staging` environment. Discourse [compatibility mechanism](https://meta.discourse.org/t/pinning-plugin-and-theme-versions-for-older-discourse-installs-d-compat-branches/272665) then chooses which branch to use for building the Docker image.

If a `d-compat/` branch exists for the [version of Discourse](https://releases.discourse.org/) currently running on `staging`, the tip of that branch is what will be deployed to `staging`. This means that changes may need to be backported from `main` to a `d-compat` branch in order to actually be deployed.

Deploying to `production` is promoting an image from `staging` to `production` and needs manual action from somebody at infra.run.

### Add Deployment

To add the plugin to a Discourse instance from ZLB managed by infra.run, follow the guide in the [wiki](https://zlb.openproject.eu/projects/d30-umsetzung-hosting-betrieb-and-entwicklung/wiki/deployments#op-frag-deployment).

To add the plugin to another Discourse instance follow the guide to [install plugins on a self-hosted site](https://meta.discourse.org/t/install-plugins-on-a-self-hosted-site/19157). Use a GitHub personal access token with read access to the repository for the Git URL:

```yml
hooks:
  after_code:
    - exec:
        cd: "$home/plugins"
        cmd:
          - git clone https://<token>@github.com/voebb/zlb-easy-access.git
```
