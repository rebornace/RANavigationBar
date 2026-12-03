Pod::Spec.new do |s|
  s.name             = 'RANavigationBar'
  s.version          = '0.1.0'
  s.summary          = 'Highly customizable UIKit navigation chrome with optional Liquid Glass mode.'
  s.description      = <<-DESC
    RANavigationBar provides a custom STATUS+44 (configurable) navigation chrome for UIKit,
    with style customization and an optional Liquid Glass mode for iOS 26+.
    Objective-C core; Swift-friendly wrapper available.
  DESC
  s.homepage         = 'https://github.com/rebornace/RANavigationBar'
  s.license          = { :type => 'MIT', :file => 'LICENSE' }
  s.author           = { 'RebornAce' => 'https://github.com/rebornace' }
  s.source           = { :git => 'https://github.com/rebornace/RANavigationBar.git', :tag => s.version.to_s }
  s.ios.deployment_target = '13.0'
  s.requires_arc     = true
  s.source_files     = 'Sources/RANavigationBar/**/*.{h,m}'
  s.public_header_files = 'Sources/RANavigationBar/include/*.h'
  s.frameworks       = 'UIKit'
end
