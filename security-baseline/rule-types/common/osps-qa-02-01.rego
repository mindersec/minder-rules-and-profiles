# METADATA
#
# name: osps-qa-02-01
# title: Package management file listing dependencies is present
# description: |
#   This rule ensures that the repository provides a dependency list that accounts
#   for the direct language dependencies when the package management system supports it.
#   For Ruby, JavaScript and Rust it checks for a lockfile (Gemfile.lock,
#   package-lock.json or yarn.lock, Cargo.lock) next to the package file.
#   For Go, go.mod itself lists the direct dependencies, so a repository with a
#   go.mod passes; go.sum is not required.
# custom:
#   short_failure_message: No package management file listing dependencies was found
#   severity:
#     value: info
#   release_phase: alpha
#   guidance: |
#     Ensure that the repository provides a dependency list that accounts for the direct
#     language dependencies in the form of a lockfile, for example Gemfile.lock,
#     package-lock.json etc.
#     Ensure the lockfile is in the same directory as the package file.
#     For Go, go.mod is accepted as the dependency list on its own.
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

default message := "Cannot find lockfile in the same directory as the package file"

package_manager_files := [
	{"name": "Gemfile", "lockfiles": ["Gemfile.lock"]},
	# go.mod lists the direct dependencies itself, so no lockfile is required.
	{"name": "go.mod", "lockfiles": []},
	{"name": "package.json", "lockfiles": ["package-lock.json", "yarn.lock"]},
	{"name": "Cargo.toml", "lockfiles": ["Cargo.lock"]},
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

	# Ensure a lockfile exists for the required file in the same directory
	lockfile_exists(dir, package_manager.lockfiles)
}

# A package manager without required lockfiles is satisfied by its package file.
lockfile_exists(_, lockfiles) if count(lockfiles) == 0

lockfile_exists(dir, lockfiles) if {
	some lockfile in lockfiles
	count(file.ls_glob(sprintf("%s/%s", [dir, lockfile]))) > 0
}
