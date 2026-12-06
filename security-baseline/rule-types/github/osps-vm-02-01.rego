# METADATA
#
# name: osps-vm-02-01
# title: Contacts and process for reporting vulnerabilities is published
# description: |
#   This rule ensures that the repository provides a clear process and contact information
#   for reporting vulnerabilities.
#   It checks for the presence of a SECURITY.md file containing relevant reporting
#   details or verifies if GitHub's private vulnerability reporting feature is enabled.
# custom:
#   short_failure_message: No contacts or process for reporting vulnerabilities was found
#   severity:
#     value: info
#   release_phase: alpha
#   guidance: |
#     To address this issue:
#     1. Add a `SECURITY.md` file to your repository:
#       - Ensure it includes instructions for reporting vulnerabilities, including contact details and a clear process.
#       - Refer to [GitHub's documentation on SECURITY.md](https://docs.github.com/en/code-security).
#     2. Alternatively, enable GitHub's private vulnerability reporting:
#       - Navigate to the repository's "Settings" - "Security and Analysis."
#       - Enable "Private vulnerability reporting."
#   def:
#     provider_traits: ["git", "rest", "github"]
#     in_entity: repository
#     ingest:
#       type: git
#     eval:
#       data_sources:
#         - name: baselineghapi
#       rego:
#         type: deny-by-default
#     remediate:
#       type: pull_request
#       pull_request:
#         title: "Add a SECURITY.md with a vulnerability reporting process"
#         body: |
#           This PR adds a SECURITY.md file that explains how to report a
#           vulnerability in this project privately.
#
#           It points reporters to GitHub's private vulnerability reporting.
#           Before merging, either enable it under Settings > Security >
#           Private vulnerability reporting, or replace the link with the
#           contact your project uses for security reports.
#
#           For more information, see
#           https://docs.github.com/en/code-security/getting-started/adding-a-security-policy-to-your-repository
#           and https://docs.github.com/en/code-security/security-advisories/working-with-repository-security-advisories/configuring-private-vulnerability-reporting-for-a-repository
#         contents:
#           - path: "SECURITY.md"
#             action: replace
#             content: |
#               # Security Policy
#
#               ## Reporting a Vulnerability
#
#               Please do not report security vulnerabilities through public
#               issues, discussions or pull requests.
#
#               Instead, report them privately through GitHub's private
#               vulnerability reporting:
#               https://github.com/{{.Entity.Owner}}/{{.Entity.Name}}/security/advisories/new
#
#               Please include a description of the issue, the steps to
#               reproduce it, and the versions affected. We will acknowledge
#               your report and keep you updated while we work on a fix.

package minder

import rego.v1

default allow := false

# Allow if SECURITY.md exists and contains "report"
allow if {
	# Search specifically for SECURITY.md
	files := file.ls_glob("./SECURITY*")
	count(files) > 0

	# Read the content of the file
	content := lower(file.read(files[0]))

	# Check if "report" exists in the content
	contains(content, "report")
}

# Allow if GitHub vulnerability reporting is enabled
allow if {
	# Query the GitHub API to check vulnerability reporting status
	out = minder.datasource.baselineghapi.private_vuln_reporting({
		"owner": input.properties["github/repo_owner"],
		"repo": input.properties["github/repo_name"],
	})

	# Ensure private vulnerability reporting is enabled
	out.body.enabled == true
}
