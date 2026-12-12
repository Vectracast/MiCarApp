"""Stage only the public leaf selected by Xcode. Never export signing keys."""
import base64
import hashlib
import os
from pathlib import Path
import re
import subprocess


def signing_certificate(name, identifier):
    # Multiple signing certificates can have the same display name.
    if not name or not re.fullmatch(r'[0-9a-fA-F]{40}', identifier):
        raise ValueError('Xcode did not resolve a signing certificate')
    output = subprocess.check_output([
        '/usr/bin/security', 'find-certificate', '-a', '-p', '-c', name,
    ])
    for block in re.findall(b'-----BEGIN CERTIFICATE-----(.*?)-----END CERTIFICATE-----', output, re.S):
        der = base64.b64decode(b''.join(block.split()), validate=True)
        # This is the Xcode selector only. The app computes SHA-256 over DER at runtime.
        if hashlib.sha1(der).hexdigest() == identifier.lower():
            return der
    raise ValueError('No public certificate matches the selected Xcode identity')


def stage(env):
    target = Path(env['SCRIPT_OUTPUT_FILE_0'])
    target.parent.mkdir(parents=True, exist_ok=True)
    data = b''
    if env['PLATFORM_NAME'] == 'iphonesimulator':
        if env['CONFIGURATION'] == 'Debug':
            data = Path(env['SCRIPT_INPUT_FILE_1']).read_bytes()
    elif env['PLATFORM_NAME'] == 'iphoneos' and env.get('CODE_SIGNING_ALLOWED') == 'YES':
        data = signing_certificate(env.get('EXPANDED_CODE_SIGN_IDENTITY_NAME', ''),
                                   env.get('EXPANDED_CODE_SIGN_IDENTITY', ''))
    # Clear stale data in unsigned builds, including after a configuration change.
    if not target.exists() or target.read_bytes() != data:
        target.write_bytes(data)


if __name__ == '__main__':
    stage(os.environ)
