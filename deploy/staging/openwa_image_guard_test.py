import importlib.util
import os
import pathlib
import subprocess
import tempfile
import unittest

HERE = pathlib.Path(__file__).parent
NODE = 'node@sha256:' + '16e22a550f38' + '0' * 52
OPENWA = 'aarast-staging-openwa@sha256:' + 'c343e92a5ad3' + '1' * 52
# The guard runs on the Linux host and trusts the archive only through POSIX
# owner and mode bits, which Windows does not have; CI runs these on Linux.
POSIX_ONLY = unittest.skipUnless(os.name == 'posix', 'POSIX owner and mode bits: run on Linux (CI)')


def load_guard():
    path = HERE / 'openwa_image_guard.py'
    spec = importlib.util.spec_from_file_location('openwa_image_guard', path)
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


class FakeDocker:
    """Docker as the guard sees it: images by reference, and an archive that
    `save` writes and `load` reads back under the pinned tags."""

    def __init__(self, guard, images, archive_holds=None):
        self.guard = guard
        self.images = set(images)
        self.archive_holds = archive_holds
        self.calls = []

    def __call__(self, args, check=True):
        self.calls.append(args)
        ok = subprocess.CompletedProcess(args, 0, stdout='', stderr='')
        if args[0] == 'compose':
            return subprocess.CompletedProcess(args, 0, stdout=f'{NODE}\n{OPENWA}\n{NODE}\n', stderr='')
        if args[:2] == ['image', 'inspect']:
            found = args[-1] in self.images
            if not found and check:
                raise subprocess.CalledProcessError(1, args)
            return subprocess.CompletedProcess(args, 0 if found else 1, stdout='', stderr='')
        if args[0] == 'tag':
            self.images.add(args[2])
            return ok
        if args[0] == 'save':
            output = pathlib.Path(args[args.index('--output') + 1])
            output.write_text('\n'.join(args[3:]), encoding='utf-8')
            return ok
        if args[0] == 'load':
            # A pinned tag in the reference's own repository makes the digest
            # reference resolve again (the behaviour pin_tag records).
            held = self.archive_holds
            if held is None:
                held = pathlib.Path(args[-1]).read_text(encoding='utf-8').splitlines()
            for reference in (NODE, OPENWA):
                if self.guard.pin_tag(reference) in held:
                    self.images.update({reference, self.guard.pin_tag(reference)})
            return ok
        raise AssertionError(f'unexpected docker call {args}')


