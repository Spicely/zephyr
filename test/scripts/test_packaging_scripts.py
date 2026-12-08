import json
import os
import re
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path
from urllib.parse import quote

REPO_ROOT = Path(__file__).resolve().parents[2]
SCRIPTS_DIR = REPO_ROOT / "scripts"
VERIFY_SCRIPT = SCRIPTS_DIR / "verify_config.py"
OBS_SCRIPT = SCRIPTS_DIR / "obs_apk_upload.py"
BUILD_SH = SCRIPTS_DIR / "build_and_notify_apk.sh"


def _clean_obs_env(extra: dict[str, str] | None = None) -> dict[str, str]:
    env = {
        k: v
        for k, v in os.environ.items()
        if not k.startswith(("OBS_", "HUAWEI_OBS_", "DINGTALK_", "VERIFY_"))
    }
    if extra:
        env.update(extra)
    return env


class VerifyConfigTests(unittest.TestCase):
    def _run_verify(
        self,
        payload: dict[str, str],
        env_name: str = "prod",
        extra_args: list[str] | None = None,
        extra_env: dict[str, str] | None = None,
    ) -> subprocess.CompletedProcess[str]:
        with tempfile.TemporaryDirectory() as tmp:
            cfg = Path(tmp) / f"{env_name}.json"
            cfg.write_text(json.dumps(payload), encoding="utf-8")
            cmd = [sys.executable, str(VERIFY_SCRIPT), "--env", env_name, "--config", str(cfg)]
            if extra_args:
                cmd.extend(extra_args)
            return subprocess.run(
                cmd,
                capture_output=True,
                text=True,
                env=_clean_obs_env(extra_env),
            )

    def test_accepts_valid_prod_url(self) -> None:
        res = self._run_verify({"APP_ENV": "prod", "BASE_URL": "https://api.myapp.cn"})
        self.assertEqual(res.returncode, 0, msg=res.stderr)

    def test_rejects_disallowed_prod_urls(self) -> None:
        bad_urls = [
            "https://api.example.com",
            "http://localhost:8080",
            "http://127.0.0.1:8086",
            "http://192.168.1.10:8080",
            "https://dev-api.myapp.cn",
            "https://test.myapp.cn",
            "ftp://api.myapp.cn",
            "",
        ]
        for url in bad_urls:
            with self.subTest(url=url):
                res = self._run_verify({"APP_ENV": "prod", "BASE_URL": url})
                self.assertNotEqual(res.returncode, 0, msg=f"Expected failure for prod URL: {url}")

    def test_allows_example_when_flag_or_env_set(self) -> None:
        res_flag = self._run_verify(
            {"APP_ENV": "prod", "BASE_URL": "https://api.example.com"},
            extra_args=["--allow-example"],
        )
        self.assertEqual(res_flag.returncode, 0, msg=res_flag.stderr)

        res_env = self._run_verify(
            {"APP_ENV": "prod", "BASE_URL": "https://api.example.com"},
            extra_env={"VERIFY_ALLOW_HOSTS": "api.example.com"},
        )
        self.assertEqual(res_env.returncode, 0, msg=res_env.stderr)

    def test_allows_dev_and_test_urls_for_non_prod(self) -> None:
        for env_name, url in [
            ("test", "https://test-api.example.com"),
            ("dev", "http://192.168.1.10:8080"),
        ]:
            with self.subTest(env=env_name, url=url):
                res = self._run_verify({"APP_ENV": env_name, "BASE_URL": url}, env_name=env_name)
                self.assertEqual(res.returncode, 0, msg=res.stderr)


