#!/usr/bin/env python3
"""Host preflight: OpenWA's pinned images are in Docker before Compose starts.

Dokploy's daily Docker cleanup on rk-server removes every image no container
uses. While OpenWA is stopped (its encrypted storage stays locked after a
reboot until the operator opens it), that cleanup removed both pinned images,
and the service could not start again: the session survived, the images did
not (found 2026-11-29). The images are therefore also kept in a root-only
archive outside Docker. Before each start a missing image is loaded back from
it, after the archive's checksum is verified; if it still cannot be found the
start fails with the reference that is missing.

  openwa_image_guard.py ensure  ...   before every start (systemd)
  openwa_image_guard.py missing ...   print each reference Docker lacks
  openwa_image_guard.py save    ...   write the archive from Docker's images

The references come from Compose itself (`config --images`), so the archive
follows the same reviewed digests as the service and never a second list.
"""
import argparse
import hashlib
import os
import pathlib
import subprocess
import sys
import tempfile

SERVICES = ('openwa', 'openwa-credential-rotator', 'openwa-bootstrap')
_HEX = frozenset('0123456789abcdef')


def pin_tag(reference):
    """The tag the archive keeps a pinned reference under.

    `docker load` of an image saved without a name in its own repository
    leaves it dangling, and Docker then no longer resolves `repo@sha256:...`
    to it (checked 2026-11-29). Saved as `repo:pin-<digest>`, the same bytes
    load into that repository and the digest reference resolves again.
    """
    name, at, digest = reference.partition('@')
    algorithm, _, value = digest.partition(':')
    if not at or not name or algorithm != 'sha256' or len(value) != 64 or not set(value) <= _HEX:
        raise ValueError(f'OpenWA images must be pinned as name@sha256:<digest>, not {reference!r}')
    last = name.rsplit('/', 1)[-1]
    repository = name.rsplit(':', 1)[0] if ':' in last else name
    return f'{repository}:pin-{value[:12]}'


def docker(args, check=True):
    return subprocess.run(['docker', *args], check=check, capture_output=True, text=True, timeout=600)


def compose_images(env_file, compose_files, run=docker):
    args = ['compose', '--env-file', env_file]
    for compose_file in compose_files:
        args += ['-f', compose_file]
    output = run([*args, 'config', '--images', *SERVICES]).stdout
    references = sorted({line.strip() for line in output.splitlines() if line.strip()})
    if not references:
        raise ValueError('Compose names no image for the OpenWA services')
    for reference in references:
        pin_tag(reference)
    return references


def missing(references, run=docker):
    return [reference for reference in references
            if run(['image', 'inspect', '--format', '{{.Id}}', reference], check=False).returncode != 0]


def checksum_path(archive):
    return archive.with_name(archive.name + '.sha256')


def sha256_of(path):
    digest = hashlib.sha256()
    with open(path, 'rb') as stream:
        for block in iter(lambda: stream.read(1 << 20), b''):
            digest.update(block)
    return digest.hexdigest()


def verify_archive(archive, owner_uid=0):
    """The archive is loaded as root, so only an unaltered root-only file is."""
    if not archive.is_absolute():
        raise ValueError('The image archive path must be absolute')
    sidecar = checksum_path(archive)
    for path in (archive.parent, archive, sidecar):
        if path.is_symlink():
            raise ValueError(f'{path} must not be a symbolic link')
        info = path.stat()
        if info.st_uid != owner_uid or info.st_mode & 0o022:
            raise ValueError(f'{path} must belong to root and be writable by root only')
    recorded = sidecar.read_text(encoding='ascii').strip()
    if recorded != sha256_of(archive):
        raise ValueError(f'{archive} does not match its recorded checksum')


def ensure(references, archive, run=docker, owner_uid=0):
    absent = missing(references, run)
    if not absent:
        return []
    verify_archive(archive, owner_uid)
    run(['load', '--input', str(archive)])
    still = missing(absent, run)
    if still:
        raise ValueError('The image archive does not hold ' + ', '.join(still))
    return absent


def save(references, archive, run=docker):
    absent = missing(references, run)
    if absent:
        raise ValueError('Docker lacks ' + ', '.join(absent) + '; load it before saving the archive')
    tags = []
    for reference in references:
        tag = pin_tag(reference)
        run(['tag', reference, tag])
        tags.append(tag)
    archive.parent.mkdir(mode=0o700, parents=True, exist_ok=True)
    os.chmod(archive.parent, 0o700)
    handle, temporary = tempfile.mkstemp(dir=archive.parent, prefix='.openwa-images-', suffix='.tar')
    os.close(handle)
    temporary = pathlib.Path(temporary)
    temporary_sum = checksum_path(temporary)
    try:
        run(['save', '--output', str(temporary), *tags])
        temporary_sum.write_text(sha256_of(temporary) + '\n', encoding='ascii')
        for path in (temporary, temporary_sum):
            os.chmod(path, 0o600)
        os.replace(temporary, archive)
        os.replace(temporary_sum, checksum_path(archive))
    finally:
        for path in (temporary, temporary_sum):
            if path.exists():
                path.unlink()
    return tags


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument('action', choices=('ensure', 'missing', 'save'))
    parser.add_argument('--env-file', required=True)
    parser.add_argument('--compose', action='append', required=True)
    parser.add_argument('--archive', required=True)
    args = parser.parse_args()
    archive = pathlib.Path(args.archive)
    try:
        references = compose_images(args.env_file, args.compose)
        if args.action == 'missing':
            for reference in missing(references):
                print(reference)
            return 0
        if args.action == 'save':
            for tag in save(references, archive):
                print(f'SAVED: {tag}')
            print(f'PASS: {archive} holds every OpenWA image')
            return 0
        restored = ensure(references, archive)
    except (OSError, ValueError, subprocess.SubprocessError) as error:
        detail = (getattr(error, 'stderr', None) or '').strip()
        print(f'FAIL: {error}' + (f' ({detail})' if detail else ''), file=sys.stderr)
        return 1
    for reference in restored:
        print(f'RESTORED: {reference} from {archive}')
    print('PASS: every pinned OpenWA image is in Docker')
    return 0


if __name__ == '__main__':
    sys.exit(main())
