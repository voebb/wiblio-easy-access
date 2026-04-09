# ZLB Easy Access Plugin

This plugin allows users to access discourse without confirming their email address.

It also adds some measurements to make this safer:

- Users with unconfirmed email address cannot advance their initial trust level.
- Users with unconfirmed email address, where emails bounce are suspended immediately.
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
