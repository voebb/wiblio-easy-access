# **ZLB Easy Access** Plugin

This plugin allows users to access discourse without confirming their email address.

It also adds some measurements to make this safer:

- Users with unconfirmed email address cannot advance their initial trust level.
- Users with unconfirmed email address, where emails bounce are suspended immediately.

## Development

### Setup

1. [Set up Discourse for local development](https://meta.discourse.org/t/set-up-a-local-discourse-development-environment/182882)
2. Clone this repo into the `discourse/plugins/` folder
3. Migrate the database including migrations from plugins: `LOAD_PLUGINS=1 bin/rails db:migrate`

### Tests

You can run the ruby plugin specs with `bundle exec rake "plugin:spec[zlb-easy-access]"`

You can run the JS/Ember acceptance tests in the browser: `http://localhost:4200/tests`

### Linting/Formatting

Discourse has a linter and formatter to make the plugin code adhere to their best practise and styleguide:

```bash
# needs to be run from within the discourse repo's root directory
bin/lint --fix plugins/zlb-easy-access/**/*
```

