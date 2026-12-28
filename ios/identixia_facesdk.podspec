Pod::Spec.new do |s|
  s.name = 'identixia_facesdk'
  s.version = '2.0.3'
  s.summary = 'Identixia Face SDK for Flutter'
  s.homepage = 'https://identixia.com'
  s.license = { :type => 'Commercial' }
  s.author = { 'Identixia' => 'contact@identixia.com' }
  s.source = { :path => '.' }
  s.source_files = 'Classes/**/*.swift'
  s.dependency 'Flutter'
  s.ios.deployment_target = '16.0'
  s.swift_version = '5.0'
  s.vendored_frameworks = 'Frameworks/IdentixiaFaceSDK.xcframework'
  s.pod_target_xcconfig = { 'DEFINES_MODULE' => 'YES' }
end
