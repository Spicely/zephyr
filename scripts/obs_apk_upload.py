#!/usr/bin/env python3
"""Generic Huawei Cloud OBS APK uploader outputting download metadata JSON."""

from __future__ import annotations

import argparse
import csv
import json
import os
import re
import sys
from datetime import datetime
from pathlib import Path
from urllib.parse import quote
from uuid import uuid4

DEFAULT_PREFIX = "temp/client-apk"
DEFAULT_PROJECT = "zephyr"
MAX_FILE_SIZE_BYTES = 5 * 1024 ** 3


def _configure_stdio_utf8() -> None:
    for stream in (sys.stdout, sys.stderr):
        reconfigure = getattr(stream, "reconfigure", None)
        if callable(reconfigure):
            try:
                reconfigure(encoding="utf-8")
            except Exception:
                pass


def _is_placeholder(value: str) -> bool:
    stripped = value.strip()
    if not stripped:
        return True
    upper = stripped.upper()
    return (
        ("<" in stripped and ">" in stripped)
        or "YOUR_ACCESS_KEY" in upper
        or "YOUR_SECRET_KEY" in upper
        or "YOUR_BUCKET" in upper
        or "YOUR_OBS_" in upper
        or "YOUR_DOWNLOAD_" in upper
        or "REPLACE_ME" in upper
    )


def _parse_env_file(path: Path) -> dict[str, str]:
    values: dict[str, str] = {}
    if not path.is_file():
        return values
    for raw_line in path.read_text(encoding="utf-8-sig").splitlines():
        line = raw_line.strip()
        if not line or line.startswith("#") or "=" not in line:
            continue
        key, raw_val = line.split("=", 1)
        key = key.strip()
        val = raw_val.strip()
        if len(val) >= 2 and val[0] == val[-1] and val[0] in {"'", '"'}:
            val = val[1:-1]
        if key:
            values[key] = val
    return values


def _load_merged_config(script_dir: Path) -> dict[str, str]:
    config: dict[str, str] = {}
    for env_file in (
        Path.home() / ".huawei_obs" / "obs.env",
        script_dir / ".obs.env",
    ):
        config.update(_parse_env_file(env_file))
    for key, val in os.environ.items():
        if key.startswith(("OBS_", "HUAWEI_OBS_")) and val != "":
            config[key] = val
    return config


def _read_csv_credentials(csv_path: Path, expected_iam_user: str) -> tuple[str, str]:
    resolved = csv_path.expanduser().resolve()
    if not resolved.is_file():
        raise RuntimeError(f"未找到凭据 CSV 文件: {resolved}")
    with resolved.open(encoding="utf-8-sig", newline="") as stream:
        rows = list(csv.DictReader(stream))
    if not rows:
        raise RuntimeError(f"凭据 CSV 为空: {resolved}")
    if expected_iam_user:
        matched = [r for r in rows if (r.get("User Name") or "").strip() == expected_iam_user]
        if len(matched) != 1:
            raise RuntimeError(f"凭据 CSV 未匹配到指定 IAM 用户 {expected_iam_user}: {resolved}")
        row = matched[0]
    else:
        row = rows[0]
    ak = (row.get("Access Key Id") or "").strip()
    sk = (row.get("Secret Access Key") or "").strip()
    if _is_placeholder(ak) or _is_placeholder(sk):
        raise RuntimeError(f"凭据 CSV 中的 AK/SK 尚未填写或仍为占位符: {resolved}")
    return ak, sk


