"""Installer integration tests; all mutations stay in disposable fixtures."""
import datetime
import os
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile
import unittest

BASH = sys.argv.pop(1)
KIT = Path(__file__).resolve().parent.parent
BASE_ENV = {key: value for key, value in os.environ.items() if not key.startswith("GIT_")}
GIT_ENV = dict(BASE_ENV, GIT_CONFIG_NOSYSTEM="1", GIT_CONFIG_GLOBAL=os.devnull)


class AssemblyTests(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory(prefix="teleos-test-")
        self.addCleanup(self.temp.cleanup)
        self.root = Path(self.temp.name)

    def directory(self, name="project"):
        path = self.root / name
        path.mkdir(parents=True)
        return path

    def git(self, target, *args, check=True):
        result = subprocess.run(
            ["git", "-C", str(target), "--no-optional-locks",
             "--no-literal-pathspecs" if args[0] == "check-ignore" else "--literal-pathspecs", *args],
            env=GIT_ENV, capture_output=True, text=True,
        )
        if check:
            self.assertEqual(result.returncode, 0, result.stderr)
        return result.stdout.strip()

    def repository(self, name="project", committed=False):
        target = self.directory(name)
        empty = self.root / "empty-template"
        empty.mkdir(exist_ok=True)
        self.git(target, "init", "-q", "-b", "main", "--template", str(empty))
        for key, value in {
            "user.name": "Fixture Owner", "user.email": "owner@example.invalid",
            "user.useConfigOnly": "true", "commit.gpgsign": "false",
            "core.hooksPath": str(target / ".git" / "fixture-hooks"),
        }.items():
            self.git(target, "config", key, value)
        if committed:
            (target / "existing.txt").write_text("baseline\n")
            self.git(target, "add", "existing.txt")
            self.git(target, "commit", "-qm", "Initial project")
        return target

    def assemble(self, target, *args, author="Fixture Owner", env=None, success=True, kit=KIT):
        command = [BASH, str(kit / "assemble.sh"), "--target", str(target)]
        if author is not None:
            command += ["--author", author]
        result = subprocess.run(command + list(args), env=env or BASE_ENV, capture_output=True, text=True, input="")
        if success:
            self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
        else:
            self.assertNotEqual(result.returncode, 0, result.stdout)
        return result

    def license_text(self, name="mit", holder="Fixture Owner"):
        source = (KIT / f"parts/4-agreements/license-{name}.txt").read_text()
        return source.replace("{{YEAR}}", str(datetime.datetime.now().year)).replace("{{COPYRIGHT_HOLDER}}", holder)

    def snapshot(self, target):
        result = {}
        for path in target.rglob("*"):
            relative = path.relative_to(target)
            if ".git" in relative.parts:
                continue
            if path.is_symlink():
                result[str(relative)] = ("link", os.readlink(path))
            elif path.is_file():
                result[str(relative)] = ("file", path.read_bytes())
            elif path.is_dir():
                result[str(relative)] = ("directory",)
        return result

    def test_all_part_combinations(self):
        for mask in range(1, 64):
            with self.subTest(mask=mask):
                target = self.directory(str(mask))
                parts = [str(n) for n in range(1, 7) if mask & (1 << (n - 1))]
                self.assemble(target, "--parts", ",".join(parts), "--stack", "python")
                self.assertIn("Fixture Owner", (target / "LICENSE").read_text())
                self.assertEqual((target / ".gitignore").read_text(), "/.scaffold/\n")
                self.assertFalse((target / ".git").exists())
                for part, path in [(2, "TODO.md"), (3, "docs/ARCHITECTURE.md"),
                                   (5, "docs/DECISIONS.md"), (6, "docs/FEEDBACK-LOG.md")]:
                    self.assertEqual((target / path).exists(), str(part) in parts)
                for name in ("ARCHITECTURE.md", "DECISIONS.md", "FEEDBACK-LOG.md"):
                    self.assertFalse((target / name).exists())
                self.assertEqual((target / "AGENTS.md").exists(), "4" in parts)
                self.assertEqual((target / "docs/STARTUP.md").exists(), "4" in parts)
                self.assertEqual((target / "docs/CHECK-GATE.md").exists(), "1" in parts)
                self.assertEqual(set(p.name for p in (target / ".scaffold").iterdir()), {"manifest"})
                if "4" in parts:
                    resident = (target / "AGENTS.md").read_text()
                    self.assertNotIn("{{POINTERS}}", resident)
                    self.assertIn("docs/STARTUP.md", resident)
                    if "1" in parts:
                        self.assertIn("docs/CHECK-GATE.md", resident)

    def test_gate_recipes_and_deferred_stack(self):
        for stack in (None, "python", "rust", "go", "typescript-node", "generic-make"):
            target = self.directory(stack or "deferred")
            args = ["--parts", "1,4"] + (["--stack", stack] if stack else [])
            self.assemble(target, *args)
            source = KIT / "parts/1-check-gate" / (f"stacks/{stack}.md" if stack else "deferred.md")
            self.assertEqual((target / "docs/CHECK-GATE.md").read_bytes(), source.read_bytes())
            if stack is None:
                self.assertIn("stack=unspecified", (target / ".scaffold/manifest").read_text())

    def test_license_rendering_and_identical_reruns(self):
        holder = 'A & B \\ "Research" $name'
        for license_id, filename in [("MIT", "mit"), ("Apache-2.0", "apache-2.0"), ("BSD-3-Clause", "bsd-3-clause")]:
            target = self.directory(license_id)
            self.assemble(target, "--parts", "4", "--license", license_id, author=holder)
            expected = self.license_text(filename, holder)
            self.assertEqual((target / "LICENSE").read_text(), expected)
            result = self.assemble(target, "--parts", "4", "--force", author=holder)
            self.assertNotIn("[y/N]", result.stderr)
            self.assertIn("keep   LICENSE (identical)", result.stdout)
            self.assertEqual((target / "LICENSE").read_text(), expected)
            before = self.snapshot(target)
            self.assemble(target, "--parts", "4", "--license", license_id, author=holder)
            self.assertEqual(self.snapshot(target), before)
            self.assemble(target, "--parts", "all", author=holder)
            self.assertTrue((target / "TODO.md").exists())
            self.assertEqual((target / "LICENSE").read_text(), expected)

    def test_existing_licenses_are_preserved_by_default(self):
        for name in ("LICENSE", "LICENSE.md", "LICENCE", "copying.txt", "LICENSE-MIT", "LICENSES"):
            target = self.directory("conflict-" + name)
            (target / name).write_text("Keep this license.\n")
            result = self.assemble(target, "--parts", "all")
            self.assertNotIn("[y/N]", result.stderr)
            self.assertEqual((target / name).read_text(), "Keep this license.\n")
            self.assertTrue((target / "TODO.md").exists())
            self.assertEqual((target / "LICENSE").exists(), name == "LICENSE")
            self.assertIn(f"skip   {name} (differs; --force to replace)", result.stdout)
        target = self.directory("dangling")
        (target / "LICENSE").symlink_to(target / "missing")
        self.assemble(target, "--parts", "4")
        self.assertTrue((target / "LICENSE").is_symlink())
        self.assertFalse((target / "missing").exists())

    def test_copied_files_share_comparison_rules(self):
        target = self.directory()
        self.assemble(target, "--parts", "all")
        files = ["LICENSE", "TODO.md", "docs/ARCHITECTURE.md", "docs/DECISIONS.md",
                 "docs/FEEDBACK-LOG.md", "docs/CHECK-GATE.md", "docs/OBSERVABILITY.md", "docs/STARTUP.md"]
        templates = {name: (target / name).read_bytes() for name in files}
        before = self.snapshot(target)
        for flags in ((), ("--force",)):
            result = self.assemble(target, "--parts", "all", *flags)
            for name in files:
                self.assertEqual(result.stdout.count(f"keep   {name} (identical)"), 1)
            self.assertEqual(self.snapshot(target), before)
        for name in files:
            (target / name).write_text(f"Project-specific {name}\n")
        before = self.snapshot(target)
        result = self.assemble(target, "--parts", "all", "--license", "MIT")
        for name in files:
            self.assertIn(f"skip   {name} (differs; --force to replace)", result.stdout)
        self.assertEqual(self.snapshot(target), before)
        result = self.assemble(target, "--parts", "all", "--force", "--dry-run")
        for name in files:
            self.assertIn(f"would write {name}", result.stdout)
        self.assertEqual(self.snapshot(target), before)
        result = self.assemble(target, "--parts", "all", "--force")
        self.assertNotIn("[y/N]", result.stderr)
        for name in files:
            self.assertIn(f"write  {name}", result.stdout)
            self.assertEqual((target / name).read_bytes(), templates[name])

    def test_changed_attribution_requires_force(self):
        for change in ("holder", "year"):
            target = self.directory(change)
            self.assemble(target, "--parts", "4")
            license_path = target / "LICENSE"
            original = license_path.read_text()
            if change == "holder":
                license_path.write_text(original.replace("Fixture Owner", "Original Owner"))
            else:
                license_path.write_text(original.replace(str(datetime.datetime.now().year), "2000", 1))
            before = self.snapshot(target)
            result = self.assemble(target, "--parts", "4", "--license", "MIT")
            self.assertIn("skip   LICENSE (differs; --force to replace)", result.stdout)
            self.assertEqual(self.snapshot(target), before)
            self.assemble(target, "--parts", "4", "--force")
            self.assertEqual(license_path.read_text(), original)

    def test_legacy_license_pointer_uses_existing_licensing(self):
        for names in (("COPYING.txt",), ("LICENSE", "LICENSE-BSD")):
            target = self.directory(str(len(list(self.root.iterdir()))))
            for name in names:
                (target / name).write_text("Existing license\n")
            (target / "AGENTS.md").write_text("Read `.scaffold/licensing.md`.\n")
            self.assemble(target, "--parts", "4")
            reference = names[0] if len(names) == 1 else "docs/STARTUP.md"
            resident = (target / "AGENTS.md").read_text()
            self.assertIn(f"Read `{reference}`.", resident)
            self.assertIn("### Working agreements", resident)
            self.assertIn("Local implementation, checks and commits are authorized", resident)
            if "LICENSE" not in names:
                self.assertFalse((target / "LICENSE").exists())

    def test_license_replacement_dry_run_and_git_commit(self):
        target = self.repository(committed=True)
        (target / "LICENCE").write_text("Original license\n")
        self.git(target, "add", "LICENCE")
        self.git(target, "commit", "-qm", "Existing license")
        result = self.assemble(target, "--parts", "all", "--license", "BSD-3-Clause")
        self.assertIn("skip   LICENCE (differs; --force to replace)", result.stdout)
        self.assertEqual((target / "LICENCE").read_text(), "Original license\n")
        self.assertIn("license=BSD-3-Clause", (target / ".scaffold/manifest").read_text())
        before = self.snapshot(target)
        head = self.git(target, "rev-parse", "HEAD")
        index = (target / ".git/index").read_bytes()
        result = self.assemble(target, "--parts", "all", "--force", "--dry-run")
        self.assertIn("would write LICENCE", result.stdout)
        self.assertNotIn("[y/N]", result.stderr)
        self.assertEqual(self.snapshot(target), before)
        self.assertEqual(self.git(target, "rev-parse", "HEAD"), head)
        self.assertEqual((target / ".git/index").read_bytes(), index)
        self.assemble(target, "--parts", "all", "--force")
        self.assertEqual(self.git(target, "show", "HEAD:LICENCE"), self.license_text("bsd-3-clause").strip())
        self.assertIn("License template: BSD-3-Clause", self.git(target, "log", "-1", "--format=%B"))
        self.assertEqual(self.git(target, "diff-tree", "--no-commit-id", "--name-only", "-r", "HEAD"), "LICENCE")
        self.assertFalse((target / "LICENSE").exists())
        head = self.git(target, "rev-parse", "HEAD")
        result = self.assemble(target, "--parts", "all", "--force")
        self.assertNotIn("[y/N]", result.stderr)
        self.assertIn("no tracked changes to commit", result.stdout)
        self.assertEqual(self.git(target, "rev-parse", "HEAD"), head)

    def test_unsafe_license_replacement_is_rejected(self):
        for kind in ("multiple", "directory", "symlink", "dangling"):
            target = self.directory(kind)
            if kind == "multiple":
                (target / "LICENSE").write_text("One\n")
                (target / "LICENSE-MIT").write_text("Two\n")
            elif kind == "directory":
                (target / "LICENSES").mkdir()
                (target / "LICENSES/custom.txt").write_text("Custom\n")
            else:
                outside = self.root / (kind + "-outside")
                if kind == "symlink":
                    outside.write_text("Outside license\n")
                (target / "LICENSE").symlink_to(outside)
            before = self.snapshot(target)
            for flags in (("--force",), ("--license", "MIT", "--force")):
                result = self.assemble(target, "--parts", "all", *flags, success=False)
                self.assertNotIn("[y/N]", result.stderr)
                self.assertEqual(self.snapshot(target), before)
            self.assemble(target, "--parts", "all", "--license", "MIT")
            for path, contents in before.items():
                self.assertEqual(self.snapshot(target)[path], contents)
            if kind == "symlink":
                self.assertEqual(outside.read_text(), "Outside license\n")

    def test_kept_and_skipped_files_are_excluded_from_commit_checks(self):
        templates = {"LICENSE": self.license_text(),
                     "docs/STARTUP.md": (KIT / "parts/4-agreements/startup.md").read_text()}
        for name, template in templates.items():
            for state in ("untracked", "dirty", "identical"):
                with self.subTest(name=name, state=state):
                    target = self.repository(name.replace("/", "-") + state, committed=True)
                    path = target / name
                    path.parent.mkdir(exist_ok=True)
                    path.write_text(template if state == "identical" else "Existing content\n")
                    if state == "dirty":
                        self.git(target, "add", name)
                        self.git(target, "commit", "-qm", "Existing content")
                        path.write_text("Staged content\n")
                        self.git(target, "add", name)
                        path.write_text("Unstaged content\n")
                    before = path.read_bytes()
                    index = self.git(target, "ls-files", "--stage", name)
                    flags = ["--force"] if state == "identical" else []
                    self.assemble(target, "--parts", "4", *flags)
                    self.assertEqual(path.read_bytes(), before)
                    self.assertEqual(self.git(target, "ls-files", "--stage", name), index)
                    changed = self.git(target, "diff-tree", "--no-commit-id", "--name-only", "-r", "HEAD").splitlines()
                    self.assertNotIn(name, changed)
                    if state != "identical":
                        before = self.snapshot(target)
                        head = self.git(target, "rev-parse", "HEAD")
                        index_bytes = (target / ".git/index").read_bytes()
                        result = self.assemble(target, "--parts", "4", "--force", success=False)
                        self.assertIn(f"pending user changes at {name}", result.stderr)
                        self.assertEqual(self.snapshot(target), before)
                        self.assertEqual(self.git(target, "rev-parse", "HEAD"), head)
                        self.assertEqual((target / ".git/index").read_bytes(), index_bytes)
                        self.assemble(target, "--parts", "4", "--force", "--no-commit")
                        self.assertEqual(path.read_text(), template)
                        self.assertEqual((target / ".git/index").read_bytes(), index_bytes)

    def test_repeat_install_and_additional_parts(self):
        target = self.repository(committed=True)
        self.assemble(target, "--parts", "4")
        head = self.git(target, "rev-parse", "HEAD")
        (target / "existing.txt").write_text("Staged user work\n")
        self.git(target, "add", "existing.txt")
        index = (target / ".git/index").read_bytes()
        # Exercise both metadata-only changes and completely empty write lists.
        for _ in range(2):
            result = self.assemble(target, "--parts", "4")
            self.assertIn("no tracked changes to commit", result.stdout)
            self.assertEqual(self.git(target, "rev-parse", "HEAD"), head)
            self.assertEqual((target / ".git/index").read_bytes(), index)
        self.assemble(target, "--parts", "2,4")
        self.assertTrue((target / "TODO.md").exists())
        self.assertEqual(self.git(target, "show", "HEAD:existing.txt"), "baseline")
        self.assertEqual(self.git(target, "rev-parse", "HEAD^"), head)
        message = self.git(target, "log", "-1", "--format=%B")
        self.assertTrue(message.startswith("Assemble Teleos parts 2,4\n"))
        self.assertIn("Parts: blocked-work agreements", message)
        self.assertNotIn("Stack template:", message)

    def test_commit_message_matches_dry_run_and_selected_options(self):
        target = self.repository(committed=True)
        holder = 'Team & Co. \\ "Research" $name  '
        resident = "instructions/AGENTS[1].md  "
        options = ["--parts", "1, 2,\n4", "--stack", "python", "--resident", resident,
                   "--license", "Apache-2.0", "--force"]
        expected = (
            "Assemble Teleos parts 1,2,4\n\nSelected options:\n"
            "Parts: check-gate blocked-work agreements\n"
            "Stack template: python\n"
            f"Resident file: {resident}\n"
            "License template: Apache-2.0\n"
            f"Copyright holder: {holder}\n"
            "Overwrite differing files: yes"
        )
        before = self.snapshot(target)
        head = self.git(target, "rev-parse", "HEAD")
        index = (target / ".git/index").read_bytes()
        preview = self.assemble(target, *options, "--dry-run", author=holder)
        self.assertIn(expected, preview.stdout)
        self.assertEqual(self.snapshot(target), before)
        self.assertEqual(self.git(target, "rev-parse", "HEAD"), head)
        self.assertEqual((target / ".git/index").read_bytes(), index)
        self.assemble(target, *options, author=holder)
        self.assertEqual(self.git(target, "log", "-1", "--format=%B"), expected)
        self.assertTrue((target / resident).is_file())
        self.assertIn("parts=1,2,4", (target / ".scaffold/manifest").read_text())
        preview = self.assemble(target, *options, "--dry-run", author=holder)
        self.assertNotIn("would commit", preview.stdout)

    def test_default_commit_and_unrelated_index(self):
        target = self.repository(committed=True)
        base = self.git(target, "rev-parse", "HEAD")
        (target / "existing.txt").write_text("staged edit\n")
        self.git(target, "add", "existing.txt")
        (target / "existing.txt").write_text("unstaged edit\n")
        (target / "notes.txt").write_text("Unrelated notes\n")
        index_before = self.git(target, "ls-files", "--stage", "existing.txt")
        self.assemble(target, "--parts", "all", author=None)
        message = self.git(target, "log", "-1", "--format=%B")
        self.assertTrue(message.startswith("Assemble Teleos parts 1,2,3,4,5,6\n"))
        self.assertIn("Parts: check-gate blocked-work contracts agreements decisions feedback-channel", message)
        for option in ("Stack template: deferred", "Resident file: AGENTS.md", "License template: MIT",
                       "Copyright holder: Fixture Owner", "Overwrite differing files: no"):
            self.assertIn(option, message)
        self.assertEqual(self.git(target, "rev-parse", "HEAD^"), base)
        self.assertEqual(self.git(target, "show", "HEAD:existing.txt"), "baseline")
        self.assertEqual(self.git(target, "ls-files", "--stage", "existing.txt"), index_before)
        self.assertEqual((target / "existing.txt").read_text(), "unstaged edit\n")
        self.assertNotIn("notes.txt", self.git(target, "ls-tree", "-r", "--name-only", "HEAD"))
        self.assertEqual(self.git(target, "ls-files", ".scaffold"), "")
        self.assertEqual(self.git(target, "check-ignore", ".scaffold/manifest"), ".scaffold/manifest")
        self.assertIn("Fixture Owner", (target / "LICENSE").read_text())
        clone = self.root / "clone"
        subprocess.run(["git", "clone", "-q", "--no-local", str(target), str(clone)], env=GIT_ENV, check=True)
        self.assertFalse((clone / ".scaffold").exists())
        for path in ("docs/STARTUP.md", "docs/CHECK-GATE.md", "docs/ARCHITECTURE.md", "docs/DECISIONS.md", "docs/FEEDBACK-LOG.md", "LICENSE", ".gitignore"):
            self.assertTrue((clone / path).is_file(), path)

    def test_unborn_and_no_commit(self):
        target = self.repository("unborn")
        (target / "pending.txt").write_text("Pending user work\n")
        self.git(target, "add", "pending.txt")
        pending = self.git(target, "ls-files", "--stage", "pending.txt")
        self.assemble(target, "--parts", "4")
        self.assertEqual(self.git(target, "rev-list", "--count", "HEAD"), "1")
        self.assertEqual(self.git(target, "ls-files", "--stage", "pending.txt"), pending)
        self.assertNotIn("pending.txt", self.git(target, "ls-tree", "--name-only", "HEAD"))
        target = self.repository("opt-out", committed=True)
        head = self.git(target, "rev-parse", "HEAD")
        index = self.git(target, "ls-files", "--stage")
        self.assemble(target, "--parts", "all", "--no-commit")
        self.assertEqual(self.git(target, "rev-parse", "HEAD"), head)
        self.assertEqual(self.git(target, "ls-files", "--stage"), index)
        self.assertTrue((target / "LICENSE").exists())

    def test_dirty_owned_files_and_tracked_helpers_rejected(self):
        for name in (".gitignore", "AGENTS.md", "docs/ARCHITECTURE.md"):
            target = self.repository(name.replace("/", "-"), committed=True)
            path = target / name
            path.parent.mkdir(exist_ok=True)
            path.write_text("Pending project content\n")
            before = self.snapshot(target)
            self.assemble(target, "--parts", "all", "--force", success=False)
            self.assertEqual(self.snapshot(target), before)
        target = self.repository("tracked-helper", committed=True)
        (target / ".scaffold").mkdir()
        (target / ".scaffold/old").write_text("tracked\n")
        self.git(target, "add", ".scaffold/old")
        before = self.snapshot(target)
        self.assemble(target, "--parts", "4", success=False)
        self.assertEqual(self.snapshot(target), before)

    def test_ignore_and_literal_resident(self):
        target = self.repository(committed=True)
        (target / ".gitignore").write_text("/.scaffold/\n!/.scaffold/")
        self.git(target, "add", ".gitignore")
        self.git(target, "commit", "-qm", "Existing ignore policy")
        (target / "AGENTS1.md").write_text("Unrelated\n")
        self.assemble(target, "--parts", "4", "--resident", "AGENTS[1].md")
        files = self.git(target, "ls-tree", "-r", "--name-only", "HEAD").splitlines()
        self.assertIn("AGENTS[1].md", files)
        self.assertNotIn("AGENTS1.md", files)
        self.assertEqual(self.git(target, "check-ignore", ".scaffold/manifest"), ".scaffold/manifest")
        self.assertTrue((target / ".gitignore").read_text().startswith("/.scaffold/\n!/.scaffold/\n"))

    def test_root_document_migration(self):
        target = self.repository(committed=True)
        for name in ("ARCHITECTURE.md", "DECISIONS.md", "FEEDBACK-LOG.md"):
            (target / name).write_text("Completed " + name + "\n")
        (target / "AGENTS.md").write_text("Read `.scaffold/startup.md` and `DECISIONS.md`.\n[Architecture](./ARCHITECTURE.md#layout) and [decisions](DECISIONS.md).\n\n### Working agreements\nKeep these rules.\n")
        self.git(target, "add", ".")
        self.git(target, "commit", "-qm", "Existing project instructions")
        self.assemble(target, "--parts", "all")
        for name in ("ARCHITECTURE.md", "DECISIONS.md", "FEEDBACK-LOG.md"):
            self.assertFalse((target / name).exists())
            self.assertEqual((target / "docs" / name).read_text(), "Completed " + name + "\n")
        resident = (target / "AGENTS.md").read_text()
        self.assertIn("docs/DECISIONS.md", resident)
        self.assertIn("Keep these rules.", resident)
        self.assertIn("[Architecture](docs/ARCHITECTURE.md#layout)", resident)
        self.assertIn("[decisions](docs/DECISIONS.md)", resident)
        self.assertNotIn(".scaffold/startup.md", resident)
        self.assertEqual(self.git(target, "status", "--porcelain"), "")

    def test_omitted_parts_keep_existing_references(self):
        target = self.directory()
        (target / "ARCHITECTURE.md").write_text("Existing architecture\n")
        (target / "AGENTS.md").write_text("Read `.scaffold/startup.md`, `ARCHITECTURE.md`, and `.scaffold/check-gate-python.md`.\n")
        self.assemble(target, "--parts", "4")
        resident = (target / "AGENTS.md").read_text()
        self.assertIn("`ARCHITECTURE.md`", resident)
        self.assertIn("`.scaffold/check-gate-python.md`", resident)
        self.assertFalse((target / "docs/ARCHITECTURE.md").exists())
        self.assertFalse((target / "docs/CHECK-GATE.md").exists())

    def test_ignored_output_rejected_before_writing(self):
        target = self.repository(committed=True)
        (target / ".gitignore").write_text("docs/\n")
        self.git(target, "add", ".gitignore")
        self.git(target, "commit", "-qm", "Existing ignore rule")
        before = self.snapshot(target)
        result = self.assemble(target, "--parts", "all", success=False)
        self.assertIn("ignored by Git", result.stderr)
        self.assertEqual(self.snapshot(target), before)

    def test_path_and_destination_conflicts(self):
        for name in ("../outside.md", ".git/config", ".GIT/config", ".gitignore", "docs", "docs/ARCHITECTURE.md",
                     "COPYING", "License.md", "LICENCE", "LICENSES/AGENTS.md"):
            target = self.directory("path-" + str(len(list(self.root.iterdir()))))
            self.assemble(target, "--parts", "all", "--resident", name, success=False)
            self.assertEqual(self.snapshot(target), {})
        target = self.directory("linked-docs")
        outside = self.directory("outside")
        (target / "docs").symlink_to(outside, target_is_directory=True)
        before = self.snapshot(target)
        self.assemble(target, "--parts", "all", success=False)
        self.assertEqual(self.snapshot(target), before)
        self.assertEqual(self.snapshot(outside), {})
        target = self.directory("duplicate-docs")
        (target / "docs").mkdir()
        (target / "DECISIONS.md").write_text("root")
        (target / "docs/DECISIONS.md").write_text("docs")
        before = self.snapshot(target)
        self.assemble(target, "--parts", "5", "--force", success=False)
        self.assertEqual(self.snapshot(target), before)

    def test_git_environment_ancestor_and_worktree(self):
        victim = self.repository("victim", committed=True)
        target = self.repository("target", committed=True)
        victim_head = self.git(victim, "rev-parse", "HEAD")
        injected = dict(BASE_ENV, GIT_DIR=str(victim / ".git"), GIT_WORK_TREE=str(victim),
                        GIT_INDEX_FILE=str(victim / ".git/index"), GIT_CONFIG_COUNT="1",
                        GIT_CONFIG_KEY_0="user.name", GIT_CONFIG_VALUE_0="Wrong Owner")
        self.assemble(target, "--parts", "4", author=None, env=injected)
        self.assertIn("Fixture Owner", (target / "LICENSE").read_text())
        self.assertEqual(self.git(victim, "rev-parse", "HEAD"), victim_head)
        self.assertEqual(self.git(victim, "status", "--porcelain"), "")
        child = victim / "child"
        child.mkdir()
        self.assemble(child, "--parts", "4")
        self.assertEqual(self.git(victim, "rev-parse", "HEAD"), victim_head)
        self.assertFalse((child / ".git").exists())
        worktree = self.root / "worktree"
        self.git(victim, "worktree", "add", "-qb", "fixture-work", str(worktree))
        self.assemble(worktree, "--parts", "4")
        self.assertEqual(self.git(victim, "rev-parse", "HEAD"), victim_head)
        self.assertEqual(self.git(worktree, "rev-list", "--count", "HEAD"), "2")

    def test_dry_run_and_failed_commit(self):
        target = self.repository(committed=True)
        before = self.snapshot(target)
        head = self.git(target, "rev-parse", "HEAD")
        (target / "existing.txt").touch()
        index_before = (target / ".git/index").read_bytes()
        result = self.assemble(target, "--parts", "all", "--dry-run")
        self.assertIn("would commit", result.stdout)
        self.assertEqual(self.snapshot(target), before)
        self.assertEqual(self.git(target, "rev-parse", "HEAD"), head)
        self.assertEqual((target / ".git/index").read_bytes(), index_before)
        hooks = target / ".git/fixture-hooks"
        hooks.mkdir()
        hook = hooks / "pre-commit"
        hook.write_text("#!/bin/sh\nexit 1\n")
        hook.chmod(0o755)
        result = self.assemble(target, "--parts", "4", success=False)
        self.assertIn("commit failed", result.stderr)
        self.assertTrue((target / "LICENSE").exists())
        self.assertEqual(self.git(target, "rev-parse", "HEAD"), head)

    def test_validation_and_offline_assembly(self):
        for value in ("license: Apache-2.0\n", "license=MIT\nlicense=MIT\n", "license=$(touch sentinel)\n"):
            target = self.directory("manifest-" + str(len(list(self.root.iterdir()))))
            (target / ".scaffold").mkdir()
            (target / ".scaffold/manifest").write_text(value)
            before = self.snapshot(target)
            self.assemble(target, "--parts", "all", success=False)
            self.assertEqual(self.snapshot(target), before)
        commands = self.directory("bin")
        for name in ("dirname", "tr", "awk", "date", "mktemp", "rm", "mkdir", "cp", "cmp", "grep", "cat"):
            (commands / name).symlink_to(shutil.which(name))
        offline_env = dict(BASE_ENV, PATH=str(commands))
        kit = self.directory("plain kit")
        shutil.copy2(KIT / "assemble.sh", kit / "assemble.sh")
        shutil.copytree(KIT / "parts", kit / "parts")
        target = self.directory("offline")
        self.assemble(target, "--parts", "all", "--license", "Apache-2.0", env=offline_env, kit=kit)
        self.assertIn("kit_commit=unknown", (target / ".scaffold/manifest").read_text())
        target = self.directory("missing-author")
        self.assemble(target, "--parts", "4", author=None, env=offline_env, kit=kit, success=False)
        self.assertEqual(self.snapshot(target), {})
        (target / "LICENSE").write_text("Existing license\n")
        result = self.assemble(target, "--parts", "4", "--license", "MIT", author=None, env=offline_env, kit=kit)
        self.assertIn("skip   LICENSE (comparison needs --author or Git user.name)", result.stdout)
        before = self.snapshot(target)
        result = self.assemble(target, "--parts", "4", "--force", author=None, env=offline_env, kit=kit, success=False)
        self.assertIn("copyright holder is missing", result.stderr)
        self.assertEqual(self.snapshot(target), before)


if __name__ == "__main__":
    unittest.main(verbosity=2)
