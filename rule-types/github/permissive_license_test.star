ENTITY = {"owner": "coolhead", "name": "haze-wave", "type": "repository", "default_branch": "main"}
LICENSE_URL = "/repos/coolhead/haze-wave/license"
SPDX_URL = "/spdx/license-list-data/refs/heads/main/json/licenses.json"

spdx_licenses = body("""{"licenses": [
    {"licenseId": "Apache-2.0", "isOsiApproved": true, "isFsfLibre": true},
    {"licenseId": "CC-BY-ND-4.0", "isOsiApproved": false, "isFsfLibre": false}
]}""")

def permissive_license(mocks):
    return eval(
        rule="permissive_license",
        entity=ENTITY,
        data_sources=["../../data-sources/spdx.yaml"],
        mock_http=dict(mocks, **{SPDX_URL: spdx_licenses}),
    )

def test_approved_license_passes():
    res = permissive_license({LICENSE_URL: body('{"license": {"spdx_id": "Apache-2.0"}}')})
    assert.eq(res["status"], "pass")

def test_unapproved_license_fails():
    res = permissive_license({LICENSE_URL: body('{"license": {"spdx_id": "CC-BY-ND-4.0"}}')})
    assert.eq(res["status"], "fail")
    # Some versions of mindev don't expose "details" and combine it with "message"
    detail = res.get("details", res["message"])
    assert.true(detail.count("License CC-BY-ND-4.0 is not OSI/FSF approved") > 0)

def test_missing_license_fails():
    res = permissive_license({LICENSE_URL: body('{"message": "Not Found"}').code(404)})
    assert.eq(res["status"], "fail")
    detail = res.get("details", res["message"])
    assert.true(detail.count("License details not found") > 0)
