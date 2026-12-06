ENTITY = {"owner": "coolhead", "name": "haze-wave", "type": "repository", "default_branch": "main"}

# A dependabot configuration with a gomod and a github-actions entry.
CONFIG = """version: 2
updates:
  - package-ecosystem: "gomod"
    directory: "/"
    schedule:
      interval: "weekly"
  - package-ecosystem: "github-actions"
    directory: "/"
    schedule:
      interval: "weekly"
"""

def dependabot(files, ecosystem = "gomod", apply_if_file = ""):
    return eval(
        rule = "dependabot_configured",
        entity = ENTITY,
        profile = {
            "package_ecosystem": ecosystem,
            "schedule_interval": "",
            "apply_if_file": apply_if_file,
        },
        mock_fs = files,
    )

def test_yml_extension_passes():
    res = dependabot({".github/dependabot.yml": CONFIG})
    assert.eq(res["status"], "pass")

def test_yaml_extension_passes():
    # GitHub reads the configuration from .github/dependabot.yml or .github/dependabot.yaml.
    res = dependabot({".github/dependabot.yaml": CONFIG})
    assert.eq(res["status"], "pass")

def test_other_ecosystem_fails():
    res = dependabot({".github/dependabot.yml": CONFIG}, ecosystem = "npm")
    assert.eq(res["status"], "fail")

def test_other_ecosystem_fails_with_yaml_extension():
    res = dependabot({".github/dependabot.yaml": CONFIG}, ecosystem = "npm")
    assert.eq(res["status"], "fail")

def test_no_configuration_fails():
    res = dependabot({"go.mod": "module example.com/x\n"})
    assert.eq(res["status"], "fail")

def test_skipped_when_apply_if_file_missing():
    res = dependabot({".github/dependabot.yml": CONFIG}, ecosystem = "npm", apply_if_file = "package.json")
    assert.eq(res["status"], "skip")

def test_evaluated_when_apply_if_file_present():
    res = dependabot({".github/dependabot.yaml": CONFIG, "go.mod": "module example.com/x\n"}, apply_if_file = "go.mod")
    assert.eq(res["status"], "pass")
