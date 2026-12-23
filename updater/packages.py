"""Validate and swap Evergreen addon folders on the same filesystem."""
from pathlib import Path
import re
import shutil
import tempfile
import zipfile


def version(p):
    toc = p / (p.name + ".toc")
    if p.name == "QuestieDB":
        candidates = sorted(p.glob("*Forever*.toc"))
        if candidates:
            toc = candidates[0]
    if toc.is_file():
        m = re.search(r"^## Version:\s*(.+)$", toc.read_text(encoding="utf-8-sig"), re.M)
        if m:
            return m.group(1).strip()
    return "not installed"


def order(v):
    """Sort key for a version, or None if it isn't one. 2.0.0-dev.9 < 2.0.0-dev.10 < 2.0.0."""
    m = re.fullmatch(r"v?(\d+(?:\.\d+)*)(?:-dev\.(\d+))?", v)
    if not m:
        return None
    numbers = [int(n) for n in m.group(1).split(".")]
    return numbers + [0] * (4 - len(numbers)), m.group(2) is None, int(m.group(2) or 0)


def needs_update(installed, latest):
    """True when latest is newer. A newer copy installed by hand is never replaced."""
    return order(installed) is None or order(installed) < order(latest)


def carry_over_settings(addons):
    """Copy settings saved under the addon's old name, Elostirion, to the Evergreen files.

    WoW keeps them outside the addon folder, one file for the account and one per
    character. Existing Evergreen files are never touched, and the old ones stay.
    """
    account = addons.parent.parent / "WTF" / "Account"
    copied = 0
    for pattern in ("*/SavedVariables/Elostirion.lua", "*/*/*/SavedVariables/Elostirion.lua"):
        for old in account.glob(pattern):
            new = old.with_name("Evergreen.lua")
            if new.exists():
                continue
            data = re.sub(rb"(?m)^Elostirion(DB|AbilityDB)(?=\s*=)", rb"Evergreen\1", old.read_bytes())
            part = old.with_name("Evergreen.lua.part")
            part.write_bytes(data)
            part.rename(new)
            copied += 1
    return copied


def validate(folder, tag):
    if version(folder) != tag:
        raise ValueError(folder.name + " package version mismatch")
    if folder.name == "QuestieDB":
        return
    toc = (folder / (folder.name + ".toc")).read_text(encoding="utf-8-sig")
    required = ["Icon.tga"] if folder.name == "Evergreen" else [
        "Engine.lua", "Libs/LibActionButton-1.0.lua", "Media/Philosopher-Bold.ttf", "Media/OFL.txt"]
    for line in toc.splitlines():
        name = line.strip().replace("\\", "/")
        if name and not name.startswith("#"):
            required.append(name)
    for name in required:
        if ":" in name or name.startswith("/") or ".." in name.split("/"):
            raise ValueError("Invalid manifest path")
        if not (folder/name).is_file() or not (folder/name).stat().st_size:
            raise ValueError(folder.name + " missing " + name)


def swap(addons, moves):
    # Keep displaced backups outside the download tempdir until every rename succeeds.
    work = Path(tempfile.mkdtemp(prefix="Evergreen-swap-", dir=addons.parent))
    undo = []
    try:
        for src, dst in moves:
            if dst is None:
                dst = work / str(len(undo))
            if dst.exists():
                raise FileExistsError(str(dst))
            src.rename(dst)
            undo.append((dst, src))
    except Exception:
        failures = []
        for src, dst in reversed(undo):
            try:
                if dst.exists():
                    raise FileExistsError(str(dst))
                src.rename(dst)
            except OSError:
                failures.append(str(src))
        if failures:
            raise RuntimeError("Could not restore all folders. Recovery paths: " + ", ".join(failures))
        work.rmdir()
        raise
    shutil.rmtree(work, ignore_errors=True)


MARK = ".evergreen-updater"


def install_archive(archive, dest, tag, development=False):
    addons = dest.parent
    quest = dest.name == "QuestieDB"
    names = [dest.name]
    if development and not quest:
        names.append("EvergreenUI")
    with tempfile.TemporaryDirectory(dir=addons) as tmp:
        stage = Path(tmp)
        with zipfile.ZipFile(archive) as z:
            for info in z.infolist():
                name = info.filename
                if (not name.startswith(tuple(n + "/" for n in names))
                        or ".." in name.split("/") or "\\" in name or ":" in name):
                    raise ValueError("Unexpected archive path")
            z.extractall(stage)
        for name in names:
            validate(stage/name, tag)
        ui = addons / "EvergreenUI"
        managed = (ui/MARK).is_file()
        if "EvergreenUI" in names:
            if ui.exists() and not managed:
                raise ValueError("EvergreenUI is installed separately. Move it outside AddOns before updating.")
            (stage/ui.name/MARK).write_text(tag)
        moves = []
        if not quest:
            legacy = addons / "Elostirion"
            if legacy.exists():
                kept = addons.parent / "Elostirion.pre-Evergreen"
                if kept.exists():
                    moves.append((kept, None))
                moves.append((legacy, kept))
                carry_over_settings(addons)
            elif not development:
                # A character not played since the rename may still have old settings.
                carry_over_settings(addons)
        targets = [dest] if quest else [dest, ui]
        for target in targets:
            backup = addons.parent / (target.name + ".previous")
            if target == ui and backup.exists() and not (backup/MARK).is_file():
                raise ValueError("Unmanaged EvergreenUI.previous folder exists. Move it before updating.")
            if backup.exists():
                moves.append((backup, None))
            if target.exists() and (target != ui or managed):
                moves.append((target, backup))
            if target.name in names:
                moves.append((stage/target.name, target))
        swap(addons, moves)


def restore(dest):
    addons = dest.parent
    backup = addons.parent / "Evergreen.previous"
    if not (backup/"Evergreen.toc").is_file():
        raise ValueError("No previous version available.")
    ui = addons / "EvergreenUI"
    prior = addons.parent / "EvergreenUI.previous"
    moves = []
    if dest.exists():
        moves.append((dest, None))
    moves.append((backup, dest))
    if (ui/MARK).is_file():
        moves.append((ui, None))
    if (prior/MARK).is_file():
        moves.append((prior, ui))
    swap(addons, moves)
    return version(dest)
