ENTITY = {"type": "repository", "default_branch": "main"}
PROFILE = {"languages": [], "schedule_interval": "15 3 * * 4"}

def check_workflow(job_id, action):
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
    return eval(
        rule = "codeql_enabled",
        entity = ENTITY,
        profile = PROFILE,
        mock_fs = {".github/workflows/codeql.yml": workflow},
    )

def test_codeql_in_analyze_job_passes():
    assert.eq(check_workflow("analyze", "github/codeql-action/analyze@v4")["status"], "pass")

def test_codeql_in_other_job_passes():
    assert.eq(check_workflow("CodeQL-Build", "github/codeql-action/analyze@v4")["status"], "pass")

def test_codeql_without_analyze_step_fails():
    assert.eq(check_workflow("analyze", "github/codeql-action/autobuild@v4")["status"], "fail")

def test_no_workflows_fails():
    res = eval(rule = "codeql_enabled", entity = ENTITY, profile = PROFILE, mock_fs = {"README.md": "# x\n"})
    assert.eq(res["status"], "fail")
