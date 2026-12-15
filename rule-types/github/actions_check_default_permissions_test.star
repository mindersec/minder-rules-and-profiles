ENTITY = {"owner": "mindersec", "name": "minder", "type": "repository", "default_branch": "main"}

WORKFLOWS = txtar(read_file("testdata/actions_check_default_permissions.txtar"))


def check(*names):
    """Evaluate the rule against the named files from the txtar archive."""
    return eval(
        rule="actions_check_default_permissions",
        entity=ENTITY,
        profile={},
        mock_fs={".github/workflows/" + n: WORKFLOWS[".github/workflows/" + n] for n in names},
    )


def test_top_level_permissions_pass():
    assert.eq(check("top-level.yml")["status"], "pass")


def test_empty_permissions_pass():
    assert.eq(check("empty.yaml")["status"], "pass")


def test_permissions_on_every_job_pass():
    assert.eq(check("every-job.yml")["status"], "pass")


def test_permissions_on_one_of_two_jobs_fails():
    assert.eq(check("one-job.yml")["status"], "fail")


def test_missing_permissions_fail():
    assert.eq(check("top-level.yml", "missing.yml")["status"], "fail")


def test_other_files_are_ignored():
    assert.eq(check("top-level.yml", "README.md")["status"], "pass")


def test_other_files_do_not_hide_a_failure():
    assert.eq(check("missing.yml", "README.md")["status"], "fail")


def test_repository_without_workflows_passes():
    assert.eq(check()["status"], "pass")


def test_output_names_the_files():
    # missing.yml has no name, which GitHub allows.
    res = check("top-level.yml", "missing.yml", "one-job.yml")
    assert.eq(res["status"], "fail")
    for want in ["missing.yml", "one-job.yml"]:
        assert.true(want in res["output"], "missing: " + want)
    assert.true("top-level.yml" not in res["output"], "reported: top-level.yml")
