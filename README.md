# ရွှေရက် (Shwe Yat) — Myanmar Daily Companion App

ကမ္ဘာတစ်ဝန်းရှိ မြန်မာလူမျိုးအားလုံးအတွက် နေ့စဉ်သုံး Flutter app (မြန်မာပြက္ခဒိန်၊ နေ့စဉ်ဟောစာတမ်း၊ အိမ်မက်အဓိပ္ပာယ်၊ Worldwide မိုးလေဝသ)။

## Repository Structure
- `docs/PLAN_v2.md` — Full product plan, Flutter architecture, monetization, and 6-week roadmap
- `docs/ui_prototype.html` — Interactive HTML UI/UX prototype (open in any browser)
- `assets/data/horoscope_templates.json` — Modular daily horoscope data schema
- `assets/data/dreams_sample.json` — Offline dream dictionary schema (Unicode/synonym ready)
- `assets/data/holidays_2026_2027.json` — Myanmar + diaspora residence-country public holidays

## Quick Start (First Push to GitHub)
```bash
git init
git add .
git commit -m "chore: initial plan v2, UI prototype, and starter data schemas"
git branch -M main
git remote add origin https://github.com/sharedbyatt-maker/shwe-yat.git
git push -u origin main
```

## Next Step: Initialize Flutter Project
```bash
flutter create --org com.sharedbyatt --project-name shwe_yat .
```
