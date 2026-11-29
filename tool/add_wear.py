#!/usr/bin/env python3
"""Wear OS saat uygulamasını (pilot) `flutter create` ile oluşturulan android
projesine ekler. Yalnız .github/workflows/wear.yml çalıştırır; telefon
derlemesi (ci.yml, play.yml) bu betiği çağırmaz, telefon APK'sı değişmez.

    python tool/add_wear.py            # android/wear modülü (ayrı APK)
    python tool/add_wear.py --phone    # + telefona saat köprüsü (WearBridge)

* android/wear: wear/ klasörünün kopyası; uygulama kimliği telefonla aynı
  (Data Layer eşleşmesi ve Play'de aynı uygulamanın Wear OS sürümü).
* settings.gradle(.kts): include(":wear").
* --phone: WearBridge.java (ContentProvider) + play-services-wearable bağımlılığı
  + bildirimde (manifest) sağlayıcı. Yalnız saat pilotu açık derlemelerde.
Her adım idempotenttir.
"""
import os
import re
import shutil
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
AND = os.path.join(ROOT, "android")
WEARABLE = "com.google.android.gms:play-services-wearable:19.0.0"


def read(p):
    with open(p, encoding="utf-8") as f:
        return f.read()


def write(p, s):
    with open(p, "w", encoding="utf-8") as f:
        f.write(s)


def app_gradle():
    for n in ("build.gradle.kts", "build.gradle"):
        p = os.path.join(AND, "app", n)
        if os.path.exists(p):
            return p
    sys.exit("android/app/build.gradle(.kts) yok: önce flutter create")


def application_id():
    s = read(app_gradle())
    m = re.search(r'applicationId\s*=?\s*"([^"]+)"', s)
    if not m:
        sys.exit("applicationId bulunamadı")
    return m.group(1)


def wear_module():
    dst = os.path.join(AND, "wear")
    shutil.rmtree(dst, ignore_errors=True)
    shutil.copytree(os.path.join(ROOT, "wear"), dst, ignore=shutil.ignore_patterns("phone"))
    g = os.path.join(dst, "build.gradle.kts")
    write(g, read(g).replace('"APPLICATION_ID"', '"%s"' % application_id()))
    for n in ("settings.gradle.kts", "settings.gradle"):
        p = os.path.join(AND, n)
        if not os.path.exists(p):
            continue
        s = read(p)
        if '":wear"' not in s and "':wear'" not in s:
            s = s.rstrip() + ('\ninclude(":wear")\n' if n.endswith(".kts") else "\ninclude ':wear'\n")
            write(p, s)
        return
    sys.exit("android/settings.gradle(.kts) yok")


def phone_bridge():
    src = os.path.join(ROOT, "wear", "phone", "WearBridge.java")
    dst_dir = os.path.join(AND, "app", "src", "main", "java", "com", "gamestudio100", "kisisel", "bridge")
    os.makedirs(dst_dir, exist_ok=True)
    shutil.copy(src, os.path.join(dst_dir, "WearBridge.java"))
    g = app_gradle()
    s = read(g)
    if WEARABLE not in s:
        dep = 'implementation("%s")' % WEARABLE if g.endswith(".kts") else "implementation '%s'" % WEARABLE
        if re.search(r"^dependencies\s*\{", s, re.M):
            s = re.sub(r"^dependencies\s*\{", "dependencies {\n    %s" % dep, s, count=1, flags=re.M)
        else:
            s = s.rstrip() + "\n\ndependencies {\n    %s\n}\n" % dep
        write(g, s)
    m = os.path.join(AND, "app", "src", "main", "AndroidManifest.xml")
    s = read(m)
    if "WearBridge" not in s:
        prov = (
            '        <provider android:name="com.gamestudio100.kisisel.bridge.WearBridge"\n'
            '            android:authorities="${applicationId}.wearbridge" android:exported="false" />\n'
        )
        s = s.replace("</application>", prov + "    </application>", 1)
        write(m, s)


if __name__ == "__main__":
    wear_module()
    if "--phone" in sys.argv:
        phone_bridge()
    print("Wear OS modülü eklendi: %s%s" % (application_id(), " (+ telefon köprüsü)" if "--phone" in sys.argv else ""))
