//
//  BundleItemsView.swift
//  Proofmode
//
//  Created by N-Pex on 2023-03-30.
//


import SwiftUI
import Photos
import LibProofMode
import AppTrackingTransparency
import ZIPFoundation

struct BundleItemsView: View {
    @Environment(\.presentationMode) var mode: Binding<PresentationMode>
    @Environment(\.selectedAssets) var selectedAssets: [CameraItem]
    
    @State var operationText: String = ""
    @State var statusText: String = ""

    @State var sendMedia: Bool = true
    var onBundlingDone: ((Any, String) -> Void)
    var onBundlingFailed: (() -> Void)

    var body: some View {
        VStack(alignment: .center, spacing: 15) {
            Text(operationText)
                .font(.custom(Font.titleFont, size: 21))
                .fontWeight(.bold)
                .foregroundColor(Color("colorDarkGray"))
                .multilineTextAlignment(.center)
                .padding()
            ProgressView()
                .progressViewStyle(CircularProgressViewStyle())
            Text(statusText)
                .font(.custom(Font.bodyFont, size: 15))
                .fontWeight(.bold)
                .foregroundColor(Color("colorDarkGray"))
                .multilineTextAlignment(.center)
                .padding()
        }.padding(EdgeInsets(top: 10, leading: 0, bottom: 60, trailing: 0))
            .navigationBarBackButtonHidden(true)
            .navigationBarItems(trailing:
                                    HStack {
                Button(action: {
                    withAnimation {
                        self.mode.wrappedValue.dismiss()
                    }
                }) {
                    Image(systemName: "xmark")
                        .imageScale(.large)
                }
                
            }
            )
            .onAppear {
                processItems()
            }
    }
    
    func processItems() {
        operationText = "Generating Proof"
        statusText = ""
        let unprocessedItems = self.selectedAssets.filter({ !$0.hasProof })
        if unprocessedItems.count > 0 {
            // If deviceID setting is "on" but we have no permission, ask!
            // TODO -  Move this!
//            if Settings.shared.optionPhone, ATTrackingManager.trackingAuthorizationStatus == .notDetermined {
//                ATTrackingManager.requestTrackingAuthorization { status in
//                    DispatchQueue.main.async {
//                        if status != .authorized {
//                            Settings.shared.optionPhone = false
//                        }
//                        processItems() // Iterate back, without option phone
//                    }
//                }
//                return
//            }
            var countDone = 0
            for item in unprocessedItems {
                if !item.isGeneratingProof {
                    // If not already generating proof
                    item.forceGenerateProof = false
                    Proof.shared.process(mediaItem: item, options: Settings.shared.toProofGenerationOptions()) { _ in
                        countDone += 1
                        statusText = "\(countDone) of \(self.selectedAssets.count)"
                    }
                }
            }
            Proof.shared.whenDone {
                // When done means the proof generation quque is empty = all newly processed and those that
                // were already in "isGeneratingProof" are done now.
                proofBuilt()
            }
        } else {
            DispatchQueue.main.async {
                proofBuilt()
            }
        }
    }
    
    func proofBuilt() {
        operationText = "Bundling files"
        statusText = ""
        DispatchQueue.global(qos: .userInitiated).async {
            if let item = self.robustShareItems() {
                DispatchQueue.main.async {
                    self.onBundlingDone(item.0, item.1)
                }
            } else {
                DispatchQueue.main.async {
                    self.onBundlingFailed()
                }
            }
        }
    }
    
