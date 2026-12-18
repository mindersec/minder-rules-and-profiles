# GitHub rule types

These rule types are intended to be used with a profile
that uses the [GitHub](https://github.com) Minder provider.

## Checking CodeQL default setup

The `codeql_enabled` rule first looks for a workflow that runs the CodeQL analyze action.
If it finds none, it checks [GitHub's default setup configuration](https://docs.github.com/en/rest/code-scanning/code-scanning#get-a-code-scanning-default-setup-configuration).
This lookup requires the `authenticated_datasources` feature flag on the Minder server
and a GitHub provider with read access to repository administration. If the rule cannot
determine the setup state, it skips evaluation and leaves the repository unchanged.

Before installing or updating the rule, register its data source from the repository root.
If your provider uses a custom GitHub API endpoint, first replace `https://api.github.com`
in `data-sources/codeql.yaml` with your provider's API base URL.

```sh
minder datasource create -f data-sources/codeql.yaml
```
