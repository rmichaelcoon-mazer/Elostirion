import ctypes, json, os, re, shutil, tempfile, threading, urllib.request, zipfile
from pathlib import Path
import tkinter as tk
from tkinter import ttk, filedialog, messagebox

API = "https://api.github.com/repos/rmichaelcoon-mazer/Elostirion/releases/latest"
CONFIG = Path(os.environ.get("LOCALAPPDATA", str(Path.home()))) / "EvergreenUpdater"
CONFIG.mkdir(parents=True, exist_ok=True)
SETTINGS = CONFIG / "settings.json"
try:
    saved = json.loads((SETTINGS if SETTINGS.exists() else CONFIG.parent / "ElostirionUpdater" / "settings.json").read_text())
except Exception:
    saved = {}
root = tk.Tk()
root.title("Evergreen Updater")
root.geometry("650x440")
root.minsize(500, 340)
folder = tk.StringVar(value=saved.get("folder", ""))
channel = tk.StringVar(value="Development" if saved.get("channel") == "Development" else "Stable")
status = tk.StringVar(value="Choose your WoW AddOns folder.")
installed = tk.StringVar(value="Installed: unknown")
available = tk.StringVar(value="Latest: unknown")
release = None
quest_release = None
quest_status = tk.StringVar(value="QuestieDB: unknown")
busy = False

def request(url):
    return urllib.request.urlopen(urllib.request.Request(url, headers={"User-Agent":"EvergreenUpdater","Accept":"application/vnd.github+json"}), timeout=40)

def valid_folder(p):
    return (p.is_dir() and p.name.lower() == "addons"
            and p.parent.name.lower() == "interface"
            and p.parent.parent.name.lower() == "_forever_")

def discover():
    roots = []
    for key in ("ProgramFiles(x86)", "ProgramFiles", "ProgramW6432"):
        if os.environ.get(key): roots.append(Path(os.environ[key]))
    roots.extend([Path(r"C:\Program Files (x86)"), Path(r"C:\Program Files")])
    drives = []
    if os.name == "nt":
        mask = ctypes.windll.kernel32.GetLogicalDrives()
        for i in range(26):
            if mask & (1 << i):
                d = Path(chr(65+i)+":\\")
                if ctypes.windll.kernel32.GetDriveTypeW(str(d)) == 3: drives.append(d)
    found = set()
    for base in roots + drives + [d / n for d in drives for n in ("Games","Program Files","Program Files (x86)","Battle.net")]:
        for game in (base, base / "World of Warcraft"):
            p = game / "_forever_" / "Interface" / "AddOns"
            if valid_folder(p): found.add(str(p.resolve()))
    if found: return sorted(found)
    skip = {"windows","windowsapps","system volume information","$recycle.bin","winsxs","appdata","programdata"}
    for drive in drives:
        for base, dirs, _ in os.walk(drive, followlinks=False):
            dirs[:] = [d for d in dirs if d.lower() not in skip and not os.path.islink(os.path.join(base,d)) and not getattr(os.path,"isjunction",lambda p:False)(os.path.join(base,d))]
            if Path(base).name.lower() == "_forever_":
                p = Path(base) / "Interface" / "AddOns"
                if valid_folder(p): found.add(str(p.resolve()))
                dirs[:] = []
    return sorted(found)

def save_folder(p):
    if not valid_folder(Path(p)): raise ValueError("Select the existing _forever_/Interface/AddOns folder.")
    folder.set(str(p))
    SETTINGS.write_text(json.dumps({"folder":str(p),"channel":channel.get()}))
    refresh()

def target():
    p = Path(folder.get())
    if not folder.get() or not valid_folder(p):
        raise ValueError("Select the existing _forever_/Interface/AddOns folder.")
    return p / "Evergreen"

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
        try:
            save_folder(p)
            status.set("WoW Forever folder selected.")
        except Exception as e: messagebox.showerror("Folder", str(e))

def run(work, done):
    global busy
    if busy: return
    busy = True
    for b in buttons: b.configure(state="disabled")
    channel_picker.configure(state="disabled")
    def finish(result, error):
        global busy
        busy = False
        for b in buttons: b.configure(state="normal")
        channel_picker.configure(state="readonly")
        if error:
            status.set("Operation failed.")
            messagebox.showerror("Evergreen", error)
        else: done(result)
    def worker():
        try: result = work()
        except Exception as e: root.after(0, lambda msg=str(e): finish(None,msg))
        else: root.after(0, lambda: finish(result,None))
    threading.Thread(target=worker,daemon=True).start()

def find_folder():
    status.set("Searching for WoW Forever...")
    def done(paths):
        if len(paths) == 1:
            save_folder(paths[0])
            status.set("WoW Forever found.")
        elif paths:
            win = tk.Toplevel(root)
            win.title("Choose WoW Forever installation")
            win.geometry("650x230")
            win.transient(root)
            win.grab_set()
            box = tk.Listbox(win, exportselection=False)
            box.pack(fill="both",expand=True,padx=12,pady=12)
            for p in paths: box.insert("end",p)
            box.selection_set(0)
            def accept():
                if box.curselection():
                    save_folder(paths[box.curselection()[0]])
                    win.destroy()
                    status.set("WoW Forever folder selected.")
            ttk.Button(win,text="Use selected installation",command=accept).pack(pady=8)
            win.wait_window()
        else:
            status.set("WoW Forever not found. Use Browse to select its AddOns folder.")
        check()
    run(discover,done)

