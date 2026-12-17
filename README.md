# ناجي الصحراء — Desert Survivor

لعبة نجاة وقتال موجات 2D بمحرك **Godot 4.8**، من صنع يوسف.

## الحالة
المرحلة 2 — النموذج الأساسي القابل للعب: عالم صحراوي لا نهائي وكاميرا
تتبع البطل، عقارب تطارد البطل بموجات متصاعدة، سلاح تلقائي، بلورات
خبرة، بطاقات ترقية عربية، واجهة عربية وشاشتا بداية ونهاية. تُنشر
كمسودة خاصة على PlayDrop للتجربة. الخطة في `../godot-next/PLAN.md`
والتقدم في `../godot-next/PROGRESS.md`.

## التحكم
- موبايل: عصا تحكم افتراضية عائمة — المس واسحب بأي مكان.
- كمبيوتر: WASD أو الأسهم، أو السحب بالفأرة. Esc/P للإيقاف المؤقت.
- السلاح يطلق تلقائياً على أقرب عدو؛ ركّز على الحركة والبقاء.

## البناء والفحص محلياً
على آلة محمد: Godot في `~/workspace/tools/godot/4.8-stable/` وقوالب
التصدير تحت `~/workspace/tools/godot/xdg`، فيُصدَّر بـ
`XDG_DATA_HOME=~/workspace/tools/godot/xdg godot --headless ...`.
```bash
godot --headless --path . --import
gdlint scripts/ tools/ && gdformat --check scripts/ tools/
godot --headless --path . --script res://tools/sim_test.gd   # محاكاة 3 دقائق
mkdir -p build/web
godot --headless --path . --export-release "Web" build/web/index.html
```

## الهيكل
- `scenes/` — مشاهد Godot (`.tscn`)
- `scripts/` — مدير اللعبة والبطل والعدو والمقذوف والبلورة والأرضية
  والواجهة وعصا التحكم، وقيم الموازنة في `scripts/balance.gd`
- `assets/` — خطوط وأصوات
- `tools/` — لقطات شاشة واختبار محاكاة (لا تُصدَّر مع اللعبة)
- `export_presets.cfg` — إعدادات التصدير

## الرخص
انظر `CREDITS.md` لمصدر ورخصة كل أصل خارجي. Godot نفسه برخصة MIT.

## استعادة الأصول الثنائية
الخط والأصوات ملفات ثنائية، ونسخها المشفرة نصياً محفوظة في
`assets_encoded/` حتى يبقى المستودع كاملاً. إذا نقصت بعد الاستنساخ:
```bash
python3 tools/restore_binary_assets.py
```
