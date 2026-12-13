# METADATA
#
# name: osps-qa-02-01
# title: Package management file listing dependencies is present
# description: |
#   This rule ensures that the repository provides a dependency list that accounts
#   for the direct language dependencies when the package management system supports it.
#   It checks for the presence of a dependency list or lockfile such as
#   Gemfile.lock, go.mod, package-lock.json or Cargo.lock.
# custom:
#   short_failure_message: No package management file listing dependencies was found
#   severity:
#     value: info
#   release_phase: alpha
#   guidance: |
#     Ensure that the repository provides a dependency list that accounts for the direct
#     language dependencies in a manifest or lockfile, for example go.mod,
#     Gemfile.lock, package-lock.json or Cargo.lock.
#     Ensure the dependency list is in the same directory as the package file.
#   def:
#     provider_traits: ["git"]
#     in_entity: repository
#     ingest:
#       type: git
#     eval:
#       rego:
#         type: deny-by-default

package minder

import rego.v1

default allow := false

default skip := false

default message := "Cannot find a dependency list in the same directory as the package file"

package_manager_files := [
	{"name": "Gemfile", "dependency_files": ["Gemfile.lock"]},
	{"name": "go.mod", "dependency_files": ["go.mod"]},
	{"name": "package.json", "dependency_files": ["package-lock.json", "yarn.lock"]},
	{"name": "Cargo.toml", "dependency_files": ["Cargo.lock"]},
]

skip if {
	# Skip if no package manager file exists
	every package_manager in package_manager_files {
		required_files := file.ls_glob(sprintf("./%s", [package_manager.name]))
		count(required_files) == 0
	}
}

allow if {
	# Ensure that we find the required file
	some package_manager in package_manager_files
	package_files := file.ls_glob(sprintf("./%s", [package_manager.name]))
	count(package_files) > 0

	# Get the directory for the package file
	some package_path in package_files
	dir := trim_suffix(package_path, sprintf("/%s", [package_manager.name]))

	# Ensure a dependency list exists for the package file in the same directory
	dependency_file_exists(dir, package_manager.dependency_files)
}

dependency_file_exists(dir, dependency_files) if {
	some dependency_file in dependency_files
	count(file.ls_glob(sprintf("%s/%s", [dir, dependency_file]))) > 0
}
