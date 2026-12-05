# Apple Watch uygulaması ve komplikasyonlarını (pilot, ios_watch/) `flutter
# create` ile oluşturulan Runner projesine ekler. İsteğe bağlıdır: ios.yml'de
# vars.KISISEL_WATCH == '1' ise çalışır (App Group, Apple Developer hesabında
# saat uygulaması ve komplikasyon kimliklerine de eklenmiş olmalı; bkz.
# ios_widget/README.md). .github/workflows/watch.yml imzasız derlemeyle denetler.
#
#  * KisiselWatch: watchOS 9+ tek hedefli saat uygulaması (iPhone uygulamasına gömülü)
#  * KisiselWatchWidgets: komplikasyonlar (WidgetKit accessory aileleri)
#  * Runner: WatchBridge.swift (WatchConnectivity) ve AppDelegate'te başlatma
# Kullanım: gem install xcodeproj && ruby tool/add_watch.rb
require 'fileutils'
require 'xcodeproj'

APP = 'KisiselWatch'
EXT = 'KisiselWatchWidgets'
proj = Xcodeproj::Project.open('ios/Runner.xcodeproj')
if proj.targets.any? { |t| t.name == APP }
  puts 'Saat hedefi zaten var.'
  exit 0
end

runner = proj.targets.find { |t| t.name == 'Runner' }
app_id = runner.build_configurations.first.build_settings['PRODUCT_BUNDLE_IDENTIFIER']

[APP, EXT].each do |n|
  FileUtils.rm_rf("ios/#{n}")
  FileUtils.cp_r("ios_watch/#{n}", "ios/#{n}")
  FileUtils.cp('ios_watch/Shared.swift', "ios/#{n}/Shared.swift")
end
FileUtils.cp('ios_watch/Runner/WatchBridge.swift', 'ios/Runner/WatchBridge.swift')
# Flutter saat eşlikçisini bu anahtarın düz değerinden tanır.
plist = "ios/#{APP}/Info.plist"
File.write(plist, File.read(plist).sub('$(COMPANION_BUNDLE_ID)', app_id))
generated = proj.files.find { |f| f.path.to_s.end_with?('Generated.xcconfig') }

def add_sources(proj, target, name, swift_files)
  group = proj.main_group.new_group(name, name)
  swift_files.each { |f| group.new_file(f).tap { |r| target.add_file_references([r]) } }
  group.new_file('Info.plist')
  group.new_file("#{name}.entitlements")
  variant = group.new_variant_group('Localizable.strings')
  Dir.glob("ios/#{name}/*.lproj").sort.each do |dir|
    lang = File.basename(dir, '.lproj')
    variant.new_reference("#{lang}.lproj/Localizable.strings").tap { |r| r.name = lang }
  end
  target.resources_build_phase.add_file_reference(variant)
end

def settings(target, name, bundle_id, generated, extra = {})
  target.build_configurations.each do |c|
    c.base_configuration_reference = generated if generated
    s = c.build_settings
    s['PRODUCT_BUNDLE_IDENTIFIER'] = bundle_id
    s['PRODUCT_NAME'] = '$(TARGET_NAME)'
    s['INFOPLIST_FILE'] = "#{name}/Info.plist"
    s['CODE_SIGN_ENTITLEMENTS'] = "#{name}/#{name}.entitlements"
    s['SDKROOT'] = 'watchos'
    s['SUPPORTED_PLATFORMS'] = 'watchos watchsimulator'
    s['WATCHOS_DEPLOYMENT_TARGET'] = '9.0'
    s['TARGETED_DEVICE_FAMILY'] = '4'
    s['SWIFT_VERSION'] = '5.0'
    s['GENERATE_INFOPLIST_FILE'] = 'NO'
    s['SKIP_INSTALL'] = 'YES'
    s['ENABLE_BITCODE'] = 'NO'
    # Hedef Swift ayarlarıyla açılmadığından Debug'da DEBUG koşulu elle verilir.
    s['SWIFT_ACTIVE_COMPILATION_CONDITIONS'] = c.name == 'Debug' ? 'DEBUG' : ''
    extra.each { |k, v| s[k] = v }
  end
end

# Saat uygulaması
app = proj.new_target(:application, APP, :watchos, '9.0')
add_sources(proj, app, APP, ['KisiselWatchApp.swift', 'Shared.swift'])
settings(app, APP, "#{app_id}.watchkitapp", generated,
         'ASSETCATALOG_COMPILER_APPICON_NAME' => '',
         'LD_RUNPATH_SEARCH_PATHS' => ['$(inherited)', '@executable_path/Frameworks'])
app.add_system_framework(%w[SwiftUI WatchConnectivity WidgetKit])

# Komplikasyonlar
ext = proj.new_target(:app_extension, EXT, :watchos, '9.0')
add_sources(proj, ext, EXT, ['KisiselWatchWidgets.swift', 'Shared.swift'])
settings(ext, EXT, "#{app_id}.watchkitapp.#{EXT}", generated,
         'LD_RUNPATH_SEARCH_PATHS' => ['$(inherited)', '@executable_path/Frameworks', '@executable_path/../../Frameworks'])
ext.add_system_framework(%w[SwiftUI WidgetKit])
app.add_dependency(ext)
embed_ext = app.new_copy_files_build_phase('Embed App Extensions')
embed_ext.dst_subfolder_spec = '13' # PlugIns
embed_ext.add_file_reference(ext.product_reference).settings = { 'ATTRIBUTES' => ['RemoveHeadersOnCopy'] }

# iPhone uygulamasına göm (Watch klasörü) ve köprü
runner.add_dependency(app)
embed_watch = runner.new_copy_files_build_phase('Embed Watch Content')
embed_watch.dst_subfolder_spec = '16' # Products Directory
embed_watch.dst_path = '$(CONTENTS_FOLDER_PATH)/Watch'
embed_watch.add_file_reference(app.product_reference).settings = { 'ATTRIBUTES' => ['RemoveHeadersOnCopy'] }
# Flutter'ın "Thin Binary" betiğiyle döngüyü önlemek için kaynaklardan hemen sonra.
runner.build_phases.delete(embed_watch)
runner.build_phases.insert(runner.build_phases.index(runner.resources_build_phase) + 1, embed_watch)

runner_group = proj.main_group.children.find { |g| g.respond_to?(:path) && g.path == 'Runner' } || proj.main_group
runner_group.new_file('WatchBridge.swift').tap { |r| runner.add_file_references([r]) }
runner.add_system_framework('WatchConnectivity')

proj.save

delegate = 'ios/Runner/AppDelegate.swift'
src = File.read(delegate)
unless src.include?('WatchBridge.shared.start()')
  # Şablona göre "register(with: self)" ya da "register(with: engineBridge.pluginRegistry)".
  src = src.sub(/^(\s*)(GeneratedPluginRegistrant\.register\(with:[^\n]*\))$/) { "#{$1}#{$2}\n#{$1}WatchBridge.shared.start()" }
  File.write(delegate, src)
end
abort 'AppDelegate.swift içinde GeneratedPluginRegistrant bulunamadı' unless File.read(delegate).include?('WatchBridge.shared.start()')
puts "Saat hedefleri eklendi: #{app_id}.watchkitapp (+ #{EXT})"
