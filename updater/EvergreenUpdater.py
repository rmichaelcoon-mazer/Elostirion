import ctypes, json, os, re, shutil, subprocess, tempfile, threading, urllib.error, urllib.request
from packages import version, needs_update, install_archive, restore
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
root.geometry("560x330")
root.minsize(520, 300)
folder = tk.StringVar(value=saved.get("folder", ""))
channel = tk.StringVar(value="Development" if saved.get("channel") == "Development" else "Stable")
status = tk.StringVar(value="Looking for WoW Forever...")
installed = tk.StringVar(value="")
quest_status = tk.StringVar(value="")
release = None
quest_release = None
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

def installed_versions():
    addons = target().parent
    return version(addons / "Evergreen"), version(addons / "QuestieDB")

def pending():
    """What the Update button would install, as (release, is QuestieDB) pairs."""
    core, quest = installed_versions()
    todo = []
    # Evergreen goes first: it works without QuestieDB, apart from Where Next.
    if release and needs_update(core, release["tag_name"]): todo.append((release, False))
    if quest_release and needs_update(quest, quest_release["tag_name"]): todo.append((quest_release, True))
    return todo

def refresh():
    try: core, quest = installed_versions()
    except Exception:
        installed.set("")
        quest_status.set("")
        status.set("Press Find WoW Forever, or Browse to pick its AddOns folder.")
        update.configure(state="disabled")
        return
    old = version(target().parent / "Elostirion")
    if core == "not installed" and old != "not installed": core = old + " (Elostirion, the old name)"
    installed.set("Evergreen: " + core + ("   |   newest: " + release["tag_name"].lstrip("v") if release else ""))
    quest_status.set("QuestieDB: " + quest + ("   |   newest: " + quest_release["tag_name"].lstrip("v") if quest_release else ""))
    ready = bool(pending())
    update.configure(state="normal" if ready and not busy else "disabled")
    if release:
        if ready: status.set("An update is ready. Close WoW, then press Update.")
        elif quest_release: status.set("Everything is up to date. You can close this window.")
        else: status.set("Evergreen is up to date. QuestieDB couldn't be checked, so try again later.")

def choose():
    p = filedialog.askdirectory(title="Select Interface/AddOns")
    if p:
        try:
            save_folder(p)
            check()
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
        refresh()
        if error:
            status.set("That didn't work. You can try again.")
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
            ttk.Button(win,text="Use selected installation",command=accept).pack(pady=8)
            win.wait_window()
        else:
            status.set("WoW Forever wasn't found. Press Browse and pick its AddOns folder.")
            return
        check()
    run(discover,done)

def check():
    global release
    release = None
    selected_channel = channel.get()
    status.set("Checking for updates...")
    def work():
        try: return latest()
        except urllib.error.URLError: raise ValueError("Couldn't reach GitHub to check for updates. Check the internet connection and try again.")
    def latest():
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
        refresh()
    run(work,done)

def wow_running():
    if os.name != "nt": return False
    try:
        names = subprocess.run(["tasklist","/fo","csv","/nh"],capture_output=True,text=True,timeout=15,
                               creationflags=subprocess.CREATE_NO_WINDOW).stdout.lower()
    except Exception: return False
    return any(n.startswith("wow") and not n.startswith("wowup") for n in re.findall(r'^"([^"]+\.exe)"',names,re.M))

def install(items):
    try:
        addons = target().parent
        development = channel.get() == "Development"
        steps = []
        for selected, quest in items:
            if not selected: raise ValueError("Check for updates first.")
            if not quest and bool(selected.get("prerelease")) != development:
                raise ValueError("Release channel changed. Check for updates again.")
            pattern = r"QuestieDB-.*-Forever\.zip" if quest else r"Evergreen-install\.zip"
            asset = next((a for a in selected["assets"] if re.fullmatch(pattern, a["name"])), None)
            if not asset: raise ValueError("The download for "+selected["tag_name"]+" is missing. Try again later.")
            steps.append((addons / ("QuestieDB" if quest else "Evergreen"), asset["browser_download_url"], selected["tag_name"].lstrip("v")))
    except Exception as e:
        messagebox.showerror("Update",str(e)); return
    if wow_running() and not messagebox.askokcancel("Close WoW","WoW still seems to be open. Close it first, then press OK.",icon="warning"): return
    status.set("Updating. This can take a minute...")
    def work():
        for dest, url, tag in steps:
            with tempfile.TemporaryDirectory(dir=dest.parent) as tmp:
                archive = Path(tmp) / "addon.zip"
                with request(url) as src, archive.open("wb") as out:
                    shutil.copyfileobj(src,out)
                install_archive(archive, dest, tag, development)
    def done(_):
        refresh()
        status.set("Done! You can start WoW now.")
    run(work,done)

