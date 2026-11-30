ENTITY = {"owner": "mindersec", "name": "minder", "type": "repository", "default_branch": "main"}

SHA = "11bd71901bbe5b1630ceea73d27597364c9af683"


def workflow(*uses):
    """A workflow file with one step per uses reference."""
    steps = "".join(["      - uses: %s\n" % u for u in uses])
    return "on: push\njobs:\n  build:\n    runs-on: ubuntu-latest\n    steps:\n" + steps


def check(profile, *uses):
    return eval(
        rule="actions_check_pinned_tags",
        entity=ENTITY,
        profile=profile,
        mock_fs={".github/workflows/ci.yml": workflow(*uses)},
    )


def test_full_sha_passes():
    assert.eq(check({}, "actions/checkout@" + SHA)["status"], "pass")


def test_tag_fails_without_exclude():
    # Issue #70: a rule with no exclude list must still report unpinned actions.
    assert.eq(check({}, "actions/checkout@v4")["status"], "fail")


def test_tag_fails_with_exclude_for_another_action():
    res = check({"exclude": ["slsa-framework/slsa-github-generator"]}, "actions/checkout@v4")
    assert.eq(res["status"], "fail")


def test_excluded_action_passes():
    res = check({"exclude": ["actions/checkout"]}, "actions/checkout@v4")
    assert.eq(res["status"], "pass")


def test_excluded_full_reference_passes():
    res = check({"exclude": ["actions/checkout@v4"]}, "actions/checkout@v4")
    assert.eq(res["status"], "pass")


OTHER = {"exclude": ["slsa-framework/slsa-github-generator"]}


def test_short_sha_fails():
    # A short SHA is not an immutable reference: only a full 40-character SHA is.
    # An exclude list is set so this fails for the length, not because of #70.
    assert.eq(check(OTHER, "actions/checkout@11bd719")["status"], "fail")


def test_long_non_hex_ref_fails():
    # 40 characters, but a branch name rather than a SHA.
    assert.eq(check(OTHER, "actions/checkout@release-branch-with-a-forty-char-name-xx")["status"], "fail")


def test_local_action_passes():
    assert.eq(check({}, "./.github/actions/setup")["status"], "pass")
