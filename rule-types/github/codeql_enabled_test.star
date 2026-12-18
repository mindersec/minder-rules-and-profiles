ENTITY = {
    "type": "repository",
    "default_branch": "main",
    "properties": {"github/repo_owner": "me", "github/repo_name": "myrepo"},
}
DEFAULT_SETUP = "/repos/me/myrepo/code-scanning/default-setup"
PROFILE = {"languages": [], "schedule_interval": "15 3 * * 4"}

def check_codeql(files, response):
    return eval(
        rule = "codeql_enabled",
        entity = ENTITY,
        profile = PROFILE,
        data_sources = ["../../data-sources/codeql.yaml"],
        mock_fs = files,
        mock_http = {DEFAULT_SETUP: response},
    )["status"]

def check_workflow(job_id, action, response = body('{"state": "not-configured"}')):
    workflow = """\
name: CodeQL
on: push
jobs:
  build:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
  %s:
    runs-on: ubuntu-latest
    steps:
      - uses: github/codeql-action/init@v4
      - uses: %s
""" % (job_id, action)
    return check_codeql({".github/workflows/codeql.yml": workflow}, response)

def test_codeql_in_analyze_job_passes():
    assert.eq(check_workflow("analyze", "github/codeql-action/analyze@v4"), "pass")

def test_codeql_in_other_job_passes():
    assert.eq(check_workflow("CodeQL-Build", "github/codeql-action/analyze@v4", body("{}").code(403)), "pass")

def test_codeql_without_analyze_step_fails():
    assert.eq(check_workflow("analyze", "github/codeql-action/autobuild@v4"), "fail")

def test_no_workflows_fails():
    assert.eq(check_codeql({"README.md": "# x\n"}, body('{"state": "not-configured"}')), "fail")

def test_default_setup_without_workflows_passes():
    assert.eq(check_codeql({"README.md": "# x\n"}, body('{"state": "configured"}')), "pass")

def test_inaccessible_default_setup_skips_evaluation():
    assert.eq(check_codeql({"README.md": "# x\n"}, body('{"message": "Forbidden"}').code(403)), "skip")