def _resolve_credentials(
    script_dir: Path,
    config: dict[str, str],
    cli_credentials: str | None,
    expected_iam_user: str,
) -> tuple[str, str, str]:
    if cli_credentials:
        csv_path = Path(cli_credentials)
        ak, sk = _read_csv_credentials(csv_path, expected_iam_user)
        return ak, sk, f"cli:{csv_path.expanduser()}"

    env_csv = config.get("OBS_CREDENTIALS_FILE", "").strip()
    if env_csv:
        csv_path = Path(env_csv)
        ak, sk = _read_csv_credentials(csv_path, expected_iam_user)
        return ak, sk, f"OBS_CREDENTIALS_FILE:{csv_path.expanduser()}"

    ak = (config.get("OBS_ACCESS_KEY_ID") or config.get("HUAWEI_OBS_ACCESS_KEY_ID") or "").strip()
    sk = (config.get("OBS_SECRET_ACCESS_KEY") or config.get("HUAWEI_OBS_SECRET_ACCESS_KEY") or "").strip()
    if ak or sk:
        if _is_placeholder(ak) or _is_placeholder(sk):
            raise RuntimeError("环境变量或 .obs.env 中的 AK/SK 尚未完整填写或仍为占位符")
        return ak, sk, "env/obs.env(AK+SK)"

    for candidate in (
        script_dir / "obs_credentials.csv",
        Path.home() / ".huawei_obs" / "credentials.csv",
        Path.home() / ".config" / "huawei_obs" / "credentials.csv",
    ):
        if candidate.is_file():
            ak, sk = _read_csv_credentials(candidate, expected_iam_user)
            return ak, sk, str(candidate)

    locations = "\n".join([
        f"  1) 复制 {script_dir / 'obs_config.example.env'} 为 {script_dir / '.obs.env'} 并填写 OBS 配置与 AK/SK",
        f"  2) 将 credentials.csv 放到 {script_dir / 'obs_credentials.csv'} 或 {Path.home() / '.huawei_obs' / 'credentials.csv'}",
        "  3) 或设置环境变量 OBS_CREDENTIALS_FILE / (OBS_ACCESS_KEY_ID + OBS_SECRET_ACCESS_KEY)",
    ])
    raise RuntimeError(f"未检测到华为云 OBS 密钥配置，请按以下任一方式完成配置:\n{locations}")


def _validate_target_config(endpoint: str, bucket: str, download_base_url: str, script_dir: Path) -> None:
    missing: list[str] = []
    if _is_placeholder(endpoint):
        missing.append("OBS_ENDPOINT")
    if _is_placeholder(bucket):
        missing.append("OBS_BUCKET")
    if _is_placeholder(download_base_url):
        missing.append("OBS_DOWNLOAD_BASE_URL")
    if missing:
        raise RuntimeError(
            f"缺少或未替换以下 OBS 目标配置: {', '.join(missing)}。"
            f"请复制 {script_dir / 'obs_config.example.env'} 为 {script_dir / '.obs.env'}（或设置同名环境变量）。"
        )


def _validate_inputs(project: str, prefix: str, file_arg: str | None) -> tuple[str, Path | None]:
    if not re.fullmatch(r"[A-Za-z0-9][A-Za-z0-9_-]{0,63}", project):
        raise ValueError("project 必须为 1 至 64 位字母、数字、下划线或横线，首位为字母或数字")

    normalized_prefix = prefix.strip().strip("/")
    if not normalized_prefix or "\\" in normalized_prefix:
        raise ValueError("prefix 不能为空且必须使用 '/' 分隔")

    if file_arg is None:
        return normalized_prefix, None

    file_path = Path(file_arg).expanduser().resolve(strict=True)
    if not file_path.is_file() or file_path.suffix.lower() != ".apk":
        raise ValueError("file 必须为有效的本地 .apk 文件")
    if file_path.stat().st_size <= 0:
        raise ValueError("file 不能为空文件")
    if file_path.stat().st_size >= MAX_FILE_SIZE_BYTES:
        raise ValueError("普通文件 PUT 上传要求文件大小必须小于 5 GB")
    return normalized_prefix, file_path


def _build_object_key(prefix: str, project: str, file_name: str) -> str:
    safe_name = Path(file_name).name
    return f"{prefix}/{project}/{datetime.now():%Y%m%d}/{uuid4().hex}/{safe_name}"


def _build_download_url(download_base_url: str, object_key: str) -> str:
    return f"{download_base_url.rstrip('/')}/{quote(object_key, safe='/')}"


