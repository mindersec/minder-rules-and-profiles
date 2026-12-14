ENTITY = {"owner": "coolhead", "name": "haze-wave", "type": "repository", "default_branch": "main"}

def PASS(res):
    assert.eq(res["status"], "pass")

def FAIL(res):
    assert.true(res["status"] in ("fail", "error"))

def eval_dockerfile(dockerfile):
    return eval(
        rule="dockerfile_no_latest_tag",
        entity=ENTITY,
        mock_fs={"Dockerfile": dockerfile}
    )

def test_pinned_tag_passes():
    PASS(eval_dockerfile("""
FROM golang:1.21.4
RUN echo hello
"""))

def test_digest_pinned_passes():
    PASS(eval_dockerfile("""
FROM golang@sha256:337543447173c2238c78d4851456760dcc57c1dfa8c3bcd94cbee8b0f7b32ad0
RUN echo hello
"""))

def test_multistage_pinned_passes():
    PASS(eval_dockerfile("""
FROM node:20 AS builder
RUN npm ci
FROM golang:1.21.4
COPY --from=builder /app /app
"""))

def test_latest_tag_fails():
    FAIL(eval_dockerfile("""
FROM golang:latest
RUN echo hello
"""))

def test_platform_latest_tag_fails():
    FAIL(eval_dockerfile("""
FROM --platform=$BUILDPLATFORM golang:latest AS build
RUN echo hello
"""))

# An image reference without any tag implicitly resolves to 'latest',
# so it must fail as well (this is why the rego matches `FROM [^: ]+`).
def test_untagged_base_image_fails():
    FAIL(eval_dockerfile("""
FROM scratch
COPY app /app
"""))

def test_mixed_pinned_and_latest_fails():
    FAIL(eval_dockerfile("""
FROM node:20 AS builder
FROM golang:1.21.4 AS build
FROM debian:latest
"""))

# Issue #102: Dockerfiles outside the repository root must be checked too.
LATEST = "FROM golang:latest\n"
PINNED = "FROM golang:1.21.4\n"

def check(files):
    return eval(rule="dockerfile_no_latest_tag", entity=ENTITY, profile={}, mock_fs=files)

def test_no_dockerfile_passes():
    assert.eq(check({"README.md": "hello\n"})["status"], "pass")

def test_nested_dockerfile_latest_fails():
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
