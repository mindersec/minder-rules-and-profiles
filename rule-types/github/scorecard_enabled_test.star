ENTITY = {"type": "repository", "default_branch": "main"}
PROFILE = {"schedule_interval": "15 3 * * 4", "publish_results": False}
SCORECARD_ACTION = "ossf/scorecard-action@v2.3.3"


def check_workflow(job_id, action):
    workflow = """\
name: Scorecard
on: workflow_dispatch
jobs:
  build:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
  %s:
    runs-on: ubuntu-latest
    steps:
      - uses: %s
""" % (job_id, action)
    return eval(
        rule="scorecard_enabled",
        entity=ENTITY,
        profile=PROFILE,
        mock_fs={".github/workflows/scorecard-analysis.yml": workflow},
    )


def test_scorecard_in_custom_job_passes():
    assert.eq(check_workflow("scorecard", SCORECARD_ACTION)["status"], "pass")


def test_scorecard_in_analyze_job_passes():
    assert.eq(check_workflow("analyze", SCORECARD_ACTION)["status"], "pass")


def test_workflow_without_scorecard_fails():
    assert.eq(check_workflow("analyze", "actions/setup-go@v5")["status"], "fail")
