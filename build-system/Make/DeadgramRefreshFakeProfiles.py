"""Re-dates the repository's fake provisioning profiles and re-signs them with the fake self-signed identity.

The profiles in build-system/fake-codesigning expired on 2026-10-30, which makes rules_apple refuse to package the
app ("provisioning profile ExpirationDate ... is in the past"). This writes a copy of the fake codesigning folder
with the same profiles, valid until 2036, for unsigned / self-signed CI builds. macOS only.

Usage: python3 build-system/Make/DeadgramRefreshFakeProfiles.py <source fake-codesigning dir> <output dir>
"""
import os
import shutil
import sys
import tempfile

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

from BuildEnvironment import run_executable_with_output
import GenerateProfiles


def main():
    source, output = sys.argv[1], sys.argv[2]
    if os.path.exists(output):
        shutil.rmtree(output)
    shutil.copytree(source, output)

    p12_path = os.path.join(source, 'certs', 'SelfSigned.p12')
    identity = GenerateProfiles.get_signing_identity_from_p12(p12_path, '')
    if not identity:
        print('Could not read the signing identity from {}'.format(p12_path))
        sys.exit(1)
    keychain = GenerateProfiles.setup_temp_keychain(p12_path, '')
    try:
        profiles_dir = os.path.join(output, 'profiles')
        for name in sorted(os.listdir(profiles_dir)):
            if not name.endswith('.mobileprovision'):
                continue
            path = os.path.join(profiles_dir, name)
            plist = run_executable_with_output('security', arguments=['cms', '-D', '-i', path], stderr_to_stdout=False, check_result=True)
            plist_path = tempfile.mktemp(suffix='.plist')
            with open(plist_path, 'w') as file:
                file.write(plist)
            run_executable_with_output('plutil', arguments=['-replace', 'ExpirationDate', '-date', '2036-01-01T00:00:00Z', plist_path], check_result=True)
            run_executable_with_output('plutil', arguments=['-replace', 'TimeToLive', '-integer', '3650', plist_path], check_result=False)
            run_executable_with_output('plutil', arguments=['-remove', 'DER-Encoded-Profile', plist_path], check_result=False)
            os.unlink(path)
            run_executable_with_output('security', arguments=['cms', '-S', '-k', keychain, '-N', identity, '-i', plist_path, '-o', path], check_result=True)
            os.unlink(plist_path)
            check = run_executable_with_output('security', arguments=['cms', '-D', '-i', path], stderr_to_stdout=False, check_result=True)
            if '2036-01-01' not in check:
                print('Refreshing {} failed'.format(name))
                sys.exit(1)
            print('Refreshed {}'.format(name))
    finally:
        GenerateProfiles.cleanup_temp_keychain(keychain)


if __name__ == '__main__':
    main()
