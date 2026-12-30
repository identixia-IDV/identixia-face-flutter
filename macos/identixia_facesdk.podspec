Pod::Spec.new do |s|
  s.name = 'identixia_facesdk'
  s.version = '2.0.4'
  s.summary = 'Identixia Face SDK for Flutter'
  s.homepage = 'https://identixia.com'
  s.license = { :type => 'Commercial' }
  s.author = { 'Identixia' => 'contact@identixia.com' }
  s.source = { :path => '.' }
  s.source_files = 'Classes/**/*'
  s.dependency 'FlutterMacOS'
  s.platform = :osx, '10.15'
  s.pod_target_xcconfig = { 'DEFINES_MODULE' => 'YES' }
  s.swift_version = '5.0'
end
