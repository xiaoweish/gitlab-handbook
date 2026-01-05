---
title: "Distribution Team Infrastructure and Maintenance - dev.gitlab.org"
description: "Guidelines for maintaining dev.gitlab.org, including manual package upgrades/downgrades, and GitLab configuration changes."
---

## Common links

* [Distribution Team Handbook](/handbook/engineering/infrastructure-platforms/gitlab-delivery/distribution/)
* [Distribution Team Infrastructure and Maintenance](/handbook/engineering/infrastructure-platforms/gitlab-delivery/distribution/maintenance/)

## dev.gitlab.org

This is an internal GitLab instance running GitLab CE. The omnibus-gitlab
package on this server is a stock package with required configuration to keep it
operational.  Regular omnibus-gitlab commands can be used on this node.

### Automated tasks

1. **Nightly builds:** Every day at 1:30 UTC, a nightly build gets triggered on
   dev.gitlab.org. The cron trigger times are currently defined at
   [the scheduled pipelines page in the gitlab-org/omnibus-gitlab project](https://gitlab.com/gitlab-org/omnibus-gitlab/-/pipeline_schedules)

1. **Deployments:** Every weekday at 3:20 UTC, the nightly CE packages gets
   automatically deployed on dev.gitlab.org using the
   [package-auto-upgrade](https://gitlab.com/gitlab-cookbooks/gitlab-server/-/blob/633ae8668cb7827744dce965e2c5e99255c90b57/recipes/package-auto-upgrade.rb#L2)
   recipe in the [gitlab-server](https://gitlab.com/gitlab-cookbooks/gitlab-server) Chef
   cookbook. Any errors in the install process are logged in
   [Sentry](https://new-sentry.gitlab.net/organizations/gitlab/issues/?project=3&query=server_name%3A"dev-1-01-sv-dev-1"+level%3Aerror&referrer=issue-list&statsPeriod=14d).
   Slack notifications will appear in the [#dev-gitlab](https://gitlab.slack.com/archives/C6WQ87MU3)
   channel. The cron task is currently defined in the [role file](https://gitlab.com/gitlab-com/gl-infra/chef-repo/-/blob/ab7fb71c3ec1b4ff1de92158c0d4e94f5bd48023/roles/dev-gitlab-org.json#L360-370)
   under the `gitlab-server.package-auto-upgrade` key.

### Maintenance tasks

It is Distribution team's responsibility to make sure that the GitLab instance
on this server is operational.

**Requirements**:

* Access to the node

* Depending on whether the task requires permanent changes to
  `/etc/gitlab/gitlab.rb`, access to the [Chef repo](https://gitlab.com/gitlab-com/gl-infra/chef-repo/).
  If you do not have access to this repository, make sure you create
  [an issue in Infrastructure issue tracker](https://gitlab.com/gitlab-com/gl-infra/infrastructure/issues/new?issue%5Bassignee_id%5D=&issue%5Bmilestone_id%5D=)
  and label it `access request`.

#### Nightly package version tags

The nightly package version tag contains information about the Omnibus GitLab commit SHA and the
pipeline in which the package was built. This information is useful to find the corresponding
SHA for Rails and other components.

**Sample version:** `18.7.0+rnightly.2232110042.583f3a9c-0`

```sh
user@dev-1-01-sv-dev-1.c.gitlab-dev-1.internal:~$ apt show gitlab-ce
Package: gitlab-ce
Version: 18.7.0+rnightly.2232110042.583f3a9c-0
...
Installed-Size: 4,019 MB
...
License: MIT
Download-Size: 1,399 MB
APT-Sources: https://packages.gitlab.com/gitlab/nightly-builds/ubuntu jammy/main amd64 Packages
...

```

* `18.7.0`: Current stable GitLab release
* `2232110042`: Pipeline ID where this package was built. This is a pipeline in the
[gitlab-org/omnibus-gitlab](https://gitlab.com/gitlab-org/omnibus-gitlab)
project in GitLab.com: `https://gitlab.com/gitlab-org/omnibus-gitlab/-/pipelines/2232110042`
* `583f3a9c`: Commit SHA at which this package was built. This refers to a commit in the Omnibus
  GitLab codebase: `https://gitlab.com/gitlab-org/omnibus-gitlab/-/commit/583f3a9c`

To find the Rails version for a given nightly package version (say
`18.7.0+rnightly.2232110042.583f3a9c-0`), go to the
[pipeline](https://gitlab.com/gitlab-org/omnibus-gitlab/-/pipelines/2232110042) using the pipeline
ID in the version tag. Then, open the `Ubuntu-22.04-branch`
[CI job](https://gitlab.com/gitlab-org/omnibus-gitlab/-/jobs/12540224633)[^1] and search for the text
`build-component_shas`[^2] in the job logs. This section
[reports the SHAs](https://gitlab.com/gitlab-org/omnibus-gitlab/-/jobs/12540224633#L4497) of all components
included in the nightly package:

``` shell
#### SHAs of GitLab Components
gitlab-rails : 7d37ca3fba9c62b3b5665630a94214c6c2e71eb6
gitlab-rails-ee : 7d37ca3fba9c62b3b5665630a94214c6c2e71eb6
gitlab-shell : 73d5ec55604c39ea9b4447a860d70fa4486ae599
gitlab-pages : 7f508608cbdb5252f4a15acae0f4fd301234a192
gitaly : 8f4748a573cb961eced7d8f94112a3f572cf5281
gitlab-kas : eb09c31bfeb3f691ca8a3588241abe7d25f3b345
```

#### Manually upgrading/downgrading packages

In case of an issue with the latest deploy, we might need to revert the
installation to a previous nightly version and lock the deployment until the
fixes are ready. This is done to ensure stability of dev.gitlab.org for others
using the instance.

1. To start, create an issue in a team-tasks
   [issue-tracker](https://gitlab.com/gitlab-org/distribution/team-tasks/-/issues/) detailing that
   you will be downgrading installed version, and adding links to related issues.  Assign the issue
   to yourself.

1. Next, make an announcement in `#announcements` slack channel before
   downgrading the package:

    ```text
    I will be manually downgrading package on dev.gitlab.org to <version> as latest nightly is not working as expected. <link to issue>
    ```

1. Stop Sidekiq and Unicorn to be sure that data doesn't get altered during the
   upgrade.

    ```bash
    sudo gitlab-ctl stop sidekiq
    sudo gitlab-ctl stop unicorn
    ```

1. Find the previous working version of the package and downgrade to this
   version:

    ```bash
    sudo apt-get install gitlab-ce=<version to be installed>
    ```

    For example, if the version is `10.4.0+rnightly.75436.44501791-0`, you would
    run:

    ```bash
    sudo apt-get install gitlab-ce=10.4.0+rnightly.75436.44501791-0
    ```

    This will automatically run reconfigure and apply the necessary changes.

1. Once the reconfigure is done, confirm all the services are up and running.

    ```bash
    sudo gitlab-ctl status
    ```

1. Confirm the correct version is deployed by visiting
   `https://dev.gitlab.org/help`.

1. Create a package hold to prevent auto-upgrade:

    ```bash
    sudo apt-mark hold gitlab-ce
    ```

    and verify the hold is in place.

    ```bash
    sudo apt-mark showhold
    ```

1. Back in the `#announcements` channel, leave a message that the downgrade is
   completed:

    ```text
    Downgrade completed. The package has also been put on hold to prevent automatic upgrades. <link to issue>
    ```

**Once the issue has been resolved, unhold the package and upgrade to the latest
version.**

1. Start by announcing this in `#announcements` channel

    ```text
    I will be removing the package hold and manually upgrading package on dev.gitlab.org to the latest nightly. <link to issue>
    ```

1. Next, unhold the package:

    ```bash
    sudo apt-mark unhold gitlab-ce
    ```

1. Continue with upgrading:

    ```bash
    sudo apt-get update
    sudo apt-get install gitlab-ce
    ```

1. Once the upgrade is completed, verify that the latest version is installed
   by visiting `https://dev.gitlab.org/help`.

1. Finally, leave a note at the `#announcements` channel

    ```console
    Upgrade completed. dev.gitlab.org now runs <version>.
    ```

#### Changing GitLab configuration

If, for some reason, you need to apply a change to `/etc/gitlab/gitlab.rb`, this
change needs to be introduced in the
[dev-gitlab-org role](https://dev.gitlab.org/cookbooks/chef-repo/blob/fa6131d9d06299940a72c51cf60ea62c54fe3461/job-families/dev-gitlab-org.json).

If you do not have access to this repository, but you need to do a hot-patch or
configuration testing, the following steps can be performed:

1. Stop chef-client on this node:

    ```console
    sudo service chef-client stop
    ```

1. Make the necessary change to get the instance running again. If that requires
   change in gitlab.rb file, change it manually and run reconfigure.

1. Reach out to Production team to get help on getting your `gitlab.rb`
   configuration change committed to the Chef server.

1. After this has been applied, start the chef-client on the node: `sudo service
   chef-client start`

1. Make sure that any change you did is noted in an issue! It is your
   responsibility to revert the change on this node once the fix is in place in
   the package!

[^1]: We are looking at the job for Ubuntu 22.04 here because the VM running dev.gitlab.org is
running Ubuntu 22.04 right now. If the OS version changse, then look for the appropriate job in the
CE nightly build pipeline.

[^2]: If you can not find it, you can also try searching by clicking on `Show complete raw` to view
the logs as plain text.
