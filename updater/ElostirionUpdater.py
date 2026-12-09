import json, os, re, shutil, tempfile, threading, urllib.request, zipfile
from pathlib import Path
import tkinter as tk
from tkinter import ttk, filedialog, messagebox

API = "https://api.github.com/repos/rmichaelcoon-mazer/Elostirion/releases/latest"
CONFIG = Path(os.environ.get("LOCALAPPDATA", str(Path.home()))) / "ElostirionUpdater"
CONFIG.mkdir(parents=True, exist_ok=True)
SETTINGS = CONFIG / "settings.json"
try:
    saved = json.loads(SETTINGS.read_text())
except Exception:
    saved = {}
root = tk.Tk()
root.title("Elostirion Updater")
root.geometry("650x440")
root.minsize(500, 340)
folder = tk.StringVar(value=saved.get("folder", ""))
status = tk.StringVar(value="Choose your WoW AddOns folder.")
installed = tk.StringVar(value="Installed: unknown")
available = tk.StringVar(value="Latest: unknown")
release = None
quest_release = None
quest_status = tk.StringVar(value="QuestieDB: unknown")
busy = False

def request(url):
    return urllib.request.urlopen(urllib.request.Request(url, headers={"User-Agent":"ElostirionUpdater","Accept":"application/vnd.github+json"}), timeout=40)

def target():
    p = Path(folder.get())
    if not folder.get() or p.name.lower() != "addons" or p.parent.name.lower() != "interface" or not p.is_dir():
        raise ValueError("Select the existing Interface/AddOns folder.")
    return p / "Elostirion"

def version(p):
    toc = p / (p.name + ".toc")
    if p.name == "QuestieDB":
        candidates = sorted(p.glob("*Forever*.toc"))
        if candidates: toc = candidates[0]
    if toc.is_file():
        m = re.search(r"^## Version:\s*(.+)$", toc.read_text(encoding="utf-8-sig"), re.M)
        if m: return m.group(1).strip()
    return "not installed"

def refresh():
    try: installed.set("Installed: " + version(target()))
    except Exception: installed.set("Installed: unknown")

def quest_version():
    return version(target().parent / "QuestieDB")

def choose():
    p = filedialog.askdirectory(title="Select Interface/AddOns")
    if p:
        folder.set(p)
        try:
            target()
            SETTINGS.write_text(json.dumps({"folder":p}))
            refresh()
        except Exception as e: messagebox.showerror("Folder", str(e))

def run(work, done):
    global busy
    if busy: return
    busy = True
    for b in buttons: b.configure(state="disabled")
    def finish(result, error):
        global busy
        busy = False
        for b in buttons: b.configure(state="normal")
        if error:
            status.set("Operation failed.")
            messagebox.showerror("Elostirion", error)
        else: done(result)
    def worker():
        try: result = work()
        except Exception as e: root.after(0, lambda msg=str(e): finish(None,msg))
        else: root.after(0, lambda: finish(result,None))
    threading.Thread(target=worker,daemon=True).start()

def check():
    status.set("Checking GitHub...")
    def work():
        with request(API) as response: elo = json.load(response)
        try:
            with request("https://api.github.com/repos/Questie/QuestieDB/releases/latest") as response: quest = json.load(response)
        except Exception: quest = None
        return elo, quest
    def done(data):
        global release, quest_release
        data, quest_release = data
        release = data
        try: quest_status.set("QuestieDB installed: "+quest_version()+" | Latest: "+(quest_release["tag_name"] if quest_release else "unavailable"))
        except Exception: quest_status.set("QuestieDB: select AddOns folder")
        available.set("Latest: " + data["tag_name"])
        notes.delete("1.0","end")
        notes.insert("1.0",data.get("body") or "")
        refresh()
        status.set("Ready. Close WoW before installing.")
    run(work,done)

