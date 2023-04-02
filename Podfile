platform :ios, '15'
use_frameworks!

post_install do |installer|
  installer.pods_project.targets.each do |target|
    target.build_configurations.each do |config|
      config.build_settings['ENABLE_BITCODE'] = 'NO'
    end
  end
end

target 'Proofmode' do
  pod 'ObjectivePGP', '~> 0.99'
  pod 'ZIPFoundation', '~> 0.9'
  pod 'DeviceKit', '~> 4.0'
  pod 'CameraManager', '~> 5.1'
  pod 'LibProofMode', :git => 'https://gitlab.com/guardianproject/proofmode/libproofmode-ios.git', :commit => 'c8676299'
end

target 'ShareExtension' do
  pod 'LibProofMode', :git => 'https://gitlab.com/guardianproject/proofmode/libproofmode-ios.git', :commit => 'c8676299'
end

target 'ProofmodeTests' do
  pod 'LibProofMode', :git => 'https://gitlab.com/guardianproject/proofmode/libproofmode-ios.git', :commit => 'c8676299'
end
