"""Provision a desk device in Supabase and print its secret token once.

Usage:
  uv run python tools/provision_device.py --id desk-01 [--name "Bàn hướng dẫn"] [--owner <user-uuid>]
"""

from __future__ import annotations

import argparse
import asyncio
import secrets

from vtrans.config import get_settings
from vtrans.repo.base import hash_token


async def run() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("--id", required=True, help="device id (e.g. desk-01)")
    ap.add_argument("--name", default="Desk recorder")
    ap.add_argument("--owner", default=None, help="Supabase auth.users UUID")
    ap.add_argument("--token", default=None, help="explicit token (default: random)")
    args = ap.parse_args()

    s = get_settings()
    if not (s.supabase_url and s.supabase_service_role_key):
        raise SystemExit("SUPABASE_URL and SUPABASE_SERVICE_ROLE_KEY must be set in .env")
    from supabase import acreate_client

    c = await acreate_client(s.supabase_url, s.supabase_service_role_key)
    token = args.token or ("vtd_" + secrets.token_urlsafe(24))
    row = {"id": args.id, "name": args.name, "token_hash": hash_token(token)}
    if args.owner:
        row["owner"] = args.owner
    await c.table("devices").upsert(row).execute()
    print(f"device_id : {args.id}")
    print(f"token     : {token}   (save into firmware / .env; only hash is stored in DB)")


if __name__ == "__main__":
    asyncio.run(run())
