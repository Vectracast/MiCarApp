"""Test certificate selection with synthetic command output, without using a developer account."""
import base64
import hashlib
from pathlib import Path
import runpy
import tempfile
from unittest.mock import patch

root = Path(__file__).resolve().parents[1]
stage = runpy.run_path(str(root / 'Scripts/embed-client-cert.py'))['stage']
fixture = root / 'Tests/RoadLyricsSimulator.cer'
der = fixture.read_bytes()

def pem(data):
    return b'-----BEGIN CERTIFICATE-----\n' + base64.encodebytes(data) + b'-----END CERTIFICATE-----\n'

with tempfile.TemporaryDirectory() as directory:
    output = Path(directory) / 'staged.cer'
    env = dict(PLATFORM_NAME='iphonesimulator', CONFIGURATION='Debug',
               SCRIPT_OUTPUT_FILE_0=str(output), SCRIPT_INPUT_FILE_1=str(fixture))
    with patch('subprocess.check_output', return_value=pem(b'not selected') + pem(der)) as lookup:
        stage(env)
        assert output.read_bytes() == der
        stage(dict(env, CONFIGURATION='Release'))
        assert not output.read_bytes()
        env.update(PLATFORM_NAME='iphoneos', CODE_SIGNING_ALLOWED='NO')
        stage(env)
        assert not output.read_bytes()
        lookup.assert_not_called()
        env.update(CODE_SIGNING_ALLOWED='YES', EXPANDED_CODE_SIGN_IDENTITY_NAME='unit test',
                   EXPANDED_CODE_SIGN_IDENTITY=hashlib.sha1(der).hexdigest().upper())
        stage(env)
        assert output.read_bytes() == der
        try:
            stage(dict(env, EXPANDED_CODE_SIGN_IDENTITY='0' * 40))
        except ValueError:
            pass
        else:
            raise AssertionError('Incorrect signing identity accepted')
print('PASS simulator-only fixture, unsigned builds, exact public certificate selection, mismatch rejection')
