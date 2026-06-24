# Untitled Combat Demo Rework (Marisa) — NEVER DELETE

> All-in-one client-sided toolbox for Roblox game diagnostics. 100% LocalScript.

## 🚀 Loadstring (paste into a LocalScript)

```lua
loadstring(game:GetService("HttpService"):GetAsync("https://raw.githubusercontent.com/YOUR_USERNAME/UntitledCombatDemo/main/MainHub.lua"))()
```

> **⚠️ For loadstring to work you need TWO things enabled in your game (Studio → Game Settings):**
> 1. `HttpService` → **HttpEnabled = true**
> 2. `ServerScriptService` → **LoadStringEnabled = true**
>
> Then place the loadstring line inside a **Script** (server-side) in `ServerScriptService`.
> The toolbox UI itself runs entirely on the client — the server script just fetches the code.

## 📋 Alternative: Direct Paste (No Loadstring Needed)

If you don't want to deal with loadstring settings:
1. Open `MainHub.lua` on this repo
2. Copy all the code
3. In Roblox Studio, create a **LocalScript** in `StarterPlayerScripts`
4. Paste the code in
5. Playtest — done!

## 🛠️ What's Inside

### ⚡ Performance Profiler
- Real-time FPS, ping, memory, frame time
- Lag spike counter (last 30 seconds)
- Auto-verdict: tells you if it's your internet or the game
- Full game scan — counts every part, mesh, union, particle, light, humanoid, etc.
- Flags heavy models by name

### 🌐 Network Optimizer
- Live ping monitor with 60-second history graph
- Average ping, peak ping, jitter (connection stability)
- Connection quality rating (Excellent → Bad)
- **Server Hop** — teleports you to a different server (might get better ping)
- **Lag Smoother** — interpolates other players' movements so they don't teleport during lag
- Ping spike alerts with on-screen banner

### 🔍 Script Scanner
- Scans your entire game for suspicious scripts
- Detects: anticheat crashers, RemoteSpy, backdoors, free model malware, obfuscated names
- Detects scripts hidden in weird places (inside Textures, Decals, Sounds, etc.)
- Shows full path so you can find them in Studio
- **Disable button** — attempts to disable and destroy flagged scripts on the spot
- Auto-scans on open

## 🎮 How to Use

A floating **hub bar** appears at the bottom of your screen with 3 buttons:

| Button | Opens |
|--------|-------|
| ⚡ Profiler | Performance Profiler |
| 🌐 Network | Network Optimizer |
| 🔍 Scanner | Script Scanner |
| ✕ | Removes EVERYTHING (full reset) |

- Each tool opens in a **draggable panel**
- Click the **✕** on a tool panel to close just that tool
- Click the **✕** on the hub bar to nuke everything

## 📁 File Structure

```
UntitledCombatDemo/
├── MainHub.lua          ← The all-in-one script (use this)
├── README.md            ← You're reading this
└── scripts/             ← Individual tool scripts (standalone versions)
    ├── PerformanceProfiler.lua
    ├── NetworkOptimizer.lua
    └── ScriptScanner.lua
```

## ⚠️ NEVER DELETE THIS REPO
