# METADATA
#
# name: osps-gv-03-01
# title: Contribution process is explained
# description: |
#   Ensure that either a CONTRIBUTING file or CONTRIBUTING/ folder is
#   available.
# custom:
#   short_failure_message: No CONTRIBUTING file or folder was found
#   severity:
#     value: info
#   release_phase: alpha
#   guidance: |
#     Source code must be accompanied by a `CONTRIBUTING` file or a
#     `CONTRIBUTING/` folder at the root of the project source tree.  A
#     `CONTRIBUTING` file in the `.github` or `docs` directory also works.
#   def:
#     provider_traits: ["git"]
#     in_entity: repository
#     ingest:
#       type: git
#     eval:
#       rego:
#         type: deny-by-default
#     remediate:
#       # Ask the project to add a CONTRIBUTING file.  This is an issue and not
#       # a pull request because the contents have to be written by a person.
#       type: issue
#       issue:
#         title: 'Add a CONTRIBUTING file'
#         body: |
#           Minder did not find a `CONTRIBUTING` file or `CONTRIBUTING/` folder
#           in `{{.Entity.Owner}}/{{.Entity.Name}}`.  It looked in the root of the
#           repository, `.github` and `docs`.
#
#           A contributing guide tells new contributors how to report bugs,
#           propose changes and get a pull request reviewed.  Please add a
#           `CONTRIBUTING.md` (or `CONTRIBUTING`) file at the root of the
#           repository.  GitHub links to it from the new issue and pull request
#           pages.  A good guide usually covers:
#
#           * how to build and test the project
#           * how to propose a change, and who reviews it
#           * the code style and commit message conventions
#           * where to ask questions
#
#           See GitHub's guide to
#           [setting up contributor guidelines](https://docs.github.com/en/communities/setting-up-your-project-for-healthy-contributions/setting-guidelines-for-repository-contributors).

package minder

import rego.v1

default allow := false

# GitHub supports a contributing guide in any of these places, and ignores the
# case of the file name.
allow if {
	some location in ["*", ".github/*", "docs/*"]
	some path in file.ls_glob(location)

	# Match the file name only.  Paths use \ when testing on Windows.
	regex.match(`(?i)(^|[/\\])contributing[^/\\]*$`, path)
	file.read(path) != ""
}

# A CONTRIBUTING/ folder at the root is accepted too.
allow if {
	some path in file.ls_glob("CONTRIBUTING/*")
	file.read(path) != ""
}
