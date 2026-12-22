# How to Contribute

This project is [licensed](./LICENSE) and accepts contributions via GitHub pull 
requests. In this document, we outline some of the conventions on development 
workflow, commit message formatting, contact points and other resources to make
it easier to get your contribution accepted.

## Getting Started

* Fork the repository.
* Read the [README.md](./README.md) for usage/test instructions.
* Play with the project, submit bugs or patches.

### Supported tools

* OpenTofu `>= 1.12.12`. The `Validate` workflow tests the oldest supported
  version (`tofu (floor)`) and the latest release (`tofu (latest)`).
* Terraform: not recommended, not tested, may work.
* `1.6.0` (compute) and `1.1.0` (security group) are the last releases tested
  with Terraform. They get no further fixes.

### Provider upgrades

Both modules pin the OpenStack provider to the same exact version, so a
configuration that uses both can only load that one version.

* The EWC team (see "Authors" in the [README](./README.md)) watches the
  [terraform-provider-openstack releases](https://github.com/terraform-provider-openstack/terraform-provider-openstack/releases).
* Both repositories are bumped in the same week, retested in EWC, and released
  together.
* Commit types: `fix:` for a patch bump, `feat:` for a minor bump, and a
  `BREAKING CHANGE:` footer for a major bump or any bump that needs a state
  step from users.

### Contribution Flow

>💡 This repository uses [GitHub Actions](.github/workflows) 
for automation. Changes merged into the main branch trigger the creation of 
new tag and an auto-generated [CHANGELOG.md](./CHANGELOG.md).

On the contributors' side:
1. Create a topic branch from the main brach to base your work on.
2. Make commits of logical units.
3. Push changes to a topic branch in your GitHub fork of this
repository.
4. Make sure to validate changes by running tests on a 
EWC environment, and that the `Validate` workflow passes.
5. Submit a pull request to this repository, including details on
the steps necessary to reproduce your tests; assign maintainers for
review/approval.

On the maintainers' side:

1. Review, validate/test internally, and provide feedback prior to approving
the pull request.
2. Upon approval, squash-merge the changes, making sure to provide a relevant
conventional commit message title (checkout 
[commit guidelines](#commit-guidelines) below).
3. Verify the CI automation updates the [CHANGELOG.md](./CHANGELOG.md),
and creates a new `git tag` on the main branch.

### Merge checklist

Before squash-merging, check that:

1. The version numbers agree everywhere they are written by hand: the `?ref=`
   examples, the note under the README title, "Pre-flight check" step 1 and
   the SW Bill of Materials in the README, "Supported tools" in this file,
   `versions.tf` (including its "Tested with" comment), `CLAUDE.md` and the
   `floor` version in `.github/workflows/validate.yml`.
2. The text between the `BEGIN MIRRORED UPGRADE CORE` and
   `END MIRRORED UPGRADE CORE` comments is identical in the READMEs of
   `ewc-tf-module-openstack-compute` and
   `ewc-tf-module-openstack-security-group`.
3. The squash commit has the right type and, for a major release, the
   `BREAKING CHANGE:` footer.
4. The `Validate` checks pass: `tofu (floor)`, `tofu (latest)`, `tflint` and
   `links`.


### Commit Guidelines

This repository enforces
[conventional commits](https://www.conventionalcommits.org/en/v1.0.0/)
to mark breaking, major and minor code changes in accordance with the
[Semantic Versioning](https://semver.org/) standard:
- Commits that land on the main branch should always be prefixed by a
specific keyword (i.e. `docs`, `style`, `feat`, `fix`, `refactor`, `ci`, 
`chore` or `test`)
- Value is communicated to the end-users by three of the prefixes:
  - `fix:` Patches a bug in your codebase.
  - `feat:` Introduces a new feature to the codebase.
  - `BREAKING CHANGE:` Introduces a breaking API change. A 
`BREAKING CHANGE` can be part of commits of any type.
- A major release needs a `BREAKING CHANGE:` footer in the commit body. Make
sure the footer survives the squash merge. The `feat!:` shorthand is not
recognised by the angular preset in `.releaserc`.
- Safety corrections to the upgrade instructions in the README use `fix:`, not
`docs:`, so that they produce a release and a CHANGELOG entry.

## Reporting Security Vulnerabilities

Due to their public nature, GitHub and RocketChat are not appropriate places
for reporting vulnerabilities. If you suspect you have found a security 
vulnerability, please do not file a GitHub issue, but instead email 
[support@europeanweather.cloud](mailto:support@europeanweather.cloud) with the 
full details, including steps to reproduce the issue.