    func robustShareItems() -> (URL, String)? {
        let fileManager = FileManager.default
        let urls = fileManager.urls(for: .documentDirectory, in: .userDomainMask)
        let directoryUrl = urls[0]
        
        let dateFormatter = DateFormatter()
        dateFormatter.dateFormat = "yyyy-MM-dd-HH-mm-ssz"
        let fingerprint = Proof.shared.publicKeyFingerprint()
        let fileName = "proofmode-\(fingerprint ?? "")-\(dateFormatter.string(from: Date())).zip"
        let destinationURL = directoryUrl.appendingPathComponent(fileName)
        if fileManager.fileExists(atPath: destinationURL.path) {
            // Zip exists
            print("Zip already exists, use that so we get same hash!")
            return (destinationURL, fileName)
        } else {
            do {
                let archive = Archive(url: destinationURL, accessMode: .create)
                
                var batchProof:[String] = []
                
                for mediaItem in self.selectedAssets {
                    if let proofFolder = Proof.shared.proofFolder(for: mediaItem) {
                        let files = try fileManager.contentsOfDirectory(at: proofFolder, includingPropertiesForKeys: [])
                        for file in files {
                            try archive?.addEntry(with: file.lastPathComponent, fileURL: file)
                            if self.selectedAssets.count > 1, file.lastPathComponent.hasSuffix(".csv") {
                                do {
                                    // Add CSV data line to batch proof
                                    let data = try String(contentsOf: file, encoding: .utf8)
                                    let lines = data.components(separatedBy: .newlines)
                                    if batchProof.isEmpty, lines.count > 0 {
                                        // Get header line from proof
                                        batchProof.append(lines[0])
                                    }
                                    if (lines.count > 1) {
                                        batchProof.append(lines[1])
                                    }
                                } catch {
                                    print(error)
                                }
                            }
                        }
                    }
                    
                    // Send original image as well?
                    if sendMedia, let data = mediaItem.data, data.count > 0 {
                        try archive?.addEntry(with: mediaItem.filenameOrDefault, type: .file, uncompressedSize: Int64(data.count), modificationDate: mediaItem.modifiedDate ?? Date(), permissions: nil, compressionMethod: .none, bufferSize: data.count, progress: nil, provider: { (position: Int64, size: Int) in
                            return data.subdata(in: Data.Index(position)..<(Int(position) + size))
                        })
                    }
                }
                
                // Have we generated batch proof?
                if batchProof.count > 0 {
                    let fileName = "\(1000 * Date().timeIntervalSince1970)batchproof.csv"
                    if let data = batchProof.joined(separator: "\n").data(using: .utf8) {
                        try archive?.addEntry(with: fileName, type: .file, uncompressedSize: Int64(data.count), modificationDate: Date(), permissions: nil, compressionMethod: .none, bufferSize: data.count, progress: nil, provider: { (position: Int64, size: Int) in
                            return data.subdata(in: Data.Index(position)..<(Int(position) + size))
                        })
                    }
                }
                
                // Send public key
                if let key = Proof.shared.getPublicKeyString() {
                    let data = Data(key.utf8)
                    try archive?.addEntry(with: "pubkey.asc", type: .file, uncompressedSize: Int64(data.count), modificationDate: Date(), permissions: nil, compressionMethod: .none, bufferSize: data.count, progress: nil, provider: { (position: Int64, size: Int) in
                        return data.subdata(in: Data.Index(position)..<(Int(position) + size))
                    })
                }
                
                if let res = Bundle.main.url(forResource: "HowToVerifyProofData", withExtension: "txt") {
                    let data = try Data(contentsOf: res)
                    try archive?.addEntry(with: "HowToVerifyProofData.txt", type: .file, uncompressedSize: Int64(data.count), modificationDate: Date(), permissions: nil, compressionMethod: .none, bufferSize: data.count, progress: nil, provider: { (position: Int64, size: Int) in
                        return data.subdata(in: Data.Index(position)..<(Int(position) + size))
                    })
                }
                return (destinationURL, fileName)
            } catch {
                print("Failed to create zip:\(error)")
            }
        }
        return nil
    }
}

struct BundleItemsView_Previews: PreviewProvider {
    @StateObject static var currentScreenObject:CurrentScreen = CurrentScreen(defaultValue: "GenerateProofView")
    static var previews: some View {
        GenerateProofView().environmentObject(currentScreenObject)
    }
}
