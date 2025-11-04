# 🎬 FFmpeg Auto Sync

**FFmpeg Auto Sync** သည် lightweight Bash script တစ်ခုဖြစ်ပြီး `.mp4` (video) နဲ့ `.mp3` (audio) ဖိုင်များကို အလိုအလျောက် စစ်ဆေးပြီး သီချင်းအသံနှင့် ဗီဒီယိုကို **perfectly synced output** အဖြစ် ပြန်လည်ပေါင်းစည်းပေးသည်။

> 🧠 Smart, safe, and fully automated — built for creators who want efficiency with zero manual hassle.

---

## 🚀 Features

- 🎞 **Auto-detects** matching `.mp4` and `.mp3` pairs  
- ⚡ **Re-encodes** with modern codecs:  
  - Video → `libx264` (`CRF 18`, `veryfast` preset)  
  - Audio → `AAC 192 kbps`
- 🛡 **Skips** incomplete or unconfirmed downloads  
- ✅ **Duration validation** before processing  
- 📊 **Live progress bar** with ETA (during encoding)  
- 📂 Outputs stored cleanly:  
  - ✅ `_merged_ok/` → successfully synced files  
  - ❌ `_failed/` → failed or mismatched files  

---

## ⚙️ Usage

```bash
# 1. Dry-run (check which pairs are ready)
./merge.sh --base-dir /path/to/videos --dry-run

# 2. Merge & encode all valid pairs
./merge.sh --base-dir /path/to/videos

# 3. Rename merged files (optional)
./delmergedrename.sh --target-dir /path/to/videos
