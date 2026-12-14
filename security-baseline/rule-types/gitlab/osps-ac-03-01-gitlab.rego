# METADATA
#
# name: osps-ac-03-01-gitlab
# title: Prevent overwriting git history
# description: Disallow force pushes to the default branch
# custom:
#   short_failure_message: Force pushes are allowed
#   severity:
#     value: info
#   release_phase: alpha
#   guidance: |
#     Ensure that force pushes are disabled for the default branch
#     protection rule.
#
#     This setting prevents users with push access from force pushing
#     to the branch, preserving the integrity of the commit history.
#
#     If a wildcard or inherited rule allows force pushes, update that
#     rule in GitLab. If GitLab returns 100 protection rules, review the
#     full list in GitLab. Minder v0.4.0 and earlier report a remediation
#     error in these cases. Versions with the empty-method fix skip remediation.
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
#         # The GitLab client decodes the path once before joining it to the API URL.
#         endpoint: '{{- $_ := mapGet .EvalResultOutput "method" -}}/projects/{{.Entity.RepoId}}/protected_branches{{with .EvalResultOutput.path}}/{{urlquery (urlquery .)}}{{end}}'
#         body: '{{ .EvalResultOutput.body }}'

package minder

import rego.v1

default allow := false

default message := "Force pushes are allowed on the default branch"

branch := input.properties["gitlab/default_branch"]

# GitLab treats only * as a wildcard, including across slashes.
matching := [protection |
	some protection in input.ingested
	pattern := regex.replace(protection.name, `([\\.^$+?(){}\[\]|])`, `\${1}`)
	regex.match(concat("", ["^", replace(pattern, "*", ".*"), "$"]), branch)
]

# GitLab applies the most permissive force-push setting across matching rules.
# https://docs.gitlab.com/user/project/repository/branches/protection_rules/#force-push-permissions
force_push := [protection |
	some protection in matching
	protection.allow_force_push != false
]

# A full page can hide other matching protections.
complete if {
	is_array(input.ingested)
	count(input.ingested) < 100
}

allow if {
	complete
	count(matching) > 0
	count(force_push) == 0
}

message := "Unable to check all branch protections" if not complete

default output := {}

output := {"method": "POST", "path": "", "body": body} if {
	complete
	branch != ""
	count(matching) == 0
	body := json.marshal({"name": branch, "allow_force_push": false})
}

output := {"method": "PATCH", "path": branch, "body": body} if {
	complete
	count(force_push) == 1
	force_push[0].name == branch
	force_push[0].allow_force_push == true
	not object.get(force_push[0], "inherited", false)
	body := json.marshal({"allow_force_push": false})
}
