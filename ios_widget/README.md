# iOS ana ekran widget'ları (WidgetKit)

Android'de widget'lar uygulamayla birlikte gelir (kisisel-motoru eklentisi).
iOS'ta widget'lar ayrı bir **uzantı hedefi** ister ve bu hedef, Apple
Developer hesabında **App Group** açılmadan imzalanamaz. Bu yüzden kaynaklar
hazırdır, hedef isteğe bağlı eklenir.

## İçerik
- `KisiselWidgets/KisiselWidgets.swift` – 5 widget (saat, tarih, geri sayım,
  not, pil). Uygulamadaki panonun her türünün ilk kutucuğunu, aynı renklerle gösterir.
- `KisiselWidgets/<dil>.lproj/Localizable.strings` – 33 dilde widget adları
  (`proto/apps/kisisel/mkios_widget.py` üretir).
- `Info.plist`, `KisiselWidgets.entitlements`, `../Runner.entitlements` – App Group
  `group.com.gamestudio100.kisisel` (Dart: `kIosAppGroup`).

## Açmak için
1. Apple Developer → Identifiers: uygulama kimliği ve
   `<uygulama kimliği>.KisiselWidgets` için **App Groups** yeteneğini açın,
   `group.com.gamestudio100.kisisel` grubunu ikisine de ekleyin.
2. GitHub → Settings → Variables → `KISISEL_IOS_WIDGET` = `1`.
   iOS iş akışı `tool/add_ios_widget.rb` ile hedefi otomatik ekler.
   (Elle: `gem install xcodeproj && ruby tool/add_ios_widget.rb`, ya da Xcode'da
   File → New → Target → Widget Extension ve bu klasördeki dosyalar.)
3. Uygulama, widget aracı açıldığında ve pano değiştiğinde verileri
   `HomeWidget.saveWidgetData` ile yazar, `KisiselWidgets.<tür>` widget'larını yeniler.

## Apple Watch (pilot)
`ios_watch/`: watchOS 9+ saat uygulaması (`KisiselWatch`) ve komplikasyonlar
(`KisiselWatchWidgets`: köşe, daire, dikdörtgen, satır) — sıradaki namaz vakti
ve günün bulmacası. iPhone, widget verisini (App Group `w_prayer`, `w_puzzle`)
WatchConnectivity ile saate gönderir (`ios_watch/Runner/WatchBridge.swift`);
saat aynı App Group adıyla kendi tarafında saklar, komplikasyonlar oradan okur.

Açmak için (widget uzantısı açık olmalı):
1. Apple Developer → Identifiers: `<uygulama kimliği>.watchkitapp` ve
   `<uygulama kimliği>.watchkitapp.KisiselWatchWidgets` kimliklerini oluşturup
   ikisine de App Groups → `group.com.gamestudio100.kisisel` ekleyin.
2. GitHub → Settings → Variables → `KISISEL_WATCH` = `1`. ios.yml
   `tool/add_watch.rb` ile hedefleri ekler; `.github/workflows/watch.yml` imzasız
   derlemeyi denetler. TestFlight iş akışında imzalama profilleri bu iki kimlik
   için de tanımlanmalıdır.
