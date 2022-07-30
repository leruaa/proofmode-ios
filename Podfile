platform :ios, '13'
use_frameworks!

post_install do |installer|
  installer.pods_project.targets.each do |target|
    target.build_configurations.each do |config|
      config.build_settings['ENABLE_BITCODE'] = 'NO'
    end
  end
end

target 'Proofmode' do
  pod 'ObjectivePGP', :git => 'https://github.com/krzyzanowskim/ObjectivePGP.git', :commit => '0867be87'
  pod 'ZIPFoundation', '~> 0.9'
  pod 'Gomobile-IPFS-Core', :path => 'libraries/Gomobile-IPFS-Core/'
end
