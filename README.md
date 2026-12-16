<div align="center">

# SHΞN™ · Android OpenCode Tuning

**ترفندها، اسکیل‌ها و ستاپ‌های OpenCode روی اندروید — ساخته‌شده روی Termux، بدون PC**

Strategist: **SHΞЯVIN™**  ·  Brand: **SHΞN™**

[فارسی](#-فهرست) · [English](#english)

</div>

هر آیتم این ریپو **مستقل** است و لینک جداگانه دارد. هر کدام را خواستید، با **یک خط دستور** نصب کنید:

```bash
curl -fsSL https://raw.githubusercontent.com/wedontstay/Android_Opencode_Tuning/main/install.sh | bash -s -- <item-id>
```

> © 2026 SHΞЯVIN™ — SHΞN™. All rights reserved.
> ابزارها و اسکیل‌ها برای استفاده‌ی شخصی آزادند؛ بازنشر، فروش یا حذف امضای سازنده مجاز نیست.

---

## 📦 فهرست

| آیتم | نوع | چه کاری می‌کند |
|---|---|---|
| [`portable-android-build`](skills/portable-android-build/) | **Skill** | ساخت کامل اپ اندروید (Kotlin + Jetpack Compose) بدون Android Studio و بدون SDK؛ کامپایل، امضا و انتشار APK با GitHub Actions |
| [`keybank`](setups/keybank/) | **Setup + Skill** | بانک کلید گردشی برای OpenCode؛ چرخش خودکار بین چند کلید API وقتی سرویس محدودیت (429/401) می‌دهد |
| [`rtl-chat`](setups/rtl-chat/) | **Setup** | رفع به‌هم‌ریختگی نوشتار فارسی با کد و واژه‌ی انگلیسی در چت؛ نصب قاعده‌ی سراسری در `AGENTS.md` + بسته‌ی راهنمای قابل اشتراک |

---

## 📱 portable-android-build — اسکیل ساخت اپ اندروید

به ایجنت خود (OpenCode یا Claude Code) یاد می‌دهد یک اپ اندروید را از صفر بسازد، از طریق GitHub API کد را پوش کند، با یک کلید امضای دائمی APK امضاشده بسازد و به‌صورت GitHub Release منتشر کند — بدون اینکه Android Studio یا SDK روی گوشی نصب باشد. شامل: تنظیم یک‌باره‌ی کلید امضا در GitHub Secrets، نسخه‌بندی امن (بروزرسانی بدون حذف اپ)، قالب پروژه‌ی آماده، و استانداردهای طراحی و R8.

**نصب برای OpenCode** (در `~/.config/opencode/skills/`):

```bash
curl -fsSL https://raw.githubusercontent.com/wedontstay/Android_Opencode_Tuning/main/install.sh | bash -s -- portable-android-build
```

**نصب برای Claude Code** (در `~/.claude/skills/` — OpenCode هم همین مسیر را می‌خواند):

```bash
curl -fsSL https://raw.githubusercontent.com/wedontstay/Android_Opencode_Tuning/main/install.sh | bash -s -- portable-android-build --claude
```

**نصب فقط برای یک پروژه** (در `./.opencode/skills/`):

```bash
curl -fsSL https://raw.githubusercontent.com/wedontstay/Android_Opencode_Tuning/main/install.sh | bash -s -- portable-android-build --project
```

پیش‌نیازها: `python3` و یک توکن GitHub (با مجوز `repo` + `workflow`). بعد از نصب، در یک سشن جدید به ایجنت بگویید: *«یک اپ اندروید بساز…»* — اسکیل خودش فعال می‌شود.

📄 [مشاهده‌ی SKILL.md](skills/portable-android-build/SKILL.md) · [نصب دستی](skills/portable-android-build/README.md)

---

## 🔑 keybank — بانک کلید گردشی OpenCode

اگر چند کلید API از یک سرویس دارید، این ستاپ یک پروکسی محلی می‌سازد که وقتی OpenCode به محدودیت (429/401/402/403/5xx) می‌خورد، خودش بی‌صدا به کلید بعدی می‌رود — بدون اینکه سشن بمیرد یا کاری لازم باشد. SSE واقعی، cooldown به تفکیک (کلید، مدل)، و مدیریت با یک CLI ساده (`shen-bank`).

**نصب (یک خط):**

```bash
curl -fsSL https://raw.githubusercontent.com/wedontstay/Android_Opencode_Tuning/main/install.sh | bash -s -- keybank --yes
```

📄 [راهنمای کامل](setups/keybank/README.md) · [SKILL.md](skills/keybank/SKILL.md)

---

## ✍️ rtl-chat — نوشتار فارسی و انگلیسی در چت

اگر جمله‌های فارسی که کد یا واژه‌ی انگلیسی دارند در چت به‌هم می‌ریزند یا نقطه جابه‌جا می‌شود، این ستاپ یک قاعده‌ی نوشتار سراسری در `AGENTS.md` نصب می‌کند. هر پاراگرافِ ترکیبی با نشانه‌های جهتِ یونیکد بسته می‌شود، مسیرها و دستورها سالم می‌مانند، و پیوندها قابل کلیک نوشته می‌شوند. بسته‌ی راهنمای کامل هم برای اشتراک‌گذاری مستقیم همراهِ آن است.

**نصب (یک خط):**

```bash
curl -fsSL https://raw.githubusercontent.com/wedontstay/Android_Opencode_Tuning/main/install.sh | bash -s -- rtl-chat
```

📄 [راهنمای کامل](setups/rtl-chat/README.md) · [بسته‌ی قابل اشتراک](setups/rtl-chat/RTL-CHAT-PACK.md)

---

## 🗂 ساختار ریپو (برای آیتم‌های آینده)

```
Android_Opencode_Tuning/
├── install.sh              ← نصاب عمومی: bash install.sh <item-id> [options]
├── skills/                 ← اسکیل‌های ایجنت (قابل بارگذاری در OpenCode / Claude Code)
│   └── <item-id>/
│       ├── SKILL.md        ← بدنه‌ی اسکیل (frontmatter: name + description)
│       └── …               ← فایل‌های جانبی اختیاری (scripts/، references/، …)
├── setups/                 ← ابزارها و ستاپ‌های آماده‌ی اجرا برای OpenCode
│   └── <item-id>/
│       ├── install.sh      ← الزامی؛ نصاب عمومی همین را اجرا می‌کند
│       └── …               ← bin/، lib/، dist/ و…
└── strategies/             ← راهنماهای متنی/پرومپت (نصب ندارند؛ فقط لینک مستقیم)
    └── <item-id>.md
```

**قانون افزودن آیتم جدید** — بدون هیچ تغییری در نصاب عمومی:

1. پوشه (یا فایل) را با یک **id یکتای kebab-case** در دسته‌ی درست بسازید: `skills/<id>/SKILL.md` یا `setups/<id>/install.sh`.
2. برای اسکیل، در frontmatter فیلدهای `name` و `description` را بنویسید (OpenCode اسکیل را از روی `description` به ایجنت معرفی می‌کند).
3. برای ستاپ، `install.sh` باید **idempotent** باشد (اجرای دوباره امن باشد).
4. یک `README.md` کوتاه فارسی داخل پوشه‌ی آیتم بگذارید و سطر آن را به جدول «فهرست» بالا اضافه کنید.
5. لینک اختصاصی آیتم همین‌جا ثبت می‌شود: `https://github.com/wedontstay/Android_Opencode_Tuning/tree/main/skills/<id>`

نصاب عمومی (`install.sh`) ابتدا `setups/<id>/install.sh` را می‌گردد (نصب کامل)، و اگر نبود `skills/<id>/SKILL.md` را نصب می‌کند — پس یک آیتم می‌تواند هم ستاپ داشته باشد و هم اسکیل، بدون تداخل.

---

## English

**SHΞN™ Android OpenCode Tuning** is a curated hub of skills, setups and strategies for running OpenCode on Android/Termux — no PC, no Android Studio required. Every item is independent and installs with one line:

```bash
curl -fsSL https://raw.githubusercontent.com/wedontstay/Android_Opencode_Tuning/main/install.sh | bash -s -- <item-id>
```

| Item | Type | What it does |
|---|---|---|
| [`portable-android-build`](skills/portable-android-build/) | Skill | Full Android app pipeline (Kotlin + Compose) with no local SDK: push via the GitHub API, build signed release APKs on GitHub Actions, publish versioned GitHub Releases |
| [`keybank`](setups/keybank/) | Setup + Skill | Local rotating API key-bank for OpenCode — automatic failover on 429/401/402/403/5xx with real SSE streaming and per-(key, model) cooldown |
| [`rtl-chat`](setups/rtl-chat/) | Setup | Fixes mixed Persian/English and code rendering in OpenCode chat via a global `AGENTS.md` writing rule (Unicode RLE/PDF) + a shareable guide |

**Install options for skills:** `--claude` (install to `~/.claude/skills`, read by Claude Code and OpenCode), `--project` (install to `./.opencode/skills`). Setup items forward their own options (e.g. `--yes`).

**Repository layout:** `skills/<id>/SKILL.md` (agent skills) · `setups/<id>/install.sh` (runnable tools) · `strategies/<id>.md` (guides shared by link). To add a new item, create its folder with a unique kebab-case id — the master installer picks it up automatically.

---

<div align="center">

**SHΞN™ · Android OpenCode Tuning**
Strategist: SHΞЯVIN™ · © 2026 SHΞЯVIN™ — SHΞN™. All rights reserved.

☬Exclusive SHΞN™ made

</div>
