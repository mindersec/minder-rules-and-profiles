# METADATA
#
# name: osps-do-02-01
# title: Public feedback mechanism supported
# description: |
#   Ensures that public feedback (via GitHub issues and/or discussions)
#   are available for users of the software, allowing them to report bugs
#   and suggest improvements.
# custom:
#   short_failure_message: No public feedback mechanism found
#   severity:
#     value: medium
#   release_phase: alpha
#   guidance: |
#     Ensure that issues or discussions are enabled on the repository, and
#     that users can view issues and find reports from other users.
#
#     This rule will not currently detect the usage of an external feedback
#     system (for example, Jira or Trello).
#   def:
#     provider_traits: ["rest", "github"]
#     in_entity: repository
#     ingest:
#       type: rest
#       rest:
#         endpoint: "/repos/{{.Entity.Owner}}/{{.Entity.Name}}"
#         parse: json
#     eval:
#       rego:
#         type: deny-by-default
#     remediate:
#       type: rest
#       rest:
#         method: PATCH
#         endpoint: "/repos/{{.Entity.Owner}}/{{.Entity.Name}}"
#         body: |
#           { "has_issues": true }

package minder

import rego.v1

default allow := false

allow if input.ingested.has_issues
allow if input.ingested.has_discussions
