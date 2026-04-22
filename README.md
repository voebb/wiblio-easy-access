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

The plugin is installed in ZLB's `dev` environment https://dev.wiblio.org/.

To deploy the latest changes:

1. Checkout the `dev` branch locally add the latest changes:

```bash
git checkout dev && git fetch && git reset --hard origin/main
```

2. Connect to the server:

```bash
ssh user@dev.wiblio.org
```

3. Elevate user permissions on the server:

```bash
sudo su
```

4. Rebuild the Discourse container:

```bash
/var/discourse/launcher rebuild app
```

Rebuilding will update Discourse itself and all installed plugins to the latest versions and restart the app.

### Add Deployment

To add the plugin to another Discourse instance from ZLB follow the guide to [install plugins on a self-hosted site](https://meta.discourse.org/t/install-plugins-on-a-self-hosted-site/19157). Use a GH personal access token with read access to the repository for the Git URL and point it to a branch matching the environment:

```yml
hooks:
  after_code:
    - exec:
        cd: "$home/plugins"
        cmd:
          - git clone -b <branch-name> https://<token>@github.com/bitcrowd/zlb-easy-access.git
```
