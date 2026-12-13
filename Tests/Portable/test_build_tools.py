import importlib.util
from pathlib import Path
import tempfile
import unittest
import zipfile

ROOT = Path(__file__).resolve().parents[2]
def module(name):
    spec = importlib.util.spec_from_file_location(name, ROOT / f"tools/{name}.py")
    loaded = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(loaded)
    return loaded

class BuildToolTests(unittest.TestCase):
    def test_source_archive_retains_app_runtime_and_hidden_workflows(self):
        packager = module("package_source")
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)/"source"
            for name in ["App/Runtime/Computer.swift", ".github/workflows/ios-build.yml", "Runtime/Frameworks/QEMU.framework/QEMU"]:
                path = root/name
                path.parent.mkdir(parents=True, exist_ok=True)
                path.write_text("fixture")
            destination = Path(directory)/"source.zip"
            packager.package(root, destination)
            with zipfile.ZipFile(destination) as archive:
                self.assertIn("Orbit/App/Runtime/Computer.swift", archive.namelist())
                self.assertIn("Orbit/.github/workflows/ios-build.yml", archive.namelist())
                self.assertFalse(any(name.startswith("Orbit/Runtime/") for name in archive.namelist()))

    def test_runtime_archive_traversal_is_rejected(self):
        stage = module("stage_runtime")
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            archive = root/"bad.zip"
            with zipfile.ZipFile(archive, "w") as file: file.writestr("../escape", "bad")
            with self.assertRaises(ValueError): stage.safe_extract(archive, root/"output")
            self.assertFalse((root.parent/"escape").exists())

    def test_model_download_rejects_unpinned_revision_before_network(self):
        downloader = module("download_model")
        with tempfile.TemporaryDirectory() as directory:
            with self.assertRaises(ValueError): downloader.download("mlx-community/model", "main", "apache-2.0", Path(directory)/"model", 100)

    def test_computer_profile_requires_real_artifacts(self):
        configure = module("configure_project")
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            (root/"project.yml").write_text((ROOT/"project.yml").read_text())
            with self.assertRaises(ValueError): configure.configure(root, "computer")

    def test_open_model_profile_adds_real_package(self):
        import yaml
        configure = module("configure_project")
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            (root/"project.yml").write_text((ROOT/"project.yml").read_text())
            destination = configure.configure(root, "open-model")
            project = yaml.safe_load(destination.read_text())
            self.assertEqual(project["packages"]["OrbitMLX"]["path"], "Integrations/MLX")
            self.assertTrue(any(item.get("package") == "OrbitCore" for item in project["targets"]["Orbit"]["dependencies"]))

if __name__ == "__main__": unittest.main()
