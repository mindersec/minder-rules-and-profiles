ENTITY = {"owner": "coolhead", "name": "haze-wave", "type": "repository", "default_branch": "main"}

def eval_policy(files, profile={"filename": "SECURITY.md"}):
    return eval(
        rule="security_policy",
        entity=ENTITY,
        profile=profile,
        mock_fs=files,
    )

def test_root_security_policy_passes():
    res = eval_policy({"SECURITY.md": "# Security Policy\n"})
    assert.eq(res["status"], "pass")

def test_dot_github_security_policy_passes():
    res = eval_policy({".github/SECURITY.md": "# Security Policy\n"})
    assert.eq(res["status"], "pass")

def test_docs_security_policy_passes():
    res = eval_policy({"docs/SECURITY.md": "# Security Policy\n"})
    assert.eq(res["status"], "pass")

def test_custom_path_passes():
    res = eval_policy(
        {"policies/SECURITY.md": "# Security Policy\n"},
        profile={"filename": "policies/SECURITY.md"},
    )
    assert.eq(res["status"], "pass")

def test_custom_path_does_not_match_other_directories():
    res = eval_policy(
        {".github/policies/SECURITY.md": "# Security Policy\n"},
        profile={"filename": "policies/SECURITY.md"},
    )
    assert.eq(res["status"], "fail")

def test_missing_security_policy_fails():
    res = eval_policy({"README.md": "# Repo\n"})
    assert.eq(res["status"], "fail")
