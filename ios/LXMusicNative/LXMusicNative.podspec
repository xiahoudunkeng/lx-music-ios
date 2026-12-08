Pod::Spec.new do |s|
  s.name = 'LXMusicNative'
  s.version = '0.1.0'
  s.summary = 'iOS bridges for LX Music Mobile'
  s.homepage = 'https://github.com/lyswhut/lx-music-mobile'
  s.license = { :type => 'Apache-2.0', :file => '../../LICENSE' }
  s.author = 'LX Music iOS contributors'
  s.platform = :ios, '15.1'
  s.source = { :git => 'https://github.com/lyswhut/lx-music-mobile.git' }
  s.source_files = '*.{h,m}'
  s.resource_bundles = { 'LXMusicNative' => ['Resources/*'] }
  s.frameworks = 'JavaScriptCore', 'Security', 'UIKit', 'UniformTypeIdentifiers', 'CoreText', 'AVFoundation'
  s.dependency 'React-Core'
end
