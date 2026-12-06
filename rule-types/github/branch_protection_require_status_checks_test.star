ENTITY = {"owner": "coolhead", "name": "haze-wave", "type": "repository", "default_branch": "main"}

def protection_url(branch):
    return "/repos/coolhead/haze-wave/branches/%s/protection" % branch

def with_status_checks(branch):
    return body('{"required_status_checks": {"url": "https://api.github.com%s/required_status_checks", "strict": false, "contexts": []}}' % protection_url(branch))

WITHOUT_STATUS_CHECKS = body('{"required_pull_request_reviews": {"required_approving_review_count": 1}}')

NOT_PROTECTED = body('{"message": "Branch not protected", "status": "404"}').code(404)

def status_checks(mock_http, params = {}):
    return eval(
        rule = "branch_protection_require_status_checks",
        entity = ENTITY,
        params = params,
        mock_http = mock_http,
    )

def test_default_branch_requires_status_checks():
    res = status_checks({protection_url("main"): with_status_checks("main")})
    assert.eq(res["status"], "pass")

def test_default_branch_without_status_checks_fails():
    res = status_checks({protection_url("main"): WITHOUT_STATUS_CHECKS})
    assert.eq(res["status"], "fail")

def test_default_branch_not_protected_fails():
    res = status_checks({protection_url("main"): NOT_PROTECTED})
    assert.eq(res["status"], "fail")

def test_branch_param_requires_status_checks():
    # Only the release branch requires status checks, so this passes only
    # if the rule checks the branch named in the params.
    res = status_checks(
        {
            protection_url("release"): with_status_checks("release"),
            protection_url("main"): WITHOUT_STATUS_CHECKS,
        },
        params = {"branch": "release"},
    )
    assert.eq(res["status"], "pass")

def test_branch_param_without_status_checks_fails():
    res = status_checks(
        {
            protection_url("release"): WITHOUT_STATUS_CHECKS,
            protection_url("main"): with_status_checks("main"),
        },
        params = {"branch": "release"},
    )
    assert.eq(res["status"], "fail")
