#!/usr/bin/python3
import argparse
import re
import subprocess
from datetime import datetime, timedelta, timezone

BORG = "/usr/local/sbin/borg-lab"
NAME_FORMAT = "etc-%Y-%m-%dT%H-%M-%SZ"
NAME_PATTERN = re.compile(r"etc-[0-9]{4}(?:-[0-9]{2}){2}T[0-9]{2}(?:-[0-9]{2}){2}Z")


def month_number(date):
    return date.year * 12 + date.month - 1


def deletion_plan(names, now):
    current_month = month_number(now)
    grace_start = now - timedelta(minutes=45)
    daily_slots = set()
    monthly_slots = set()
    to_delete = []
    eligible = 0

    for name in sorted(names, reverse=True):
        if not NAME_PATTERN.fullmatch(name):
            continue
        created = datetime.strptime(name, NAME_FORMAT).replace(tzinfo=timezone.utc)
        if created > now:
            raise ValueError(f"Archive is in the future: {name}")
        eligible += 1
        age = current_month - month_number(created)
        if age <= 2:
            slot = created.date()
            keep = slot not in daily_slots
            daily_slots.add(slot)
        elif age <= 11:
            slot = month_number(created)
            keep = slot not in monthly_slots
            monthly_slots.add(slot)
        else:
            keep = False
        if not keep and created < grace_start:
            to_delete.append(name)

    if eligible == 0:
        raise ValueError("No matching etc archives, refusing retention")
    return eligible, to_delete


def main():
    parser = argparse.ArgumentParser(description="Calendar retention for Borg etc archives")
    parser.add_argument("--apply", action="store_true")
    args = parser.parse_args()
    names = subprocess.check_output([BORG, "list", "--short"], text=True).splitlines()
    eligible, to_delete = deletion_plan(names, datetime.now(timezone.utc))

    print(f"Retention: {eligible - len(to_delete)} kept, "
          f"{len(to_delete)} selected for deletion, apply={args.apply}", flush=True)
    for name in to_delete:
        print(f"Prune candidate: {name}", flush=True)
        if args.apply:
            subprocess.run([BORG, "delete", f"::{name}"], check=True)

    if args.apply and to_delete:
        subprocess.run([BORG, "compact"], check=True)


if __name__ == "__main__":
    main()