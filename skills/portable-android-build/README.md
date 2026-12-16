# portable-android-build — اسکیل ساخت اپ اندروید (SHΞN™)

اسکیل «راهنمای کامل» برای ایجنت‌های کدنویس که اپ اندروید (Kotlin + Jetpack Compose) می‌سازند،
کد را فقط از طریق GitHub REST API پوش می‌کنند و با GitHub Actions APK امضاشده تولید می‌کنند —
**بدون Android Studio و بدون هیچ SDK محلی**.

مناسب برای: mid-level / junior agents که OpenCode را روی Termux (اندروید) اجرا می‌کنند.

---

## نصب

### OpenCode (پیش‌فرض — در `~/.config/opencode/skills/`)

```bash
curl -fsSL https://raw.githubusercontent.com/wedontstay/Android_Opencode_Tuning/main/install.sh | bash -s -- portable-android-build
```

### Claude Code (در `~/.claude/skills/` — OpenCode هم این مسیر را می‌خواند)

```bash
curl -fsSL https://raw.githubusercontent.com/wedontstay/Android_Opencode_Tuning/main/install.sh | bash -s -- portable-android-build --claude
```

### فقط همین پروژه (در `./.opencode/skills/`)

```bash
curl -fsSL https://raw.githubusercontent.com/wedontstay/Android_Opencode_Tuning/main/install.sh | bash -s -- portable-android-build --project
```

---

## پیش‌نیازها

- `python3` (برای ابزار `ghx.py` که در Appendix A همین اسکیل است)
- یک توکن GitHub کلاسیک با مجوزهای `repo` + `workflow` (یا fine-grained با Contents/Workflows/Actions/Secrets/Variables RW)
- ابزار `keytool` (هر JDK) برای تولید کلید امضا — در صورت نبود، کاربر خودش تولید می‌کند (§7.5)

---

## بعد از نصب

در یک **سشن جدید** به ایجنت بگویید:

> «یک اپ اندروید بساز …»

اسکیل از روی `description` خودش معرفی و فعال می‌شود و فازهای A تا E (Intake → Bootstrap → Iterate → Release → Maintain) را اجرا می‌کند.

---

## محتوا (خلاصه)

- قالب کامل پروژه‌ی Kotlin + Compose با نسخه‌های baseline اثبات‌شده (§5, §6)
- کلید امضای دائمی در GitHub Secrets — یک‌بار ساخته، برای همیشه (update-safe) (§7)
- دو ورک‌فلو آماده: `verify.yml` (گیت کامپایل) و `release.yml` (تولید APK امضاشده + انتشار) (Appendix B, C)
- ابزار `ghx.py`: commit اتمی، tag، secret، wait، release (§15)
- نسخه‌بندی SemVer، قانون «فقط نسخه بالا می‌رود»، امنیت بروزرسانی (§9)
- استانداردهای طراحی «زیبا به‌صورت پیش‌فرض»، R8/ProGuard، دسترسی‌پذیری (§10–12)
- توکن هرگز در فایل/کامیت/چت ثبت نمی‌شود (قانون ۸ و §17)

## کپی‌رایت

© 2026 SHΞЯVIN™ — SHΞN™. اسکیل برای استفاده‌ی شخصی آزاد است؛ بازنشر یا حذف امضای سازنده بدون اجازه‌ی کتبی مجاز نیست. الگوهای کد داخل آن برای پروژه‌ی کاربر آزادند.

---

📄 [برگشت به کاتالوگ اصلی](../README.md)
