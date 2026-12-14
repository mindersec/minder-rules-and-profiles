ENTITY = {
    "name": "project",
    "repo_id": 42,
    "default_branch": "release/v1",
    "properties": {"gitlab/default_branch": "release/v1"},
}


def check(rule, protections):
    return eval(
        rule=rule,
        entity=ENTITY,
        profile={},
        mock_http={"/projects/42/protected_branches": body(json.encode(protections))},
    )


def test_create_default_branch_protection():
    force_push = check("osps-ac-03-01-gitlab", [])
    assert.eq(force_push["status"], "fail")
    assert.eq(force_push["output"]["method"], "POST")
    assert.eq(force_push["output"]["path"], "")
    assert.eq(json.decode(force_push["output"]["body"]), {"name": "release/v1", "allow_force_push": False})

    deletion = check("osps-ac-03-02-gitlab", [])
    assert.eq(deletion["status"], "fail")
    assert.eq(deletion["output"]["method"], "POST")
    assert.eq(json.decode(deletion["output"]["body"]), {"name": "release/v1"})


def test_patch_force_push_without_recreating_protection():
    protections = [{"name": "release/v1", "allow_force_push": True}]
    result = check("osps-ac-03-01-gitlab", protections)
    assert.eq(result["status"], "fail")
    assert.eq(result["output"]["method"], "PATCH")
    assert.eq(result["output"]["path"], "release/v1")
    assert.eq(json.decode(result["output"]["body"]), {"allow_force_push": False})
    assert.eq(check("osps-ac-03-02-gitlab", protections)["status"], "pass")


def test_respect_wildcard_protection():
    wildcard = {"name": "release/*", "allow_force_push": False}
    assert.eq(check("osps-ac-03-01-gitlab", [wildcard])["status"], "pass")
    assert.eq(check("osps-ac-03-02-gitlab", [wildcard])["status"], "pass")

    wildcard["allow_force_push"] = True
    result = check("osps-ac-03-01-gitlab", [wildcard])
    assert.eq(result["status"], "fail")
    assert.eq(result["output"], {})


def test_most_permissive_matching_rule_controls_force_push():
    exact = {"name": "release/v1", "allow_force_push": True}
    wildcard = {"name": "release/*", "allow_force_push": False}
    result = check("osps-ac-03-01-gitlab", [exact, wildcard])
    assert.eq(result["status"], "fail")
    assert.eq(result["output"]["method"], "PATCH")

    exact["allow_force_push"] = False
    wildcard["allow_force_push"] = True
    result = check("osps-ac-03-01-gitlab", [exact, wildcard])
    assert.eq(result["status"], "fail")
    assert.eq(result["output"], {})


def test_skip_writes_when_protection_list_is_full():
    protections = [{"name": "branch-%d" % i, "allow_force_push": False} for i in range(100)]
    for rule in ["osps-ac-03-01-gitlab", "osps-ac-03-02-gitlab"]:
        result = check(rule, protections)
        assert.eq(result["status"], "fail")
        assert.eq(result["output"], {})


def test_leave_inherited_force_push_protection_for_group_admin():
    inherited = {"name": "release/v1", "allow_force_push": True, "inherited": True}
    result = check("osps-ac-03-01-gitlab", [inherited])
    assert.eq(result["status"], "fail")
    assert.eq(result["output"], {})
