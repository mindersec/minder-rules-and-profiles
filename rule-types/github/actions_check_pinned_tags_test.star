ENTITY = {"owner": "mindersec", "name": "minder", "type": "repository", "default_branch": "main"}

WORKFLOWS = txtar(read_file("testdata/actions_check_pinned_tags.txtar"))

# exclude is optional; a rule with no exclude list must still report (#70).
NO_EXCLUDE = {}

# Excludes an action none of the workflows use, so nothing is skipped.
EXCLUDE_OTHER_ACTION = {"exclude": ["slsa-framework/slsa-github-generator"]}

# Excludes actions/checkout by name, whatever it is pinned to.
EXCLUDE_CHECKOUT = {"exclude": ["actions/checkout"]}

# Excludes only the exact reference actions/checkout@v4.
EXCLUDE_CHECKOUT_V4 = {"exclude": ["actions/checkout@v4"]}


def workflows(*names):
    """The named workflows from the txtar archive, as mock_fs files."""
    return {".github/workflows/" + n: WORKFLOWS[".github/workflows/" + n] for n in names}


def check(profile, *names):
    return eval(
        rule="actions_check_pinned_tags",
        entity=ENTITY,
        profile=profile,
        mock_fs=workflows(*names),
    )


def test_full_sha_and_local_actions_pass():
    res = check(NO_EXCLUDE, "pinned.yml")
    assert.eq(res["status"], "pass")


def test_tag_fails_without_exclude():
    res = check(NO_EXCLUDE, "tag.yml")
    assert.eq(res["status"], "fail")


def test_tag_fails_with_exclude_for_another_action():
    res = check(EXCLUDE_OTHER_ACTION, "tag.yml")
    assert.eq(res["status"], "fail")


def test_excluded_action_passes():
    res = check(EXCLUDE_CHECKOUT, "tag.yml")
    assert.eq(res["status"], "pass")


def test_excluded_full_reference_passes():
    res = check(EXCLUDE_CHECKOUT_V4, "tag.yml")
    assert.eq(res["status"], "pass")


def test_short_sha_fails():
    res = check(EXCLUDE_OTHER_ACTION, "short-sha.yml")
    assert.eq(res["status"], "fail")


def test_long_non_hex_ref_fails():
    res = check(EXCLUDE_OTHER_ACTION, "branch.yml")
    assert.eq(res["status"], "fail")


def test_every_unpinned_action_is_reported():
    res = check(NO_EXCLUDE, "pinned.yml", "tag.yml", "release.yml")
    assert.eq(res["status"], "fail")

    # All four unpinned actions, across two workflows and two jobs, are
    # reported; the pinned actions and the local action are not. (The message
    # format varies between mindev versions, so check what it names rather
    # than counting lines.)
    for unwanted in ["actions/setup-go@", "./.github/actions/setup", "workflows/pinned.yml"]:
        assert.true(unwanted not in res["message"], "reported: " + unwanted)
    for want in [
        "'.github/workflows/tag.yml' uses an unpinned action 'actions/checkout@v4'",
        "'.github/workflows/release.yml' uses an unpinned action 'actions/checkout@v4' in job 'build'",
        "'.github/workflows/release.yml' uses an unpinned action 'actions/cache@v4' in job 'publish'",
        "'.github/workflows/release.yml' uses an unpinned action 'softprops/action-gh-release@v2' in job 'publish'",
    ]:
        assert.true(want in res["message"], "missing: " + want)


def test_reusable_workflow_at_branch_fails():
    res = check(NO_EXCLUDE, "reusable.yml")
    assert.eq(res["status"], "fail")
    assert.true("'some-org/workflows/.github/workflows/build.yml@main' in job 'build'" in res["message"], res["message"])
    for unwanted in ["job 'pinned'", "job 'local'"]:
        assert.true(unwanted not in res["message"], "reported: " + unwanted)


def test_excluded_reusable_workflow_passes():
    res = check({"exclude": ["some-org/workflows/.github/workflows/build.yml"]}, "reusable.yml")
    assert.eq(res["status"], "pass")
