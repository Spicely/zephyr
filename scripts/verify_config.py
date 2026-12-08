#!/usr/bin/env python3
"""Verify environment JSON BASE_URL before building release packages."""

from __future__ import annotations

import argparse
import ipaddress
import json
import os
import re
import sys
from pathlib import Path
from urllib.parse import urlparse

DEV_HOST_RE = re.compile(r"(^|[.-])(dev|test|staging|stage|uat|local|sandbox)([.-]|$)", re.IGNORECASE)
PLACEHOLDER_DOMAINS = {"example.com", "example.org", "example.net", "localhost", "localhost.localdomain"}


def _configure_stdio_utf8() -> None:
    for stream in (sys.stdout, sys.stderr):
        reconfigure = getattr(stream, "reconfigure", None)
        if callable(reconfigure):
            try:
                reconfigure(encoding="utf-8")
            except Exception:
                pass


def _is_private_or_loopback_ip(host: str) -> bool:
    try:
        ip = ipaddress.ip_address(host)
    except ValueError:
        return False
    return ip.is_private or ip.is_loopback or ip.is_link_local or ip.is_unspecified


def _is_placeholder_host(host: str) -> bool:
    lower = host.lower().rstrip(".")
    return any(lower == dom or lower.endswith(f".{dom}") for dom in PLACEHOLDER_DOMAINS)


def verify_base_url(
    config_path: Path,
    env_name: str,
    allow_example: bool = False,
    allow_hosts: set[str] | None = None,
) -> tuple[bool, str]:
    if not config_path.is_file():
        return False, f"配置文件不存在: {config_path}"

    try:
        data = json.loads(config_path.read_text(encoding="utf-8"))
    except Exception as exc:
        return False, f"配置文件 JSON 解析失败 ({config_path}): {exc}"

    if not isinstance(data, dict):
        return False, f"配置文件根节点必须为 JSON 对象: {config_path}"

    base_url = str(data.get("BASE_URL") or "").strip()
    if not base_url:
        return False, f"{config_path} 中的 BASE_URL 不能为空"

    parsed = urlparse(base_url)
    scheme = (parsed.scheme or "").lower()
    host = (parsed.hostname or "").strip().lower()
    if scheme not in {"http", "https"} or not host:
        return False, f"BASE_URL 必须为合法的 http/https 地址，当前值: {base_url!r}"

    if env_name.lower() != "prod":
        return True, f"非正式环境 ({env_name}) BASE_URL 校验通过: {base_url}"

    allowed = {h.strip().lower() for h in (allow_hosts or set()) if h.strip()}
    if host in allowed:
        return True, f"正式服 BASE_URL 在白名单中，校验通过: {base_url}"

    if _is_private_or_loopback_ip(host) or host == "localhost" or host.endswith(".local"):
        return False, f"正式服 BASE_URL 不能指向本机或内网地址: {base_url}"

    if _is_placeholder_host(host) and not allow_example:
        return False, (
            f"正式服 BASE_URL 仍为示例占位域名 ({base_url})，请先在 {config_path} 配置真实域名"
            "（或显式传入 --allow-example / VERIFY_ALLOW_HOSTS）"
        )

    if DEV_HOST_RE.search(host):
        return False, f"正式服 BASE_URL 疑似指向开发/测试域名: {base_url}"

    return True, f"正式服 BASE_URL 校验通过: {base_url}"


def main() -> int:
    _configure_stdio_utf8()
    parser = argparse.ArgumentParser(description="校验 config/<env>.json 中的 BASE_URL")
    parser.add_argument("--env", default="prod", help="构建环境名 (prod/test/dev)")
    parser.add_argument("--config", required=True, help="JSON 配置文件路径")
    parser.add_argument(
        "--allow-example",
        action="store_true",
        help="允许 prod 环境使用 example.com 等示例域名（仅用于脚手架自测）",
    )
    args = parser.parse_args()

    raw_allow = os.environ.get("VERIFY_ALLOW_HOSTS", "")
    allow_hosts = {item.strip() for item in raw_allow.split(",") if item.strip()}

    ok, msg = verify_base_url(
        config_path=Path(args.config),
        env_name=args.env,
        allow_example=args.allow_example,
        allow_hosts=allow_hosts,
    )
    if ok:
        print(f"✅ {msg}")
        return 0
    print(f"❌ {msg}", file=sys.stderr)
    return 1


if __name__ == "__main__":
    raise SystemExit(main())
