# Mac Nexus — Performance & Power Consumption Report

## 1. Test Hardware & Environment

| Metric | Measured Value | Source Command |
|---|---|---|
| Machine Model | `Mac17,4` (Apple Silicon) | `sysctl -n hw.model` |
| Processor | `Apple M5`, 10 cores (`4` Super + `6` Efficiency) | `sysctl -n machdep.cpu.brand_string hw.ncpu hw.perflevel0.physicalcpu hw.perflevel1.physicalcpu` |
| Unified Memory | `16 GB` (`17,179,869,184` bytes, `16,384`-byte pages) | `sysctl -n hw.memsize`, `vm_stat` |
| Display | Built-in Liquid Retina `2880 × 1864` (`1710 × 1107` logical pts, `safeAreaInsets.top = 33.5 pt`) | `system_profiler SPDisplaysDataType`, `NSScreen` |
| Storage | `460 GiB` APFS (`13 GiB` used system volume, `160 GiB` available) | `df -h /` |
| Operating System | `macOS 27.2.1` (`Build 26B131`, Darwin `27.2.0` arm64) | `sw_vers`, `uname -a` |
| Power Source | AC Power (`Now drawing from 'AC Power'`) | `pmset -g batt` |

---

## 2. Actual Measured Runtime Benchmarks

### Benchmark 1: Application Idle (Dashboard Open, Balanced Profile 3s Timer)

- **Workload**: Release bundle `dist/Mac Nexus.app` (`arm64`, built with `MacOSX26.5.sdk`), launched via `open "dist/Mac Nexus.app"`, default `Nexus Island` module selected, `Balanced` profile (`3s` `SystemStore.refresh()` interval), no camera/media/AI jobs running.
- **Duration**: Measured at `t = 3s` (`ps`) and across 3 samples at `2s` intervals (`top -l 3 -s 2 -pid 60914`, `footprint 60914`).
- **Measured Results**:
  - **Launch to Check-in Latency**: `0.362s` (`lsappinfo`)
  - **Physical Memory Footprint (`footprint` / `top MEM`)**: **`38 MB`**
    - `Malloc Small`: `25 MB`
    - `__DATA` + `__DATA_DIRTY`: `~5.1 MB`
    - `CoreUI Image Data`: `2.2 MB`
    - `CoreAnimation`: `672 KB`
    - `mapped file` (clean): `22 MB`
  - **Resident Set Size (`ps rss`)**: `113,600 KB` (`~110.9 MiB`, `0.7%` of `16 GB` RAM)
  - **Threads (`top #TH`)**: `8`–`12` threads
  - **CPU Utilization**: `5.4%` at `t=3s` (`ps`); `0.0%`, `5.6%`, `8.2%` across `top` 2-second samples (includes initial SwiftUI/MenuBarExtra layout settling + `IOPSCopyPowerSourcesInfo()` polling every `3s`)
  - **Crash / Stability**: Zero crashes (`~/Library/Logs/DiagnosticReports/*MacNexus*` empty)

### Benchmarks 2–10 (Module Workloads)

| Workload | Measurement Status | Reason / Evidence |
|---|---|---|
| 2. Dynamic Notch expanded | **NOT ASSESSED** | Manual GUI toggle not automated under UI test harness |
| 3. Multiple media sessions active | **NOT ASSESSED** | Spotify/Music Automation prompt requires interactive user approval |
| 4. Face recognition active | **NOT ASSESSED** | Requires interactive TCC Camera grant + external Core ML model |
| 5. Cloud AI request | **NOT ASSESSED** | Requires user API key + live network consent |
| 6. Local AI inference (Ollama) | **NOT ASSESSED** | Requires running Ollama server + downloaded model weights |
| 7. Audio mixer active | **NOT IMPLEMENTED** | No Core Audio tap/DSP engine exists (`AudioView.swift`) |
| 8. File indexing | **NOT IMPLEMENTED** | No recursive file indexer exists (`FilesView.swift`) |
| 9. Multiple modules simultaneous | **NOT ASSESSED** | Dependent on unimplemented/interactive modules |
| 10. Performance / Unleashed profiles | **STATICALLY AUDITED** | Only changes `SystemStore` timer interval (`1s` / `0.5s`) |

---

## 3. Power Profile Behavioral Analysis

| Profile | Configured Timer Interval | Actual Behavioral Change | Expected vs Actual Gap |
|---|---|---|---|
| **Eco** | `10.0s` (`Module.swift:33`) | `SystemStore.refresh()` runs every `10s` | Does **not** throttle animations, AI, Face, or Media (none poll continuously yet) |
| **Balanced** | `3.0s` | `SystemStore.refresh()` runs every `3s` | Normal baseline |
| **Performance** | `1.0s` | `SystemStore.refresh()` runs every `1s` | No increased Face/Media/Audio processing yet |
| **Unleashed** | `0.5s` | `SystemStore.refresh()` runs every `0.5s` | Repeated `IOPSCopyPowerSourcesInfo()` every `500ms` adds unnecessary wakeups without gating on battery/thermal state |

### Performance Risks Identified in Source Code
1. **`FaceStore` Main-Thread Blocking** (`FaceStore.swift:47,66-72`): Running `AVCaptureSession.startRunning()`, `CIContext().createCGImage`, and `VNCoreMLRequest` on `@MainActor` will cause UI frame drops during camera startup and inference.
2. **`SystemStore.refresh()` Unbounded `0.5s` IOKit Polling** (`NexusState.swift:25`, `SystemStore.swift:17`): Polling `IOPSCopyPowerSourcesInfo()` every `0.5s` in Unleashed mode regardless of whether Energy/Pulse/Island is visible wastes battery; `IOPSNotificationCreateRunLoopSource` event callbacks should replace polling for power state.
3. **`MediaStore` Synchronous `NSAppleScript`** (`MediaStore.swift:52-53`): Runs on `Task.detached(priority: .utility)` (good), but lacks per-player timeouts and uses a single global `busy` flag.
4. **SwiftUI View Allocation**: Clean; `ScrollView` / `ForEach` lists are small (`ClipboardStore` capped at 30 items, `FilesView` immediate directory only).

---

## 4. Recommended Resource Budgets for a 16 GB Apple Silicon Mac

| Workload Domain | Memory Budget (Target) | CPU / Neural Engine Budget | Thermal & Battery Guard |
|---|---|---|---|
| Core App + Island + MenuBar | `<= 80 MB` footprint | `< 0.5%` idle CPU | Suspend non-visible UI animations; coalesce `SystemStore` timers |
| Media + Browser Bridge | `<= 25 MB` | `< 1%` CPU | Event-driven browser updates; `>= 2s` native poll only when playing |
| Nexus Face (On-demand / Shield) | `<= 150 MB` (model + buffers) | Neural Engine / GPU via Core ML; `<= 2` FPS for Shield presence | Auto-pause continuous presence on `thermalState >= .serious` or Low Power Mode |
| Core Audio Tap Mixer | `<= 30 MB` | `< 3%` CPU (RT-safe lock-free ring buffers) | Zero allocations on audio IOProc; bypass DSP when gain == 1.0 & EQ flat |
| Local AI (Ollama / future MLX) | Out-of-process or `<= 6 GB` quantized | Warn user when `os_proc_available_memory()` < `4 GB` | Never preload local LLM weights in Eco/Balanced; unload on `.critical` memory pressure |
| File Indexer / Duplicate Hasher | `<= 100 MB` cache | Bounded `2`–`4` utility workers | Pause background indexing on battery in Eco mode |