class ImageGuardTests(unittest.TestCase):
    def setUp(self):
        self.guard = load_guard()
        self.folder = tempfile.TemporaryDirectory()
        self.addCleanup(self.folder.cleanup)
        self.archive = pathlib.Path(self.folder.name).resolve() / 'images' / 'openwa-images.tar'
        probe = pathlib.Path(self.folder.name) / 'probe'
        probe.write_text('', encoding='ascii')
        self.uid = probe.stat().st_uid

    def references(self, docker):
        return self.guard.compose_images('/etc/openwa.env', ['/a.yml', '/b.yml'], docker)

    def test_compose_is_the_one_list_and_each_image_is_named_once(self):
        docker = FakeDocker(self.guard, {NODE, OPENWA})
        self.assertEqual(self.references(docker), sorted([NODE, OPENWA]))
        self.assertEqual(docker.calls[0], ['compose', '--env-file', '/etc/openwa.env', '-f', '/a.yml', '-f', '/b.yml',
                                           'config', '--images', 'openwa', 'openwa-credential-rotator',
                                           'openwa-bootstrap'])

    def test_pin_tag_keeps_the_reference_repository(self):
        self.assertEqual(self.guard.pin_tag(NODE), 'node:pin-16e22a550f38')
        self.assertEqual(self.guard.pin_tag('registry:5000/team/openwa:v1@sha256:' + 'a' * 64),
                         'registry:5000/team/openwa:pin-aaaaaaaaaaaa')

    def test_an_unpinned_reference_is_refused(self):
        for reference in ('node:22', 'sha256:' + 'a' * 64, 'node@sha256:short', 'node@md5:' + 'a' * 64):
            with self.assertRaises(ValueError, msg=reference):
                self.guard.pin_tag(reference)

    def test_present_images_start_without_touching_the_archive(self):
        docker = FakeDocker(self.guard, {NODE, OPENWA})
        self.assertEqual(self.guard.ensure([NODE, OPENWA], self.archive, docker, self.uid), [])
        self.assertFalse(any(call[0] == 'load' for call in docker.calls))

    @POSIX_ONLY
    def test_save_then_a_pruned_host_loads_both_images_back(self):
        docker = FakeDocker(self.guard, {NODE, OPENWA})
        tags = self.guard.save([NODE, OPENWA], self.archive, docker)
        self.assertEqual(tags, ['node:pin-16e22a550f38', 'aarast-staging-openwa:pin-c343e92a5ad3'])
        self.assertTrue(self.guard.checksum_path(self.archive).is_file())
        self.assertEqual(self.archive.stat().st_mode & 0o777, 0o600)
        self.assertEqual(self.archive.parent.stat().st_mode & 0o777, 0o700)
        # iterdir() follows the filesystem's order, which differs between
        # machines (it passed on one and failed in CI): compare the names sorted.
        self.assertEqual(sorted(p.name for p in self.archive.parent.iterdir()),
                         ['openwa-images.tar', 'openwa-images.tar.sha256'])

        docker.images.clear()  # Dokploy's cleanup
        restored = self.guard.ensure([NODE, OPENWA], self.archive, docker, self.uid)
        self.assertEqual(restored, [NODE, OPENWA])
        self.assertEqual(self.guard.missing([NODE, OPENWA], docker), [])

    def test_save_refuses_while_docker_lacks_an_image(self):
        docker = FakeDocker(self.guard, {OPENWA})
        with self.assertRaisesRegex(ValueError, 'Docker lacks node@'):
            self.guard.save([NODE, OPENWA], self.archive, docker)
        self.assertFalse(self.archive.exists())

    @POSIX_ONLY
    def test_an_altered_archive_is_never_loaded(self):
        docker = FakeDocker(self.guard, {NODE, OPENWA})
        self.guard.save([NODE, OPENWA], self.archive, docker)
        with open(self.archive, 'a', encoding='utf-8') as stream:
            stream.write('\nextra')
        docker.images.clear()
        with self.assertRaisesRegex(ValueError, 'checksum'):
            self.guard.ensure([NODE, OPENWA], self.archive, docker, self.uid)
        self.assertFalse(any(call[0] == 'load' for call in docker.calls))

    def test_a_missing_archive_fails_the_start(self):
        docker = FakeDocker(self.guard, set())
        with self.assertRaises(OSError):
            self.guard.ensure([NODE, OPENWA], self.archive, docker, self.uid)

    @POSIX_ONLY
    def test_an_archive_of_another_owner_is_refused(self):
        docker = FakeDocker(self.guard, {NODE, OPENWA})
        self.guard.save([NODE, OPENWA], self.archive, docker)
        docker.images.clear()
        with self.assertRaisesRegex(ValueError, 'belong to root'):
            self.guard.ensure([NODE, OPENWA], self.archive, docker, self.uid + 1)

    @POSIX_ONLY
    def test_an_archive_without_an_image_names_it(self):
        docker = FakeDocker(self.guard, {NODE, OPENWA}, archive_holds=['node:pin-16e22a550f38'])
        self.guard.save([NODE, OPENWA], self.archive, docker)
        docker.images.clear()
        with self.assertRaisesRegex(ValueError, 'does not hold aarast-staging-openwa@'):
            self.guard.ensure([NODE, OPENWA], self.archive, docker, self.uid)

    def test_the_service_runs_the_image_guard_after_the_storage_guard_and_before_compose(self):
        unit = (HERE / 'aarast-openwa.service').read_text(encoding='utf-8').splitlines()
        starts = [line.split('=', 1)[0] + ' ' + line.split('=', 1)[1].split()[1]
                  for line in unit if line.startswith(('ExecStartPre=', 'ExecStart='))]
        self.assertEqual(starts, [
            'ExecStartPre /usr/local/lib/aarast/openwa_storage_check.py',
            'ExecStartPre /usr/local/lib/aarast/openwa_image_guard.py',
            'ExecStart compose',
        ])
        guard = next(line for line in unit if 'openwa_image_guard.py' in line)
        self.assertIn(' ensure ', guard)
        for variable in ('OPENWA_ENV_FILE', 'OPENWA_BASE_COMPOSE', 'OPENWA_ROUTE_COMPOSE', 'OPENWA_HOST_COMPOSE'):
            self.assertIn('${' + variable + '}', guard)
        self.assertIn('--archive /var/lib/aarast-openwa-images/openwa-images.tar', guard)


if __name__ == '__main__':
    unittest.main()
