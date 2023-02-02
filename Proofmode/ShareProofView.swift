//
//  ShareProofView.swift
//  Proofmode
//
//  Created by N-Pex on 2020-07-24.
//

import SwiftUI
import Photos
import ZIPFoundation
import LibProofMode

struct ShareProofView: View {
    @Environment(\.presentationMode) var mode: Binding<PresentationMode>
    @EnvironmentObject<MediaItemCollection> var mediaItems: MediaItemCollection
    @State var showBasicInfo = false
    @State var showRobustInfo = false
    @State var sendMedia = true
    @State var showShareSheet = false
    @State var showIPFSShare = false
    @State var itemsToShare:[Any]? = nil {
        didSet {
            showShareSheet = itemsToShare?.count ?? 0 > 0
        }
    }
    @State var itemsToShareToIPFS:[Any]? = nil {
        didSet {
            showIPFSShare = itemsToShareToIPFS?.count ?? 0 > 0
        }
    }
    
    var body: some View {
        ZStack {
            VStack(alignment: .center, spacing: 15) {
                Text("Proof found! Choose what level of proof to share.")
                    .font(.custom(Font.titleFont, size: 21))
                    .fontWeight(.bold)
                    .foregroundColor(Color("colorDarkGray"))
                    .multilineTextAlignment(.center)
                
                Image("ic_basic")
                
                Text("Basic")
                    .font(Font.custom(Font.titleFont, size: 13).smallCaps())
                    .fontWeight(.bold)
                    .foregroundColor(.black)
                    .multilineTextAlignment(.center)
                
                ZStack(alignment: .bottomTrailing) {
                    Text("Shares a fingerprint of your media to establish that it exists.")
                        .font(.custom(Font.bodyFont, size: 13))
                        .fontWeight(.regular)
                        .foregroundColor(.black)
                        .multilineTextAlignment(.center)
                    Button(action: {
                        withAnimation {
                            self.showBasicInfo = true
                        }
                    }) {
                        Image("ic_info")
                    }.foregroundColor(Color("colorAccent"))
                }
                
                Button(action: {
                    self.shareBasic(self.mediaItems)
                }) {
                    Text("Share basic")
                        .font(Font.system(size: 13).smallCaps())
                        .foregroundColor(.black)
                        .padding(8)
                        .overlay(
                            RoundedRectangle(cornerRadius: 15)
                                .stroke(Color.black, lineWidth: 2)
                                .frame(height: 30)
                        )
                }.frame(height: 30)
                
                Image("ic_robust")
                
                Text("Robust")
                    .font(Font.custom(Font.titleFont, size: 13).smallCaps())
                    .fontWeight(.bold)
                    .foregroundColor(.black)
                    .multilineTextAlignment(.center)
                
                ZStack(alignment: .bottomTrailing) {
                    Text("Shares everything that you\'ve enabled ProofMode to capture in a cryptographically signed file.")
                        .font(.custom(Font.bodyFont, size: 13))
                        .fontWeight(.regular)
                        .foregroundColor(.black)
                        .multilineTextAlignment(.center)
                    Button(action: {
                        self.showRobustInfo = true
                    }) {
                        Image("ic_info")
                    }.foregroundColor(Color("colorAccent"))
                }
                
                HStack {
                    Button(action: {
                        self.shareRobust(self.mediaItems)
                    }) {
                        Text("Share robust")
                            .font(Font.system(size: 13).smallCaps())
                            .foregroundColor(.black)
                            .padding(8)
                            .overlay(
                                RoundedRectangle(cornerRadius: 15)
                                    .stroke(Color.black, lineWidth: 2)
                                    .frame(height: 30)
                            )
                    }.frame(height: 30)
                    
                    Button(action: {
                        self.shareToIPFS(self.mediaItems)
                    }) {
                        Text("Share to IPFS")
                            .font(Font.system(size: 13).smallCaps())
                            .foregroundColor(.black)
                            .padding(8)
                            .overlay(
                                RoundedRectangle(cornerRadius: 15)
                                    .stroke(Color.black, lineWidth: 2)
                                    .frame(height: 30)
                            )
                    }.frame(height: 30)
                }
            }
            .padding()
            .scrollable()
            
            // Basic info dialog
            if self.showBasicInfo {
                ZStack {
                    Color.black.opacity(0.4)
                        .edgesIgnoringSafeArea(.vertical)
                        .onTapGesture {
                            withAnimation {
                                self.showBasicInfo = false
                            }
                        }
                    
                    VStack(spacing: 8) {
                        Image("ic_basic")
                        
                        Text("Basic")
                            .font(Font.custom(Font.titleFont, size: 13).smallCaps())
                            .fontWeight(.bold)
                            .foregroundColor(.black)
                            .multilineTextAlignment(.center)
                        
                        Text("Shares a fingerprint of your media to establish that it exists.")
                            .font(.custom(Font.bodyFont, size: 13))
                            .fontWeight(.regular)
                            .foregroundColor(.black)
                            .multilineTextAlignment(.center)
                        
                        Text("• Doesn’t include personal info\n• No trust is needed\n• Short enough to send in a text")
                            .font(.custom(Font.bodyFont, size: 13))
                            .fontWeight(.regular)
                            .italic()
                            .foregroundColor(.black)
                            .multilineTextAlignment(.leading)
                        
                        Button(action: {
                            withAnimation {
                                self.showBasicInfo = false
                            }
                        }) {
                            Text("Got it")
                                .font(Font.system(size: 13).smallCaps())
                                .foregroundColor(.black)
                                .padding(8)
                        }.frame(height: 30)
                    }
                    .padding()
                    .frame(width: 300)
                    .background(Color.white)
                    .cornerRadius(20).shadow(radius: 20)
                }
            }
            
            // Robust info dialog
            if showRobustInfo {
                ZStack {
                    Color.black.opacity(0.4)
                        .edgesIgnoringSafeArea(.vertical)
                        .onTapGesture {
                            withAnimation {
                                self.showRobustInfo = false
                            }
                        }
                    
                    VStack(spacing: 8) {
                        Image("ic_robust")
                        
                        Text("Robust")
                            .font(Font.custom(Font.titleFont, size: 13).smallCaps())
                            .fontWeight(.bold)
                            .foregroundColor(.black)
                            .multilineTextAlignment(.center)
                        
                        Text("Shares everything that you\'ve enabled ProofMode to capture in a cryptographically signed file.")
                            .font(.custom(Font.bodyFont, size: 13))
                            .fontWeight(.regular)
                            .foregroundColor(.black)
                            .multilineTextAlignment(.center)
                        
                        Text("• Reveals personal identifying info\n• Share with someone you trust\n• Requires internet access\n• Shares .csv file with data, PGP, and unique fingerprint")
                            .font(.custom(Font.bodyFont, size: 13))
                            .fontWeight(.regular)
                            .italic()
                            .foregroundColor(.black)
                            .multilineTextAlignment(.leading)
                        
                        HStack {
                            Button(action: {
                                withAnimation {
                                    self.sendMedia.toggle()
                                }
                            }) {
                                if sendMedia {
                                    Image(systemName: "checkmark.square.fill").foregroundColor(Color("colorAccent"))
                                } else {
                                    Image(systemName: "square").foregroundColor(.black)
                                }
                            }
                            Text("Share media with proof")
                                .font(.custom(Font.bodyFont, size: 13))
                                .fontWeight(.regular)
                                .foregroundColor(.black)
                                .multilineTextAlignment(.leading)
                        }
                        
                        Button(action: {
                            withAnimation {
                                self.showRobustInfo = false
                            }
                        }) {
                            Text("Got it")
                                .font(Font.system(size: 13).smallCaps())
                                .foregroundColor(.black)
                                .padding(8)
                        }.frame(height: 30)
                    }
                    .padding()
                    .frame(width: 300)
                    .background(Color.white)
                    .cornerRadius(20).shadow(radius: 20)
                }
            }
            
        }
        .sheet(isPresented: $showShareSheet) {
            ShareSheet(sharedItems: $itemsToShare) { success in
                //TODO - dismiss view here? self.mode.wrappedValue.dismiss()
                itemsToShare = nil
            }
        }
        .fullScreenCover(isPresented: $showIPFSShare) {
            NavigationView {
                ShareIPFSSheet(sharedItems: $itemsToShareToIPFS) { success in
                    //TODO - dismiss view here? self.mode.wrappedValue.dismiss()
                    itemsToShareToIPFS = nil
                }
            }
        }
        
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
                    .tint(Color.black)
            }
            
        }
        )
    }
    
    func shareBasic(_ mediaItems:MediaItemCollection) {
        var toShare:[Any] = []
        for mediaItem in mediaItems.mediaItems {
            toShare.append(basicShareItem(mediaItem))
        }
        itemsToShare = toShare
    }
    
    func shareToIPFS(_ mediaItems:MediaItemCollection) {
        itemsToShareToIPFS = robustShareItems(mediaItems)
    }
    
    func shareRobust(_ mediaItems:MediaItemCollection) {
        itemsToShare = robustShareItems(mediaItems)
    }
    
    func robustShareItems(_ mediaItems:MediaItemCollection) -> [Any] {
        var toShare:[Any] = []
        
        let fileManager = FileManager.default
        let urls = fileManager.urls(for: .cachesDirectory, in: .userDomainMask)
        let cachesDirectoryUrl = urls[0]
        
        let dateFormatter = DateFormatter()
        dateFormatter.dateFormat = "yyyy-MM-dd-HH-mm-ssz"
        let fingerprint = Proof.shared.publicKeyFingerprint()
        let destinationURL = cachesDirectoryUrl.appendingPathComponent("proofmode-\(fingerprint ?? "")-\(dateFormatter.string(from: Date())).zip")
        if fileManager.fileExists(atPath: destinationURL.path) {
            // Zip exists
            print("Zip already exists, use that so we get same hash!")
            toShare.append(destinationURL as Any)
        } else {
            do {
                let archive = Archive(url: destinationURL, accessMode: .create)
                toShare.append(destinationURL as Any)
                
                var batchProof:[String] = []
                
                for mediaItem in mediaItems.mediaItems {
                    //toShare.append(basicShareItem(mediaItem))
                    if let hash = mediaItem.mediaItemHash, let imageFolder = Proof.shared.proofFolder(for: hash) {
                        let files = try fileManager.contentsOfDirectory(at: imageFolder, includingPropertiesForKeys: [])
                        for file in files {
                            try archive?.addEntry(with: file.lastPathComponent, fileURL: file)
                            if mediaItems.mediaItems.count > 1, file.lastPathComponent.hasSuffix(".csv") {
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
            } catch {
                print("Failed to create zip:\(error)")
            }
        }
        return toShare
    }
    
    func basicShareItem(_ mediaItem: MediaItem) -> String {
        return "\(mediaItem.filenameOrDefault) was last modified at \(mediaItem.modified ?? "<>") and has a SHA-256 hash of \(mediaItem.mediaItemHash ?? "<>")"
    }
    
    func shareDone(success: Bool) -> Void {
        print("shareDone \(success)")
    }
}

struct ShareProofView_Previews: PreviewProvider {
    static var previews: some View {
        ShareProofView()
    }
}
