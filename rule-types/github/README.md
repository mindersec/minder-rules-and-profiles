# GitHub rule types

These rule types are intended to be used with a profile
that uses the [GitHub](https://github.com) Minder provider.

## Checking CodeQL default setup

The bundled `codeql_enabled` rule checks workflows and can propose a workflow
pull request. If your repositories also use [GitHub's CodeQL default setup](https://docs.github.com/en/rest/code-scanning/code-scanning#get-a-code-scanning-default-setup-configuration),
use [`codeql_setup`](../github-optional/codeql_setup.yaml) instead. This optional
rule reports findings without opening workflow pull requests.

The lookup requires the `authenticated_datasources` feature flag on the Minder
server and a GitHub provider with read access to repository administration.

**GitHub Enterprise Server** users should replace `https://api.github.com` in
[`data-sources/codeql.yaml`](../../data-sources/codeql.yaml) with the provider's
API base URL (for example, `https://github.example.com/api/v3`) before registration.
Leaving the GitHub.com URL in place sends the repository owner and name to
GitHub.com without the Enterprise provider token.

From the repository root, register the data source, then install the rule.

```sh
minder datasource create -f data-sources/codeql.yaml
minder ruletype create -f rule-types/github-optional/codeql_setup.yaml
```

Use this entry in place of `codeql_enabled` under `repository` in your profile.

```yaml
  - type: codeql_setup
    def: {}
```

The rule passes if any workflow job runs `github/codeql-action/analyze`.
Otherwise, it passes only when GitHub returns HTTP 200 with `state: configured`.
A `not-configured` response reports that CodeQL is disabled. If the lookup
fails or returns an unknown state, the rule fails with a message explaining
that Minder could not verify default setup.
