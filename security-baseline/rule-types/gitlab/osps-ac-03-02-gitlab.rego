# METADATA
#
# name: osps-ac-03-02-gitlab
# title: Prevent permanent branch deletion
# description: Requires the default branch to be protected
# custom:
#   short_failure_message: Default branch is not protected
#   severity:
#     value: info
#   release_phase: alpha
#   guidance: |
#     Ensure that the default branch is protected.
#
#     GitLab has no separate "allow deletions" setting for a protected branch.
#     A protected branch cannot be deleted with `git push` or any third-party
#     Git client, regardless of role. Deleting a protected branch is only
#     possible through the GitLab UI or API, and only by users with at least
#     the Maintainer role.
#
#     Protecting the default branch is therefore what prevents it from being
#     casually or accidentally deleted.
#
#     If the first 100 protection rules include no match, review the full
#     list in GitLab. Minder v0.4.0 and earlier report a remediation error
#     in this case. Versions with the empty-method fix skip remediation.
#
#     For more information, see GitLab's documentation on
#     protected branches: https://docs.gitlab.com/user/project/protected_branches/
#   def:
#     provider_traits: ["rest", "gitlab"]
#     in_entity: repository
#     ingest:
#       type: rest
#       rest:
#         endpoint: '/projects/{{.Entity.RepoId}}/protected_branches?per_page=100'
#         parse: json
#     eval:
#       rego:
#         type: deny-by-default
#     remediate:
#       type: rest
#       rest:
#         method: '{{ with index .EvalResultOutput "method" }}{{ . }}{{ end }}'
#         # Older Minder versions reach the endpoint template even when the method is empty.
#         endpoint: '{{- $_ := mapGet .EvalResultOutput "method" -}}/projects/{{.Entity.RepoId}}/protected_branches'
#         body: '{{ .EvalResultOutput.body }}'

package minder

import rego.v1

default allow := false

default message := "The default branch is not protected"

branch := input.properties["gitlab/default_branch"]

# GitLab treats only * as a wildcard, including across slashes.
matches if {
	some protection in input.ingested
	pattern := regex.replace(protection.name, `([\\.^$+?(){}\[\]|])`, `\${1}`)
	regex.match(concat("", ["^", replace(pattern, "*", ".*"), "$"]), branch)
}

complete if {
	is_array(input.ingested)
	count(input.ingested) < 100
}

allow if matches

message := "Unable to check all branch protections" if not complete

default output := {}

output := {"method": "POST", "body": body} if {
	complete
	branch != ""
	not matches
	body := json.marshal({"name": branch})
}
