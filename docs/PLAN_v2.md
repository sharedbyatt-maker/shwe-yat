# ရွှေရက် (Shwe Yat) — Plan v2 (Flutter)

- **Repository:** `https://github.com/sharedbyatt-maker/shwe-yat`
- **Tech Stack:** Flutter (Dart) — Android (Google Play) first, iOS later from the same codebase
- **Target Audience:** Worldwide Myanmar users (Myanmar + Thailand, Singapore, Malaysia, Japan, South Korea, UAE, Western countries)
- **Play Store Title (ASO):** `ရွှေရက် - မြန်မာပြက္ခဒိန် ဟောစာတမ်း` *(Include both `Shwe Yat` and `Shwe Yet` in description)*

## 1. MVP Scope (v1.0 — 6 Weeks)
1. **Onboarding (<= 10 seconds, No Login):**
   - Birth date picker (auto-calculates နေ့နံ ၈ မျိုး) + City/Country picker (Worldwide via Open-Meteo Geocoding + quick presets: Yangon, Mandalay, Bangkok, Singapore, KL, Tokyo, Seoul).
2. **Home Screen (Single-Screen Morning Digest):**
   - Hero Card: Today's Myanmar date, Sabbath/Auspicious badges (`ဥပုသ်`, `ရက်ရာဇာ`, `ပြဿဒါး`), and live **Myanmar Time (MMT)** badge when device timezone != UTC+6:30.
   - Compact Weather Strip (tap to open 7-day forecast, cached offline).
   - Daily Horoscope Summary Card (lucky color swatch, 2-line summary, Read Full, 1-tap Share).
   - Quick Dream Search Bar.
3. **Myanmar Calendar (100% Offline):**
   - Monthly view with lunar days, full/new moon, Sabbath days, auspicious/inauspicious days.
   - Myanmar public holidays (default) + optional Residence Country holiday toggle (`TH`, `SG`, `MY`, `JP`, `KR`).
4. **Modular Daily Horoscope (100% Offline):**
   - 8 birth-day signs × 4 categories (`work`, `money`, `health`, `love`) + lucky color + lucky direction + `yadaya`.
   - Deterministic hash seed `(birthDaySign + yyyy-MM-dd)` picks non-repeating combinations daily.
   - 4:5 Share Card PNG generator (`RepaintBoundary` + `share_plus`) with subtle footer: `ရွှေရက် App • Play Store တွင် ဒေါင်းလုဒ်လုပ်ပါ`.
5. **Dream Dictionary (100% Offline):**
   - Launch with 150–200 high-frequency original Burmese dream entries + synonyms.
   - Zawgyi/Unicode auto-normalization + log zero-result search queries to analytics to guide monthly additions.
6. **Retention & Monetization:**
   - Android 4×2 Home Screen Widget (`home_widget`).
   - Smart Local Notifications (`flutter_local_notifications` + `timezone`): 7:00 AM daily horoscope + eve-of-Sabbath reminder (user-configurable).
   - AdMob (`google_mobile_ads`): Banner + frequency-capped Interstitial + Rewarded Ad (unlocks **Yadaya details** only; core horoscope remains free).

## 2. v1.1 Roadmap (Post-Launch)
- USGS Earthquake Alerts near Myanmar
- Friend/Partner နေ့နံ compatibility checker (viral + Rewarded Ad slot)
- Expand Dream Dictionary to 500+ entries based on real search logs
- Mahabote / Naming tools

## 3. Recommended Flutter Packages
- `google_mobile_ads` — AdMob Banner, Interstitial, Rewarded
- `flutter_local_notifications` + `timezone` — Timezone-aware local alerts
- `home_widget` — Android (and later iOS) Home Screen Widget
- `share_plus` + `path_provider` — Share 4:5 Horoscope Card image
- `http` + `shared_preferences` (or `hive_ce`) — Open-Meteo weather & offline cache
- `myanmar_tools` (or pure Dart Rabbit converter) — Zawgyi to Unicode search normalization

## 4. UI/UX Design Tokens
- **Light Mode:** Background `#FAF8F5` (Warm Cream), Card `#FFFFFF`, Primary `#0F5C5C` (Deep Teal), Accent `#C89B3C` (Muted Gold)
- **Dark Mode:** Background `#121818`, Card `#1A2424`, Accent `#C89B3C`
- **Fonts:** `Noto Sans Myanmar` + `Inter` (line-height 1.5–1.6)
- **Bottom Nav (4 Tabs):** `ယနေ့` | `ပြက္ခဒိန်` | `ဟောစာတမ်း` | `အိမ်မက်`

## 5. Policy Guardrails & 90-Day Decision Rule
- Always display `"ဖျော်ဖြေရေးနှင့် အကြံပြုချက်အတွက်သာ ဖြစ်ပါသည်"` disclaimer.
- Never frame lucky numbers as 2D/lottery/gambling tips; avoid guaranteed claims or medical/financial advice.
- **90-Day Check:** If daily installs < 20 AND DAU < 10% of installs despite consistent daily posting → pause/pivot. If installs > 30/day with strong retention → invest in v1.1 & iOS launch.

## 6. 6-Week Build Schedule
- **Week 1:** Flutter setup, pure-Dart Myanmar calendar engine, onboarding, Home UI
- **Week 2:** Worldwide Open-Meteo weather + cache, Android Home Screen Widget
- **Week 3:** Modular horoscope engine + content writing + 4:5 Share Card export
- **Week 4:** 150–200 original dreams + Zawgyi/Unicode search + Smart Notifications
- **Week 5:** AdMob integration, zero-result search analytics, Dark Mode polish, policy checks
- **Week 6:** QA testing, Play Store screenshots/ASO, launch + Baht Zay / Chang Thai cross-promo