def install(quest=False):
    try:
        dest = target()
        selected = quest_release if quest else release
        if not selected: raise ValueError("Check for updates first.")
        if quest: dest = dest.parent / "QuestieDB"
        asset = next(a for a in selected["assets"] if (re.fullmatch(r"QuestieDB-.*-Forever\.zip", a["name"]) if quest else a["name"] == "Elostirion-install.zip"))
        tag = selected["tag_name"].lstrip("v")
    except Exception as e:
        messagebox.showerror("Update",str(e)); return
    if not messagebox.askokcancel("Install","Close WoW before continuing. Install "+dest.name+" "+tag+"?"): return
    status.set("Downloading and validating...")
    def work():
        with tempfile.TemporaryDirectory(dir=dest.parent) as tmp:
            tmp = Path(tmp)
            archive = tmp / "addon.zip"
            with request(asset["browser_download_url"]) as src, archive.open("wb") as out:
                shutil.copyfileobj(src,out)
            with zipfile.ZipFile(archive) as z:
                for info in z.infolist():
                    name = info.filename
                    if not name.startswith(dest.name+"/") or ".." in name.split("/") or "\\" in name or ":" in name:
                        raise ValueError("Unexpected archive path")
                z.extractall(tmp)
            staged = tmp / dest.name
            if version(staged) != tag: raise ValueError("Package version mismatch")
            required = [] if quest else ["Icon.tga"] + [
                line.strip() for line in (staged / "Elostirion.toc").read_text(encoding="utf-8-sig").splitlines()
                if line.strip().lower().endswith(".lua") and not line.lstrip().startswith("#")
            ]
            for name in required:
                if not (staged/name).is_file(): raise ValueError("Missing "+name)
            backup = dest.parent.parent / (dest.name+".previous")
            old = tmp / "old"
            if dest.exists(): dest.rename(old)
            try:
                staged.rename(dest)
                if old.exists():
                    if backup.exists(): shutil.rmtree(backup)
                    old.rename(backup)
            except Exception:
                if dest.exists(): shutil.rmtree(dest)
                if old.exists(): old.rename(dest)
                raise
        return tag
    run(work,lambda v:(refresh(),quest_status.set("QuestieDB installed: "+quest_version()) if quest else None,status.set("Installed "+dest.name+" "+v+". Launch WoW.")))

def rollback():
    try:
        dest=target()
        backup=dest.parent.parent/"Elostirion.previous"
        if not (backup/"Elostirion.toc").is_file(): raise ValueError("No previous version available.")
    except Exception as e: messagebox.showerror("Restore",str(e)); return
    if not messagebox.askokcancel("Restore","Close WoW. Restore the previous version?"): return
    def work():
        with tempfile.TemporaryDirectory(dir=dest.parent) as tmp:
            old=Path(tmp)/"old"
            if dest.exists(): dest.rename(old)
            try: backup.rename(dest)
            except Exception:
                if old.exists(): old.rename(dest)
                raise
        return version(dest)
    run(work,lambda v:(refresh(),status.set("Restored "+v)))

frame=ttk.Frame(root,padding=18); frame.pack(fill="both",expand=True)
ttk.Label(frame,text="Elostirion",font=("Segoe UI",20,"bold")).pack(anchor="w")
row=ttk.Frame(frame); row.pack(fill="x",pady=8)
ttk.Entry(row,textvariable=folder,state="readonly").pack(side="left",fill="x",expand=True)
browse=ttk.Button(row,text="Browse",command=choose); browse.pack(side="left",padx=5)
ttk.Label(frame,textvariable=installed).pack(anchor="w")
ttk.Label(frame,textvariable=available).pack(anchor="w")
ttk.Label(frame,textvariable=quest_status).pack(anchor="w")
notes=tk.Text(frame,height=6,wrap="word"); notes.pack(fill="both",expand=True,pady=8)
row=ttk.Frame(frame); row.pack(fill="x")
buttons=[browse]
for label,cmd in [("Check for updates",check),("Install Elostirion",install),("Install QuestieDB",lambda:install(True)),("Restore previous",rollback)]:
    b=ttk.Button(row,text=label,command=cmd); b.pack(side="left",padx=3); buttons.append(b)
ttk.Label(frame,textvariable=status,wraplength=510).pack(anchor="w",pady=8)
refresh()
root.after(200,check)
root.mainloop()
