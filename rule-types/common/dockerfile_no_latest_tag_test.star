ENTITY = {"owner": "mindersec", "name": "minder", "type": "repository", "default_branch": "main"}

LATEST = "FROM golang:latest\n"
PINNED = "FROM golang:1.21.4\n"


def check(files):
    return eval(rule="dockerfile_no_latest_tag", entity=ENTITY, profile={}, mock_fs=files)


def test_root_dockerfile_latest_fails():
    assert.eq(check({"Dockerfile": LATEST})["status"], "fail")


def test_root_dockerfile_pinned_passes():
    assert.eq(check({"Dockerfile": PINNED})["status"], "pass")


def test_no_dockerfile_passes():
    assert.eq(check({"README.md": "hello\n"})["status"], "pass")


def test_nested_dockerfile_latest_fails():
    # Issue #102: Dockerfiles outside the repository root were not checked.
    res = check({"Dockerfile": PINNED, "docker/server/Dockerfile": LATEST})
    assert.eq(res["status"], "fail")
    assert.true("docker/server/Dockerfile" in res["message"] or "docker/server/Dockerfile" in str(res["details"]))


def test_named_dockerfiles_latest_fail():
    for name in ["build/Dockerfile.dev", "api.Dockerfile", "deploy/worker.dockerfile"]:
        assert.eq(check({name: LATEST})["status"], "fail")


def test_nested_dockerfiles_pinned_pass():
    res = check({"Dockerfile": PINNED, "docker/server/Dockerfile": PINNED, "api.Dockerfile": PINNED})
    assert.eq(res["status"], "pass")


def test_files_that_only_mention_dockerfile_pass():
    res = check({"docs/Dockerfile.md": LATEST, "Dockerfile": PINNED})
    assert.eq(res["status"], "pass")