def reinstall():
    try: core = installed_versions()[0]
    except Exception as e: messagebox.showerror("Reinstall",str(e)); return
    if not release: messagebox.showerror("Reinstall","Check for updates first."); return
    tag = release["tag_name"].lstrip("v")
    question = "Install Evergreen "+tag+" again?"
    if core not in ("not installed", tag) and not needs_update(core,tag):
        question = "You have "+core+", which is NEWER than "+tag+". Replace it with the older version?"
    if messagebox.askokcancel("Reinstall",question): install([(release,False)])

def rollback():
    try:
        dest=target()
        backup=dest.parent.parent/"Evergreen.previous"
        if not (backup/"Evergreen.toc").is_file(): raise ValueError("No previous version available.")
    except Exception as e: messagebox.showerror("Restore",str(e)); return
    if not messagebox.askokcancel("Restore","Close WoW. Restore the previous version?"): return
    def work():
        return restore(dest)
    run(work,lambda v:(refresh(),status.set("Went back to "+v+".")))

frame=ttk.Frame(root,padding=18); frame.pack(fill="both",expand=True)
ttk.Label(frame,text="Evergreen",font=("Segoe UI",20,"bold")).pack(anchor="w")
ttk.Label(frame,textvariable=status,font=("Segoe UI",11),wraplength=510).pack(anchor="w",pady=(4,10))
ttk.Style().configure("Big.TButton",font=("Segoe UI",13,"bold"),padding=10)
update=ttk.Button(frame,text="Update",style="Big.TButton",state="disabled",command=lambda:install(pending()))
update.pack(fill="x")
ttk.Label(frame,textvariable=installed).pack(anchor="w",pady=(10,0))
ttk.Label(frame,textvariable=quest_status).pack(anchor="w")

def change_channel(event=None):
    SETTINGS.write_text(json.dumps({"folder":folder.get(),"channel":channel.get()}))
    check()

def toggle_more():
    if more.winfo_ismapped():
        more.pack_forget(); more_button.configure(text="More options")
    else:
        more.pack(fill="x",pady=(6,0)); more_button.configure(text="Fewer options")
        root.update_idletasks()
        root.geometry("%dx%d" % (max(root.winfo_width(),root.winfo_reqwidth()),max(root.winfo_height(),root.winfo_reqheight())))

row=ttk.Frame(frame); row.pack(fill="x",pady=(12,0))
find=ttk.Button(row,text="Find WoW Forever",command=find_folder); find.pack(side="left")
browse=ttk.Button(row,text="Browse",command=choose); browse.pack(side="left",padx=5)
more_button=ttk.Button(row,text="More options",command=toggle_more); more_button.pack(side="right")
more=ttk.Frame(frame)
ttk.Entry(more,textvariable=folder,state="readonly").pack(fill="x",pady=(0,6))
row=ttk.Frame(more); row.pack(fill="x")
ttk.Label(row,text="Versions:").pack(side="left")
channel_picker = ttk.Combobox(row,textvariable=channel,values=("Stable","Development"),state="readonly",width=13)
channel_picker.pack(side="left",padx=6)
channel_picker.bind("<<ComboboxSelected>>",change_channel)
buttons=[find,browse,update]
for label,cmd in [("Check again",check),("Reinstall",reinstall),("Go back a version",rollback)]:
    b=ttk.Button(row,text=label,command=cmd); b.pack(side="left",padx=3); buttons.append(b)
refresh()
root.after(200,check if folder.get() and valid_folder(Path(folder.get())) else find_folder)
root.mainloop()