def check():
    global release
    release = None
    selected_channel = channel.get()
    status.set("Checking GitHub...")
    def work():
        if selected_channel == "Development":
            with request(API.rsplit("/",1)[0] + "?per_page=100") as response:
                candidates = [r for r in json.load(response) if r.get("prerelease") and not r.get("draft") and re.fullmatch(r"v2\.0\.0-dev\.\d+",r.get("tag_name",""))]
            if not candidates: raise ValueError("No development builds published yet.")
            elo = max(candidates,key=lambda r:int(r["tag_name"].rsplit(".",1)[1]))
        else:
            with request(API) as response: elo = json.load(response)
            if elo.get("prerelease") or not re.fullmatch(r"v\d+\.\d+\.\d+",elo.get("tag_name","")):
                raise ValueError("Unexpected stable release.")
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
        if not quest and bool(selected.get("prerelease")) != (channel.get() == "Development"):
            raise ValueError("Release channel changed. Check for updates again.")
        if quest: dest = dest.parent / "QuestieDB"
        asset = next(a for a in selected["assets"] if (re.fullmatch(r"QuestieDB-.*-Forever\.zip", a["name"]) if quest else a["name"] == "Evergreen-install.zip"))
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
                line.strip() for line in (staged / "Evergreen.toc").read_text(encoding="utf-8-sig").splitlines()
                if line.strip().lower().endswith(".lua") and not line.lstrip().startswith("#")
            ]
            for name in required:
                if not (staged/name).is_file(): raise ValueError("Missing "+name)
            backup = dest.parent.parent / (dest.name+".previous")
            legacy = dest.parent / "Elostirion"
            legacy_backup = dest.parent.parent / "Elostirion.pre-Evergreen"
            if not quest and legacy.exists() and legacy_backup.exists():
                raise ValueError("Move the existing Elostirion.pre-Evergreen backup before installing.")
            old = tmp / "old"
            if dest.exists(): dest.rename(old)
            try:
                staged.rename(dest)
                if not quest and legacy.exists():
                    legacy.rename(legacy_backup)
                if old.exists():
                    if backup.exists(): shutil.rmtree(backup)
                    old.rename(backup)
            except Exception:
                if not quest and legacy_backup.exists() and not legacy.exists(): legacy_backup.rename(legacy)
                if dest.exists(): shutil.rmtree(dest)
                if old.exists(): old.rename(dest)
                raise
        return tag
    run(work,lambda v:(refresh(),quest_status.set("QuestieDB installed: "+quest_version()) if quest else None,status.set("Installed "+dest.name+" "+v+". Launch WoW.")))

def rollback():
    try:
        dest=target()
        backup=dest.parent.parent/"Evergreen.previous"
        if not (backup/"Evergreen.toc").is_file(): raise ValueError("No previous version available.")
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
ttk.Label(frame,text="Evergreen",font=("Segoe UI",20,"bold")).pack(anchor="w")
row=ttk.Frame(frame); row.pack(fill="x",pady=8)
ttk.Entry(row,textvariable=folder,state="readonly").pack(side="left",fill="x",expand=True)
browse=ttk.Button(row,text="Browse",command=choose); browse.pack(side="left",padx=5)
find=ttk.Button(row,text="Find WoW Forever",command=find_folder); find.pack(side="left")
ttk.Label(frame,textvariable=installed).pack(anchor="w")
ttk.Label(frame,textvariable=available).pack(anchor="w")
ttk.Label(frame,textvariable=quest_status).pack(anchor="w")
notes=tk.Text(frame,height=6,wrap="word"); notes.pack(fill="both",expand=True,pady=8)
row=ttk.Frame(frame); row.pack(fill="x")
def change_channel(event=None):
    global release
    release = None
    SETTINGS.write_text(json.dumps({"folder":folder.get(),"channel":channel.get()}))
    available.set("Latest: unknown")
    notes.delete("1.0","end")
    check()

channel_row = ttk.Frame(frame)
channel_row.pack(fill="x",before=notes)
ttk.Label(channel_row,text="Release channel:").pack(side="left")
channel_picker = ttk.Combobox(channel_row,textvariable=channel,values=("Stable","Development"),state="readonly",width=15)
channel_picker.pack(side="left",padx=6)
channel_picker.bind("<<ComboboxSelected>>",change_channel)
buttons=[browse,find]
for label,cmd in [("Check for updates",check),("Install Evergreen",install),("Install QuestieDB",lambda:install(True)),("Restore previous",rollback)]:
    b=ttk.Button(row,text=label,command=cmd); b.pack(side="left",padx=3); buttons.append(b)
ttk.Label(frame,textvariable=status,wraplength=510).pack(anchor="w",pady=8)
refresh()
root.after(200,check if folder.get() and valid_folder(Path(folder.get())) else find_folder)
root.mainloop()