class ObsUploadTests(unittest.TestCase):
    def test_fails_fast_when_required_obs_config_or_credentials_missing_or_placeholder(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            fake_home = Path(tmp) / "home"
            fake_home.mkdir()
            apk = Path(tmp) / "demo.apk"
            apk.write_bytes(b"PK\x03\x04dummy")

            # Completely missing config
            res_missing = subprocess.run(
                [sys.executable, str(OBS_SCRIPT), "--dry-run", "--file", str(apk), "--project", "demo"],
                capture_output=True,
                text=True,
                env=_clean_obs_env({"HOME": str(fake_home)}),
            )
            self.assertEqual(res_missing.returncode, 1)

            # Placeholder values
            res_placeholder = subprocess.run(
                [sys.executable, str(OBS_SCRIPT), "--dry-run", "--file", str(apk), "--project", "demo"],
                capture_output=True,
                text=True,
                env=_clean_obs_env({
                    "HOME": str(fake_home),
                    "OBS_ENDPOINT": "https://<YOUR_OBS_ENDPOINT>",
                    "OBS_BUCKET": "<YOUR_BUCKET>",
                    "OBS_DOWNLOAD_BASE_URL": "https://<YOUR_DOWNLOAD_DOMAIN>/",
                    "OBS_ACCESS_KEY_ID": "<YOUR_ACCESS_KEY_ID>",
                    "OBS_SECRET_ACCESS_KEY": "<YOUR_SECRET_ACCESS_KEY>",
                }),
            )
            self.assertEqual(res_placeholder.returncode, 1)

    def test_dry_run_object_key_and_quoted_download_url(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            fake_home = Path(tmp) / "home"
            fake_home.mkdir()
            apk_name = "acme_(1.0.0)_[com.acme.demo]_1_release.apk"
            apk = Path(tmp) / apk_name
            apk.write_bytes(b"PK\x03\x04dummy")

            res = subprocess.run(
                [
                    sys.executable,
                    str(OBS_SCRIPT),
                    "--dry-run",
                    "--file",
                    str(apk),
                    "--project",
                    "demo_app",
                ],
                capture_output=True,
                text=True,
                env=_clean_obs_env({
                    "HOME": str(fake_home),
                    "OBS_ENDPOINT": "https://obs.cn-north-1.myhuaweicloud.com",
                    "OBS_BUCKET": "demo-bucket",
                    "OBS_PREFIX": "temp/client-apk",
                    "OBS_DOWNLOAD_BASE_URL": "https://cdn.demo.example.net/",
                    "OBS_ACCESS_KEY_ID": "AK_TEST_123456",
                    "OBS_SECRET_ACCESS_KEY": "SK_TEST_654321",
                }),
            )
            self.assertEqual(res.returncode, 0, msg=res.stderr)
            data = json.loads(res.stdout)
            object_key = data["objectKey"]
            self.assertRegex(
                object_key,
                r"^temp/client-apk/demo_app/\d{8}/[0-9a-f]{32}/" + re.escape(apk_name) + r"$",
            )
            expected_url = f"https://cdn.demo.example.net/{quote(object_key, safe='/')}"
            self.assertEqual(data["downloadUrl"], expected_url)
            self.assertTrue(data["dryRun"])


class ScriptsSanitizationAndNotifyTests(unittest.TestCase):
    def test_no_hardcoded_secrets_or_legacy_project_literals(self) -> None:
        self.assertTrue(SCRIPTS_DIR.is_dir(), "scripts/ directory must exist")
        forbidden_patterns = [
            re.compile(r"access_token=[a-fA-F0-9]{16,}"),
            re.compile(r"\b1[3-9]\d{9}\b"),
            re.compile(r"\bimgeffect\b", re.IGNORECASE),
            re.compile(r"\bttcd\b", re.IGNORECASE),
            re.compile(r"ysrdersorders", re.IGNORECASE),
        ]
        files = [p for p in SCRIPTS_DIR.iterdir() if p.is_file() and not p.name.startswith(".")]
        self.assertGreaterEqual(len(files), 7)
        for file_path in files:
            content = file_path.read_text(encoding="utf-8")
            for pattern in forbidden_patterns:
                self.assertIsNone(
                    pattern.search(content),
                    msg=f"Forbidden pattern {pattern.pattern!r} found in {file_path.name}",
                )

    def test_build_sh_skips_dingtalk_cleanly_when_webhook_empty(self) -> None:
        # Syntax check
        syntax = subprocess.run(["bash", "-n", str(BUILD_SH)], capture_output=True, text=True)
        self.assertEqual(syntax.returncode, 0, msg=syntax.stderr)

        # Simulate --skip-build --dry-run-upload with empty DINGTALK_WEBHOOK_URL in an isolated temp copy
        with tempfile.TemporaryDirectory() as tmp:
            fake_home = Path(tmp) / "home"
            fake_home.mkdir()
            apk_dir = Path(tmp) / "build" / "app" / "outputs" / "apk" / "zephyr" / "release"
            apk_dir.mkdir(parents=True)
            apk = apk_dir / "zephyr_(1.0.0)_[com.example.zephyr]_1_release.apk"
            apk.write_bytes(b"PK\x03\x04dummy")
            (Path(tmp) / "pubspec.yaml").write_text("name: zephyr\nversion: 1.0.0+1\n", encoding="utf-8")
            cfg_dir = Path(tmp) / "config"
            cfg_dir.mkdir()
            (cfg_dir / "prod.json").write_text(
                json.dumps({
                    "APP_ENV": "prod",
                    "APP_NAME": "Zephyr",
                    "BASE_URL": "https://api.myapp.cn",
                    "CHANNEL_ANDROID": "CH01",
                    "APP_ID_ANDROID": "45",
                }),
                encoding="utf-8",
            )
            tmp_scripts = Path(tmp) / "scripts"
            tmp_scripts.mkdir()
            for item in SCRIPTS_DIR.iterdir():
                if item.is_file() and not item.name.startswith("."):
                    target = tmp_scripts / item.name
                    target.write_bytes(item.read_bytes())
                    if item.suffix in {".sh", ".py"}:
                        target.chmod(0o755)

            res = subprocess.run(
                [
                    "bash",
                    str(tmp_scripts / "build_and_notify_apk.sh"),
                    "--env",
                    "prod",
                    "--skip-build",
                    "--dry-run",
                ],
                capture_output=True,
                text=True,
                cwd=tmp,
                env=_clean_obs_env({
                    "HOME": str(fake_home),
                    "OBS_ENDPOINT": "https://obs.cn-north-1.myhuaweicloud.com",
                    "OBS_BUCKET": "demo-bucket",
                    "OBS_PREFIX": "temp/client-apk",
                    "OBS_DOWNLOAD_BASE_URL": "https://cdn.demo.example.net/",
                    "OBS_ACCESS_KEY_ID": "AK_TEST_123456",
                    "OBS_SECRET_ACCESS_KEY": "SK_TEST_654321",
                }),
            )
            self.assertEqual(res.returncode, 0, msg=f"STDOUT:\n{res.stdout}\nSTDERR:\n{res.stderr}")
            self.assertIn("https://cdn.demo.example.net/temp/client-apk/zephyr/", res.stdout)
            self.assertIn("跳过钉钉通知", res.stdout)

    def test_build_sh_venv_pip_failure_falls_back_to_user_install(self) -> None:
        sh_text = BUILD_SH.read_text(encoding="utf-8")
        self.assertIn(
            'if "$venv_python" -m pip install',
            sh_text,
            "venv pip install must be guarded in an if-condition under set -euo pipefail",
        )
        with tempfile.TemporaryDirectory() as tmp:
            fake_bin = Path(tmp) / "bin"
            fake_bin.mkdir()
            state_file = Path(tmp) / "user_installed"
            fake_py = fake_bin / "python3"
            fake_py.write_text(
                f"""#!/bin/bash
set -e
if [[ "$1" == "-c" && "$2" == "import obs" ]]; then
  [[ -f "{state_file}" ]] && exit 0 || exit 1
fi
if [[ "$1" == "-m" && "$2" == "venv" ]]; then
  mkdir -p "$3/bin"
  cat > "$3/bin/python" <<'INNER'
#!/bin/bash
exit 1
INNER
  chmod +x "$3/bin/python"
  exit 0
fi
if [[ "$1" == "-m" && "$2" == "pip" && "$3" == "install" && "$4" == "--user" ]]; then
  touch "{state_file}"
  exit 0
fi
if [[ "$1" == *"obs_apk_upload.py" ]]; then
  echo '{{"bucket":"b","prefix":"p","project":"zephyr","credentialSource":"env"}}'
  exit 0
fi
if [[ "$1" == "-" ]]; then
  echo "obs ready"
  exit 0
fi
exit 0
""",
                encoding="utf-8",
            )
            fake_py.chmod(0o755)
            tmp_scripts = Path(tmp) / "scripts"
            tmp_scripts.mkdir()
            for item in SCRIPTS_DIR.iterdir():
                if item.is_file() and not item.name.startswith("."):
                    target = tmp_scripts / item.name
                    target.write_bytes(item.read_bytes())
                    if item.suffix in {".sh", ".py"}:
                        target.chmod(0o755)

            env = _clean_obs_env({"PATH": f"{fake_bin}:{os.environ.get('PATH', '')}"})
            res = subprocess.run(
                ["bash", str(tmp_scripts / "build_and_notify_apk.sh"), "--check-obs"],
                capture_output=True,
                text=True,
                cwd=tmp,
                env=env,
            )
            self.assertEqual(res.returncode, 0, msg=f"STDOUT:\n{res.stdout}\nSTDERR:\n{res.stderr}")
            self.assertTrue(state_file.exists(), "Expected fallback to pip install --user")

    def test_build_ps1_guards_git_log_and_validates_dingtalk_errcode(self) -> None:
        ps1_text = (SCRIPTS_DIR / "build_and_notify_apk.ps1").read_text(encoding="utf-8")
        self.assertNotIn(
            'git log -n 3 --pretty=format:"- %s (%h - %an)" 2>$null',
            ps1_text,
            "Bare git log 2>$null under $ErrorActionPreference = 'Stop' crashes PowerShell 5.1",
        )
        self.assertIn("$Response.errcode", ps1_text)

    def test_gitignore_ignores_nested_pycache(self) -> None:
        res = subprocess.run(
            ["git", "check-ignore", "test/scripts/__pycache__/foo.pyc"],
            capture_output=True,
            text=True,
            cwd=REPO_ROOT,
        )
        self.assertEqual(res.returncode, 0, msg="test/scripts/__pycache__ should be gitignored")


if __name__ == "__main__":
    unittest.main()
