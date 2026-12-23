ENTITY = {
    "type": "repository",
    "default_branch": "main",
    "properties": {"github/repo_owner": "me", "github/repo_name": "myrepo"},
}
DEFAULT_SETUP = "/repos/me/myrepo/code-scanning/default-setup"

def check_codeql(response, action = None):
    files = {"README.md": "# x\n"}
    if action:
        files[".github/workflows/codeql.yml"] = """\
name: CodeQL
on: push
jobs:
  scan:
    runs-on: ubuntu-latest
    steps:
      - uses: %s
""" % action
    return eval(
        rule = "codeql_setup",
        entity = ENTITY,
        data_sources = ["../../data-sources/codeql.yaml"],
        mock_fs = files,
        mock_http = {DEFAULT_SETUP: response},
    )

def test_analyze_step_passes_even_if_lookup_is_denied():
    res = check_codeql(body("{}").code(403), "github/codeql-action/analyze@v4")
    assert.eq(res["status"], "pass")

def test_default_setup_without_workflows_passes():
    res = check_codeql(body('{"state": "configured"}'))
    assert.eq(res["status"], "pass")

def test_no_analyze_step_or_default_setup_fails():
    res = check_codeql(body('{"state": "not-configured"}'), "github/codeql-action/init@v4")
    assert.eq(res["status"], "fail")
    assert.true("CodeQL is not enabled" in res.get("details", res["message"]))

def test_inaccessible_default_setup_fails():
    for status in [401, 403, 404, 429, 503]:
        res = check_codeql(body("{}").code(status))
        assert.eq(res["status"], "fail")
        assert.true("Could not verify CodeQL default setup" in res.get("details", res["message"]))

def test_only_successful_responses_can_confirm_default_setup():
    res = check_codeql(body('{"state": "configured"}').code(403))
    assert.eq(res["status"], "fail")

def test_missing_or_unknown_state_fails():
    for response in [body("{}"), body('{"state": "unknown"}')]:
        assert.eq(check_codeql(response)["status"], "fail")