def _upload_to_obs(
    ak: str,
    sk: str,
    endpoint: str,
    bucket: str,
    object_key: str,
    file_path: Path,
) -> None:
    try:
        from obs import ObsClient, PutObjectHeader
    except ImportError as exc:
        raise RuntimeError(
            "未安装华为云官方 SDK (esdk-obs-python==3.26.6)，请执行: python -m pip install esdk-obs-python==3.26.6"
        ) from exc

    client = ObsClient(access_key_id=ak, secret_access_key=sk, server=endpoint)
    try:
        headers = PutObjectHeader()
        headers.contentType = "application/vnd.android.package-archive"
        response = client.putFile(bucket, object_key, str(file_path), headers=headers)
        if not 200 <= response.status < 300:
            raise RuntimeError(
                f"上传华为云 OBS 失败: HTTP {response.status}, "
                f"code={response.errorCode}, requestId={response.requestId}"
            )
    finally:
        client.close()


def main() -> int:
    _configure_stdio_utf8()
    script_dir = Path(__file__).resolve().parent
    config = _load_merged_config(script_dir)

    parser = argparse.ArgumentParser(description="上传本地 APK 至华为云 OBS 并输出公开下载地址 JSON")
    parser.add_argument("--file", help="本地 APK 文件路径")
    parser.add_argument(
        "--project",
        default=config.get("OBS_PROJECT") or DEFAULT_PROJECT,
        help="项目标识",
    )
    parser.add_argument("--credentials", help="可选：华为云 credentials.csv 路径")
    parser.add_argument("--endpoint", default=config.get("OBS_ENDPOINT", ""), help="华为云 OBS Endpoint")
    parser.add_argument("--bucket", default=config.get("OBS_BUCKET", ""), help="华为云 OBS 桶名")
    parser.add_argument("--prefix", default=config.get("OBS_PREFIX") or DEFAULT_PREFIX, help="上传对象前缀")
    parser.add_argument(
        "--download-base-url",
        default=config.get("OBS_DOWNLOAD_BASE_URL", ""),
        help="公开下载地址前缀",
    )
    parser.add_argument(
        "--iam-user",
        default=config.get("OBS_IAM_USER", ""),
        help="可选：校验 CSV 中对应的 IAM 用户名",
    )
    parser.add_argument(
        "--check-config",
        action="store_true",
        help="仅检查 SDK、OBS 目标配置与凭据是否就绪（不输出密钥、不执行上传）",
    )
    parser.add_argument(
        "--dry-run",
        action="store_true",
        help="校验文件与配置并预览生成的 objectKey 与 downloadUrl，不实际上传",
    )
    args = parser.parse_args()

    if not args.check_config and not args.file:
        parser.error("除 --check-config 外必须指定 --file")

    try:
        _validate_target_config(args.endpoint, args.bucket, args.download_base_url, script_dir)
        prefix, file_path = _validate_inputs(args.project, args.prefix, args.file)
        ak, sk, cred_source = _resolve_credentials(script_dir, config, args.credentials, args.iam_user.strip())
    except Exception as exc:
        print(f"❌ {exc}", file=sys.stderr)
        return 1

    if args.check_config:
        try:
            import obs  # noqa: F401
            sdk_installed = True
        except ImportError:
            sdk_installed = False

        print(json.dumps({
            "status": "ok" if sdk_installed else "missing_sdk",
            "sdkInstalled": sdk_installed,
            "credentialConfigured": True,
            "credentialSource": cred_source,
            "endpoint": args.endpoint,
            "bucket": args.bucket,
            "prefix": prefix,
            "project": args.project,
            "downloadBaseUrl": args.download_base_url,
        }, ensure_ascii=False))
        return 0 if sdk_installed else 2

    assert file_path is not None
    object_key = _build_object_key(prefix, args.project, file_path.name)
    download_url = _build_download_url(args.download_base_url, object_key)

    if not args.dry_run:
        try:
            _upload_to_obs(
                ak=ak,
                sk=sk,
                endpoint=args.endpoint,
                bucket=args.bucket,
                object_key=object_key,
                file_path=file_path,
            )
        except Exception as exc:
            print(f"❌ {exc}", file=sys.stderr)
            return 1

    print(json.dumps({
        "bucket": args.bucket,
        "objectKey": object_key,
        "downloadUrl": download_url,
        "endpoint": args.endpoint,
        "dryRun": args.dry_run,
    }, ensure_ascii=False))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
