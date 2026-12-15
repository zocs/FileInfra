Pod::Spec.new do |s|
  s.name = 'fileinfra_support'
  s.version = '0.1.0'
  s.summary = 'StoreKit support purchases for FileInfra.'
  s.description = s.summary
  s.homepage = 'https://github.com/zocs/FileInfra'
  s.license = { :type => 'MIT' }
  s.author = { 'zocs' => 'zocs@users.noreply.github.com' }
  s.source = { :path => '.' }
  s.source_files = 'Classes/**/*.swift'
  s.ios.dependency 'Flutter'
  s.osx.dependency 'FlutterMacOS'
  s.ios.deployment_target = '15.0'
  s.osx.deployment_target = '13.0'
  s.swift_version = '5.0'
  s.frameworks = 'StoreKit'
  s.pod_target_xcconfig = {
    'DEFINES_MODULE' => 'YES'
  }
end
