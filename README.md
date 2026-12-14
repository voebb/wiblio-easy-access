# Wiblio Easy Access

Wiblio Easy Access is a fork of [ZLB Easy Access](https://github.com/voebb/zlb-easy-access),
originally developed by bitcrowd and the ZLB Easy Access contributors. The Git
history retains the original contributions through `a55b901` and the ongoing
Wiblio work. The original MIT license is included in `LICENSE`.

Invited members can confirm their email address after joining. Discourse still
sends the confirmation email. Staff can check the confirmation status and resend
the message from the admin user page. Unconfirmed accounts cannot advance beyond
the configured initial trust level.

## Setup and upgrades

Install in `plugins/wiblio-easy-access` on Discourse 2026.11 or later. Run only
one version of Easy Access at a time. When replacing the original plugin, copy
the two numeric settings before enabling the new plugin.

Easy Access requires local logins, outgoing email for everyone and
DiscourseConnect login turned off. On Wiblio Dev and Team, leave it disabled.
The gateway manages personal sign-in links and account suspensions independently.
When DiscourseConnect handles login, local login is disabled or email is
restricted, the plugin leaves account activation and trust levels to Discourse.
It also hides its email controls and skips bounce processing and deletion.

| Setting | Default | Effect |
| --- | --- | --- |
| `wiblio_easy_access_enabled` | false | Enable deferred email confirmation for local invitations |
| `wiblio_easy_access_unconfirmed_email_bounce_threshold` | 3 | Distinct permanent delivery failures before suspension |
| `wiblio_easy_access_auto_delete_bounced_users` | false | Allow removal of accounts newly suspended by this plugin |
| `wiblio_easy_access_delete_unconfirmed_suspended_users_after` | 5 | Days from a qualifying suspension to the earliest daily cleanup |

### Suspension and deletion in version 1.1

The plugin accepts permanent failures only for a matching Discourse delivery log
with a single recipient at the current primary address. It reuses the existing
`unconfirmed_email_bounces` counter and keeps up to the configured threshold of
recent delivery IDs to avoid counting repeated reports for the same message.

Automatic deletion requires explicit opt-in both when the suspension is issued
and when cleanup runs. The job checks the exact suspension history entry and
expiry. Earlier suspensions have no marker and remain untouched. Replacing a
suspension invalidates the old marker. Staff, linked DiscourseConnect accounts,
accounts with posts and users who have since confirmed their address are
excluded from deletion. Clearing the option stops cleanup. Turning it back on
can resume cleanup for previously marked suspensions.

The plugin uses Discourse custom fields. No database migration is required.
Discourse's own inactive and unactivated user cleanup settings are independent.

## Tests

From the Discourse root, use an isolated test database and run

```sh
LOAD_PLUGINS=1 bin/rspec plugins/wiblio-easy-access/spec
```

The password and reset-link tests select password mode in their test setup.
A separate example verifies that the Discourse email code form stays available
when code login is enabled. These examples do not change forum login settings.

## Continuous integration

The weekday build checks `release`. The Sunday build checks `latest`. The
compatibility job runs on Mondays or by manual dispatch. For a missing
`d-compat/YYYY.M` branch it tests the default-branch commit against the exact
stable release revision before creating the branch. Existing branches are
tested at their current tip. The job reports the result of the dispatched run.
No notification credentials are required.
