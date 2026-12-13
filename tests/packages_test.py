from pathlib import Path
from tempfile import TemporaryDirectory
from unittest.mock import patch
from zipfile import ZipFile
import sys

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "updater"))
from packages import install_archive, restore, version

tag = next(line.split()[-1] for line in Path("Evergreen.toc").read_text().splitlines()
           if line.startswith("## Version:"))


def package(path, release, companion=False, missing=False):
    with ZipFile(path, "w") as z:
        z.writestr("Evergreen/Evergreen.toc", "## Version: "+release+"\nCore.lua\n")
        z.writestr("Evergreen/Core.lua", "-- core")
        z.writestr("Evergreen/Icon.tga", "icon")
        if companion:
            z.writestr("EvergreenUI/EvergreenUI.toc", "## Version: "+release+"\nEngine.lua\n")
            for name in ["Libs/LibActionButton-1.0.lua","Media/Philosopher-Bold.ttf","Media/OFL.txt"]:
                z.writestr("EvergreenUI/"+name, "data")
            if not missing:
                z.writestr("EvergreenUI/Engine.lua", "-- engine")
    return path


with TemporaryDirectory() as tmp:
    base = Path(tmp)
    addons = base / "Interface" / "AddOns"
    addons.mkdir(parents=True)
    core, ui = addons / "Evergreen", addons / "EvergreenUI"
    full = Path(sys.argv[1]) if len(sys.argv)>1 else package(base/"full.zip",tag,True)
    stable = package(base/"stable.zip","1.0.3")
    old = "2.0.0-dev.9"
    install_archive(package(base/"old.zip",old),core,old)
    install_archive(full,core,tag,True)
    assert version(core)==version(ui)==tag
    if len(sys.argv)>1:
        assert '"/egui"' in (ui/"Engine.lua").read_text()
        assert "Engine.lua" in (ui/"EvergreenUI.toc").read_text()
    assert restore(core)==old and not ui.exists()
    install_archive(full,core,tag,True)
    for bad in [package(base/"bad.zip",tag,True,True), package(base/"wrong.zip",old,True)]:
        try:
            install_archive(bad,core,tag,True)
        except ValueError:
            pass
        else:
            raise AssertionError("accepted invalid package")
    rename = Path.rename
    def fail_second(src,dst):
        if dst==ui and src.parent.parent==addons:
            raise PermissionError("simulated locked UI folder")
        return rename(src,dst)
    with patch.object(Path,"rename",fail_second):
        try:
            install_archive(full,core,tag,True)
        except PermissionError:
            pass
        else:
            raise AssertionError("expected simulated failure")
    assert version(core)==version(ui)==tag
    assert restore(core)==old and not ui.exists()
    install_archive(full,core,tag,True)
    install_archive(stable,core,"1.0.3")
    assert version(core)=="1.0.3" and not ui.exists()
    assert restore(core)==version(ui)==tag
    print("Upgrade, invalid package, failure recovery, stable switch and rollback passed")
