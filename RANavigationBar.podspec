Pod::Spec.new do |s|
  s.name             = 'RANavigationBar'
  s.version          = '0.1.0'
  s.summary          = 'Highly customizable UIKit navigation chrome with optional Liquid Glass mode.'
  s.description      = <<-DESC
    RANavigationBar provides configurable UIKit navigation chrome (height, style, Liquid Glass).
    Off keeps classic opaque STATUS+44 and flat buttons; On/System on iOS 26+ uses UIGlassEffect
    and glass capsule bar buttons. Objective-C core; use RANavigationBarSwift via SPM for Swift helpers.
  DESC
  s.homepage         = 'https://github.com/rebornace/RANavigationBar'
  s.license          = { :type => 'MIT', :file => 'LICENSE' }
  s.author           = { 'RebornAce' => 'https://github.com/rebornace' }
  s.source           = { :git => 'https://github.com/rebornace/RANavigationBar.git', :tag => s.version.to_s }
  s.ios.deployment_target = '13.0'
  s.requires_arc     = true
  s.source_files     = 'Sources/RANavigationBar/**/*.{h,m}'
  s.exclude_files    = 'Sources/RANavigationBar/include/module.modulemap'
  s.public_header_files = 'Sources/RANavigationBar/include/**/*.h'
  s.resource_bundles = {
    'RANavigationBar' => ['Sources/RANavigationBar/Resources/**/*']
  }
  s.frameworks       = 'UIKit'
end
