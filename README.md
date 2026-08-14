# ZLB Easy Access Plugin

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

The plugin is deployed to all ZLB Wiblio environments:

| Environment | URL                         | Management | Deploy method  |
| ----------- | --------------------------- | ---------- | -------------- |
| dev         | https://dev.wiblio.org/     | VM         | manual rebuild |
| staging     | https://staging.wiblio.org/ | kubernetes | automatic      |
| production  | https://wiblio.org/         | kubernetes | manual trigger |

To deploy changes:

1. **Checkout the `<Environment>` branch locally (e.g. `staging`) and set it to the latest changes of its base stage branch (e.g. `main`)**

   This is our convention for deployment stages:

   | Environment | Branch     | Base    |
   | ----------- | ---------- | ------- |
   | dev         | dev        | main    |
   | staging     | staging    | main    |
   | production  | production | staging |

   ```bash
   git checkout staging && git fetch && git reset --hard origin/main
   ```

   For `production`, this would be:

   ```bash
   git checkout production && git fetch && git reset --hard origin/staging
   ```

2. **Trigger the deployment pipeline**

   Push the respective updated branch:

   ```bash
   git push <Environment>
   ```

   For `kubernetes` managed environments, that's all you need to do. [Renovate bot](https://docs.renovatebot.com/) will pick up the changes and deploy in environment within the next 30 minutes. The `staging` environment will auto-deploy with the change. For `production`, you need manual action from somebody at infra.run.

   For `VM` managed environments (`dev`), the build needs to be triggered manually:
   1. Connect to the server: `ssh user@dev.wiblio.org`
   2. Elevate user permissions on the server: `sudo su`
   3. Rebuild the Discourse container: `/var/discourse/launcher rebuild app`

   Rebuilding will update Discourse itself and all installed plugins to the latest versions and restart the app.

### Add Deployment

To add the plugin to a Discourse instance from ZLB managed by infra.run, follow the guide in the [wiki](https://zlb.openproject.eu/projects/d30-umsetzung-hosting-betrieb-and-entwicklung/wiki/deployments#op-frag-deployment).

To add the plugin to another Discourse instance follow the guide to [install plugins on a self-hosted site](https://meta.discourse.org/t/install-plugins-on-a-self-hosted-site/19157). Use a GitHub personal access token with read access to the repository for the Git URL and point it to a branch matching the environment:

```yml
hooks:
  after_code:
    - exec:
        cd: "$home/plugins"
        cmd:
          - git clone -b <branch-name> https://<token>@github.com/bitcrowd/zlb-easy-access.git
```
