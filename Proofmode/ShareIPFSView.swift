//
//  ShareIPFSView.swift
//  Proofmode
//
//  Created by N-Pex on 02.08.2022.
//

import SwiftUI
import Core

enum PinStatus: String {
    case Unknown = "unknown"
    case Initializing = "initializing"
    case NotPinned = "notpinned"
    case Pinned = "pinned"
    case Queued = "queued"
    case Failed = "failed"
    case Pinning = "pinning"
}

class SharedCIDItem: ObservableObject {
    @Published var cid: String
    @Published var qrCodeCid: UIImage
    @Published var qrCodeLink: UIImage
    @Published var pinStatus: PinStatus
    @Published var pinRequestId: String?
    init(cid: String) {
        self.cid = cid;
        self.qrCodeCid = QrCodeImage().generateQRCode(from: "\(cid)")
        self.qrCodeLink = QrCodeImage().generateQRCode(from: "ipfs://\(cid)")
        self.pinStatus = .Unknown
        self.pinRequestId = nil
    }
    func setPinStatus(pinStatus: PinStatus) {
        self.pinStatus = pinStatus
        self.objectWillChange.send()
    }
}

class SharedCIDItems: ObservableObject {
    @Published var items: [SharedCIDItem]
    init() {
        self.items = []
    }
}

struct ShareIPFSView: View {
    let onDone: () -> Void
    let items: [Any]
    var qrCodeImage = QrCodeImage()
    @Environment(\.isPreview) var isPreview
    @Environment(\.managedObjectContext) var managedObjectContext
    
    @State var ipfs: IPFS?
    @State var peerID : String?
    @State var isUpdatingPeerCount : Bool = false
    @State var statusText: String = ""
    @State var peersText: String = ""
    @State var isPinPolling: Bool = false
    @State var addedPeers: [String] = []
    @StateObject var cidItems: SharedCIDItems = SharedCIDItems()
    
    var body: some View {
        GeometryReader { geometry in
            ZStack {
                VStack(alignment: .center, spacing: 15) {
                    
                    Text("Status")
                        .font(Font.custom(Font.titleFont, size: 13).smallCaps())
                        .fontWeight(.bold)
                        .foregroundColor(.black)
                        .multilineTextAlignment(.center)
                    
                    Text(self.statusText)
                        .font(.custom(Font.titleFont, size: 16))
                        .fontWeight(.bold)
                        .foregroundColor(Color("colorDarkGray"))
                        .multilineTextAlignment(.center)
                    
                    Text(self.peersText)
                        .font(Font.custom(Font.titleFont, size: 13))
                        .fontWeight(.regular)
                        .foregroundColor(.gray)
                        .multilineTextAlignment(.center)
                        .padding(EdgeInsets(top: 0, leading: 0, bottom: 50, trailing: 0))
                    
                    ForEach(self.cidItems.items, id: \.cid) { cidItem in
                        VStack(alignment: .center, spacing: 15) {
                            Text("CID: ")
                                .font(Font.custom(Font.titleFont, size: 13))
                                .fontWeight(.regular)
                                .foregroundColor(.gray)
                                .multilineTextAlignment(.center)
                            Text(cidItem.cid)
                                .font(Font.custom(Font.titleFont, size: 10))
                                .fontWeight(.regular)
                                .foregroundColor(.black)
                                .multilineTextAlignment(.center)
                            HStack(alignment: .top, spacing: 10) {
                                VStack(alignment: .center, spacing: 8) {
                                    Image(uiImage: cidItem.qrCodeCid)
                                        .resizable()
                                        .scaledToFit()
                                        .frame(width: 100, height: 100)
                                        .onTapGesture(count: 1) {
                                            UIPasteboard.general.string = cidItem.cid
                                        }
                                    Text("CID")
                                        .font(Font.custom(Font.titleFont, size: 13))
                                        .fontWeight(.regular)
                                        .foregroundColor(.gray)
                                        .multilineTextAlignment(.center)
                                }
                                VStack(alignment: .center, spacing: 8) {
                                    Image(uiImage: cidItem.qrCodeLink)
                                        .resizable()
                                        .scaledToFit()
                                        .frame(width: 100, height: 100)
                                        .onTapGesture(count: 1) {
                                            UIPasteboard.general.string = "ipfs://\(cidItem.cid)"
                                        }
                                    Text("Link")
                                        .font(Font.custom(Font.titleFont, size: 13))
                                        .fontWeight(.regular)
                                        .foregroundColor(.gray)
                                        .multilineTextAlignment(.center)
                                }
                            }
                            
                            if cidItem.pinStatus == .NotPinned || cidItem.pinStatus == .Failed {
                                Button(action: {
                                    self.pin(cidItem: cidItem)
                                }) {
                                    Text("Send to cloud")
                                        .font(Font.system(size: 13).smallCaps())
                                        .foregroundColor(.black)
                                        .padding(8)
                                        .overlay(
                                            RoundedRectangle(cornerRadius: 15)
                                                .stroke(Color.black, lineWidth: 2)
                                                .frame(height: 30)
                                        )
                                }.frame(height: 30)
                            } else if cidItem.pinStatus != .Unknown {
                                Text(cidItem.pinStatus.rawValue)
                            }
                            
                            if cidItem.pinStatus == .Pinned {
                                VStack(alignment: .center, spacing: 8) {
                                    Text("Shareable link:")
                                        .font(Font.custom(Font.titleFont, size: 13))
                                        .fontWeight(.regular)
                                        .foregroundColor(.gray)
                                        .multilineTextAlignment(.center)
                                    Image(uiImage: QrCodeImage().generateQRCode(from: "https://proofcheck.gpfs.link/ipfs/\(cidItem.cid)"))
                                        .resizable()
                                        .scaledToFit()
                                        .frame(width: 100, height: 100)
                                        .onTapGesture(count: 1) {
                                            UIPasteboard.general.string = "https://proofcheck.gpfs.link/ipfs/\(cidItem.cid)"
                                        }
                                    Text("https://proofcheck.gpfs.link/ipfs/\(cidItem.cid)")
                                        .font(Font.custom(Font.titleFont, size: 13))
                                        .fontWeight(.regular)
                                        .foregroundColor(.gray)
                                        .multilineTextAlignment(.center)
                                }
                            }
                        }
                    }
                }
                .frame(width: geometry.size.width, height: geometry.size.height, alignment: .top)
                .scrollable()
            }
            .frame(width: geometry.size.width, height: geometry.size.height, alignment: .center)
            .onAppear(perform: { initIPFS(); startPeerCountUpdater() })
            .onDisappear(perform: { stopPeerCountUpdater() })
        }
        .navigationBarTitle("Share via IPFS", displayMode: .inline)
        .navigationBarBackButtonHidden(true)
        .navigationBarItems(trailing:
                                HStack {
            Button(action: {
                withAnimation {
                    self.deinitIPFS()
                    self.onDone()
                }
            }) {
                Image(systemName: "xmark")
                    .imageScale(.large)
                    .tint(Color.black)
            }
            
        }
        )
        .environment(\.managedObjectContext, managedObjectContext)
    }
    
    private func initIPFS() {
        if isPreview {
            self.statusText = "IPFS Connected"
            self.peersText = "Peers found: 1"
            self.cidItems.items.append(SharedCIDItem(cid: "1234"))
            return
        }
        
        guard self.ipfs == nil else { return } // Already initialized!
        self.statusText = "Initializing IPFS..."
        DispatchQueue.global(qos: .background).async {
            var error: String?
            
            do {
                ipfs = try IPFS()
                if let ipfs = ipfs {
//                    try ipfs.setConfigKey(
//                        "Addresses", [
//                            //                            "API": "/ip4/127.0.0.1/tcp/4001",
//                            "Swarm": ["/ip4/0.0.0.0/tcp/4002","/ip6/::/tcp/4002"],
//                            "Gateway": "/ip4/127.0.0.1/tcp/9090"
//                        ]);
                    
//                    let pinDelegateNodes = [
//                        "/ip4/159.89.105.93/tcp/4001/p2p/12D3KooWDFFUTdtQroNHYLo4Z8cxBWC8HRRQDesMQkajrzjsL1fs/p2p-circuit/p2p/12D3KooWFKvvDFTcPwLgupAvMKZDhhC2tY4tW6Zu3vuSFhobCj38",
//                        "/ip4/159.89.105.93/udp/4001/quic/p2p/12D3KooWDFFUTdtQroNHYLo4Z8cxBWC8HRRQDesMQkajrzjsL1fs/p2p-circuit/p2p/12D3KooWFKvvDFTcPwLgupAvMKZDhhC2tY4tW6Zu3vuSFhobCj38",
//                        "/ip4/172.31.0.3/tcp/4001/p2p/12D3KooWFKvvDFTcPwLgupAvMKZDhhC2tY4tW6Zu3vuSFhobCj38",
//                        "/ip4/172.31.0.3/udp/4001/quic/p2p/12D3KooWFKvvDFTcPwLgupAvMKZDhhC2tY4tW6Zu3vuSFhobCj38",
//                        "/ip4/5.180.41.22/tcp/4001/p2p/12D3KooWLySX5dU5UWN65Ew6KYSbgUUyXd1Vmm6vYtrGdu2Jq27M/p2p-circuit/p2p/12D3KooWFKvvDFTcPwLgupAvMKZDhhC2tY4tW6Zu3vuSFhobCj38",
//                        "/ip4/5.180.41.22/udp/4001/quic/p2p/12D3KooWLySX5dU5UWN65Ew6KYSbgUUyXd1Vmm6vYtrGdu2Jq27M/p2p-circuit/p2p/12D3KooWFKvvDFTcPwLgupAvMKZDhhC2tY4tW6Zu3vuSFhobCj38",
//                        "/ip6/64:ff9b::5b4:2916/tcp/4001/p2p/12D3KooWLySX5dU5UWN65Ew6KYSbgUUyXd1Vmm6vYtrGdu2Jq27M/p2p-circuit/p2p/12D3KooWFKvvDFTcPwLgupAvMKZDhhC2tY4tW6Zu3vuSFhobCj38",
//                        "/ip6/64:ff9b::5b4:2916/udp/4001/quic/p2p/12D3KooWLySX5dU5UWN65Ew6KYSbgUUyXd1Vmm6vYtrGdu2Jq27M/p2p-circuit/p2p/12D3KooWFKvvDFTcPwLgupAvMKZDhhC2tY4tW6Zu3vuSFhobCj38",
//                        "/ip6/64:ff9b::9f59:695d/tcp/4001/p2p/12D3KooWDFFUTdtQroNHYLo4Z8cxBWC8HRRQDesMQkajrzjsL1fs/p2p-circuit/p2p/12D3KooWFKvvDFTcPwLgupAvMKZDhhC2tY4tW6Zu3vuSFhobCj38",
//                        "/ip6/64:ff9b::9f59:695d/udp/4001/quic/p2p/12D3KooWDFFUTdtQroNHYLo4Z8cxBWC8HRRQDesMQkajrzjsL1fs/p2p-circuit/p2p/12D3KooWFKvvDFTcPwLgupAvMKZDhhC2tY4tW6Zu3vuSFhobCj38",
//                        "/ip4/103.178.153.100/tcp/4001/p2p/12D3KooWLkUEy3MY9ftfQUMxSAyYeMkg6C8DjqRZHNBm1KAsMkC7/p2p-circuit/p2p/12D3KooWEoGhbvfp1CewTtCB3tWeaqqePTwbDAjosfqqR4Sq6n81",
//                        "/ip4/103.178.153.100/udp/4001/quic/p2p/12D3KooWLkUEy3MY9ftfQUMxSAyYeMkg6C8DjqRZHNBm1KAsMkC7/p2p-circuit/p2p/12D3KooWEoGhbvfp1CewTtCB3tWeaqqePTwbDAjosfqqR4Sq6n81",
//                        "/ip4/15.235.163.171/tcp/4001/p2p/12D3KooWAxqJJYxeBkb7EHgVV7Wv619YJ3cutZXtTiBJPZSJ2AcN/p2p-circuit/p2p/12D3KooWEoGhbvfp1CewTtCB3tWeaqqePTwbDAjosfqqR4Sq6n81",
//                        "/ip4/15.235.163.171/udp/4001/quic/p2p/12D3KooWAxqJJYxeBkb7EHgVV7Wv619YJ3cutZXtTiBJPZSJ2AcN/p2p-circuit/p2p/12D3KooWEoGhbvfp1CewTtCB3tWeaqqePTwbDAjosfqqR4Sq6n81",
//                        "/ip4/172.31.0.4/tcp/4001/p2p/12D3KooWEoGhbvfp1CewTtCB3tWeaqqePTwbDAjosfqqR4Sq6n81",
//                        "/ip4/172.31.0.4/udp/4001/quic/p2p/12D3KooWEoGhbvfp1CewTtCB3tWeaqqePTwbDAjosfqqR4Sq6n81",
//                        "/ip6/64:ff9b::67b2:9964/tcp/4001/p2p/12D3KooWLkUEy3MY9ftfQUMxSAyYeMkg6C8DjqRZHNBm1KAsMkC7/p2p-circuit/p2p/12D3KooWEoGhbvfp1CewTtCB3tWeaqqePTwbDAjosfqqR4Sq6n81",
//                        "/ip6/64:ff9b::67b2:9964/udp/4001/quic/p2p/12D3KooWLkUEy3MY9ftfQUMxSAyYeMkg6C8DjqRZHNBm1KAsMkC7/p2p-circuit/p2p/12D3KooWEoGhbvfp1CewTtCB3tWeaqqePTwbDAjosfqqR4Sq6n81",
//                        "/ip6/64:ff9b::feb:a3ab/tcp/4001/p2p/12D3KooWAxqJJYxeBkb7EHgVV7Wv619YJ3cutZXtTiBJPZSJ2AcN/p2p-circuit/p2p/12D3KooWEoGhbvfp1CewTtCB3tWeaqqePTwbDAjosfqqR4Sq6n81",
//                        "/ip6/64:ff9b::feb:a3ab/udp/4001/quic/p2p/12D3KooWAxqJJYxeBkb7EHgVV7Wv619YJ3cutZXtTiBJPZSJ2AcN/p2p-circuit/p2p/12D3KooWEoGhbvfp1CewTtCB3tWeaqqePTwbDAjosfqqR4Sq6n81",
//                        "/ip4/172.31.0.2/tcp/4001/p2p/12D3KooWSExpRphA3SVwM5TvWgp85PMLr68vkUNvrBvfscwK4kKm",
//                        "/ip4/172.31.0.2/udp/4001/quic/p2p/12D3KooWSExpRphA3SVwM5TvWgp85PMLr68vkUNvrBvfscwK4kKm",
//                        "/ip4/61.43.57.137/tcp/4001/p2p/12D3KooWGnXS8j6UQffFm8aq8YvrDFYqt2bMipF4XJpYboevvHz4/p2p-circuit/p2p/12D3KooWSExpRphA3SVwM5TvWgp85PMLr68vkUNvrBvfscwK4kKm",
//                        "/ip4/61.43.57.137/udp/4001/quic/p2p/12D3KooWGnXS8j6UQffFm8aq8YvrDFYqt2bMipF4XJpYboevvHz4/p2p-circuit/p2p/12D3KooWSExpRphA3SVwM5TvWgp85PMLr68vkUNvrBvfscwK4kKm",
//                        "/ip4/65.108.11.204/tcp/4001/p2p/12D3KooWENYtUCg6hCURZKMreMCioQNoFuucst7kibqNc9DM2Ukz/p2p-circuit/p2p/12D3KooWSExpRphA3SVwM5TvWgp85PMLr68vkUNvrBvfscwK4kKm",
//                        "/ip4/65.108.11.204/udp/4001/quic/p2p/12D3KooWENYtUCg6hCURZKMreMCioQNoFuucst7kibqNc9DM2Ukz/p2p-circuit/p2p/12D3KooWSExpRphA3SVwM5TvWgp85PMLr68vkUNvrBvfscwK4kKm"
//                    ]
//                    let bootstrapNodes = [
//                        "/ip4/100.24.5.252/tcp/4001/p2p/12D3KooWJmwZxHpXXWovxZM2GvPoTr9p5DeTvsAHGuqVkGRCtLXu/p2p-circuit/p2p/12D3KooWCqfsmnxXFBPbScLd2RAxYeRRCnJ1EDP4Q3wdhpjp73bS", "/ip4/100.24.5.252/udp/4001/quic/p2p/12D3KooWJmwZxHpXXWovxZM2GvPoTr9p5DeTvsAHGuqVkGRCtLXu/p2p-circuit/p2p/12D3KooWCqfsmnxXFBPbScLd2RAxYeRRCnJ1EDP4Q3wdhpjp73bS", "/ip4/127.0.0.1/tcp/4001/p2p/12D3KooWCqfsmnxXFBPbScLd2RAxYeRRCnJ1EDP4Q3wdhpjp73bS", "/ip4/127.0.0.1/udp/4001/quic/p2p/12D3KooWCqfsmnxXFBPbScLd2RAxYeRRCnJ1EDP4Q3wdhpjp73bS", "/ip4/172.31.0.4/tcp/4001/p2p/12D3KooWCqfsmnxXFBPbScLd2RAxYeRRCnJ1EDP4Q3wdhpjp73bS", "/ip4/172.31.0.4/udp/4001/quic/p2p/12D3KooWCqfsmnxXFBPbScLd2RAxYeRRCnJ1EDP4Q3wdhpjp73bS", "/ip4/3.16.42.100/tcp/4001/p2p/12D3KooWQ4MJwP85MGpFd34qYqEhkdQPF5GKiRGJPqwYxRSBt19g/p2p-circuit/p2p/12D3KooWCqfsmnxXFBPbScLd2RAxYeRRCnJ1EDP4Q3wdhpjp73bS", "/ip4/3.16.42.100/udp/4001/quic/p2p/12D3KooWQ4MJwP85MGpFd34qYqEhkdQPF5GKiRGJPqwYxRSBt19g/p2p-circuit/p2p/12D3KooWCqfsmnxXFBPbScLd2RAxYeRRCnJ1EDP4Q3wdhpjp73bS", "/ip6/64:ff9b::310:2a64/tcp/4001/p2p/12D3KooWQ4MJwP85MGpFd34qYqEhkdQPF5GKiRGJPqwYxRSBt19g/p2p-circuit/p2p/12D3KooWCqfsmnxXFBPbScLd2RAxYeRRCnJ1EDP4Q3wdhpjp73bS", "/ip6/64:ff9b::310:2a64/udp/4001/quic/p2p/12D3KooWQ4MJwP85MGpFd34qYqEhkdQPF5GKiRGJPqwYxRSBt19g/p2p-circuit/p2p/12D3KooWCqfsmnxXFBPbScLd2RAxYeRRCnJ1EDP4Q3wdhpjp73bS", "/ip6/64:ff9b::6418:5fc/tcp/4001/p2p/12D3KooWJmwZxHpXXWovxZM2GvPoTr9p5DeTvsAHGuqVkGRCtLXu/p2p-circuit/p2p/12D3KooWCqfsmnxXFBPbScLd2RAxYeRRCnJ1EDP4Q3wdhpjp73bS", "/ip6/64:ff9b::6418:5fc/udp/4001/quic/p2p/12D3KooWJmwZxHpXXWovxZM2GvPoTr9p5DeTvsAHGuqVkGRCtLXu/p2p-circuit/p2p/12D3KooWCqfsmnxXFBPbScLd2RAxYeRRCnJ1EDP4Q3wdhpjp73bS"
//                    ]
//
//                    try ipfs.setConfigKey("Swarm", ["DisableNatPortMap": false, "EnableHolePunching": true, "EnableAutoRelay": true, "RelayClient": ["Enabled": true]])
//                    try ipfs.setConfigKeyArray("Bootstrap", bootstrapNodes + pinDelegateNodes)
//                    try ipfs.setConfigKey("Discovery", ["MDNS": ["Enabled": true]])
                    try ipfs.start()
                    let config = try ipfs.getConfig()
                    print(config)
                    
                    let res = try ipfs.newRequest("id").sendToDict()
                    self.peerID = (res["ID"] as! String)
                }
            } catch let err as IPFSError {
                error = err.localizedFullDescription
            } catch let err {
                error = err.localizedDescription
            }
            
            if let err = error {
                DispatchQueue.main.async { self.onIPFSError(err) }
            } else {
                DispatchQueue.main.async {
                    self.onIPFSIntialized()
                }
            }
        }
    }
    
    private func deinitIPFS() {
        guard let ipfs = ipfs else { return }
        
        // Remove pin from local repo
        //        self.cidItems.items.forEach { cidItem in
        //            do {
        //                let _ = try ipfs.newRequest("/pin/rm").with(argument: cidItem.cid).sendToDict()
        //            } catch let error {
        //                print(error)
        //            }
        //        }
        do {
            let _ = try ipfs.newRequest("/repo/gc").sendToDict()
        } catch let error {
            print(error)
        }
        do {
            try ipfs.stop()
        } catch let error {
            print(error)
        }
        self.ipfs = nil
    }
    
    private func onIPFSError(_ error: String) {
        self.statusText = "IPFS Error: \(error)"
    }
    
    private func onIPFSIntialized() {
        guard let ipfs = ipfs else { return }
        self.statusText = "IPFS Connected"
        startPeerCountUpdater()
        for item in self.items {
            var fileName: String = ""
            var data: Data? = nil
            if let item = item as? String {
                fileName = "proof.txt"
                data = item.data(using: .utf8)
            } else if let item = item as? URL {
                fileName = item.lastPathComponent
                print("Filename: \(fileName)")
                data = NSData(contentsOf: item) as? Data
            }
            if let data = data {
                do {
                    var bodyData = Data()
                    let boundary = UUID().uuidString
                    bodyData.append("--\(boundary)\n".data(using: .utf8)!)
                    bodyData.append("Content-Disposition: form-data; name=\"file\"; filename=\"\(fileName)\"\n".data(using: .utf8)!)
                    bodyData.append("Content-Type: application/octet-stream\n\n".data(using: .utf8)!)
                    bodyData.append(data)
                    bodyData.append("\n--\(boundary)--".data(using: .utf8)!)
                    
                    let body = RequestBody.bytes(bodyData)
                    
                    let res = try ipfs.newRequest("add")
                        .with(header: "Content-Type", value: "multipart/form-data; boundary=\(boundary)")
                        .with(option: "pin", value: RequestOption.bool(true))
                        .with(option: "cid-version", value: RequestOption.string("1"))
                        .with(body: body)
                        .sendToDict()
                    
                    let cid = (res["Hash"] as! String)
                    print("cid=\(cid)")
                    let cidItem = SharedCIDItem(cid: cid)
                    self.cidItems.items.append(cidItem)
                } catch let error {
                    print("Error: failed to add file to IPFS: \(error)")
                }
            }
        }
        self.updatePinStatuses()
        //self.listCloudPins()
    }
    
    private func startPeerCountUpdater() {
        if !isUpdatingPeerCount, let ipfs = self.ipfs, ipfs.isStarted() {
            self.isUpdatingPeerCount = true
            updatePeerCount(0)
        }
    }
    
    private func stopPeerCountUpdater() {
        self.isUpdatingPeerCount = false
    }
    
    private func peerCountUpdated(_ count: Int) {
        self.peersText = "Peers found: \(count)"
    }
    
    private func updatePeerCount(_ delay: Double) {
        DispatchQueue.global(qos: .background).asyncAfter(deadline: .now() + delay, execute: {
            if self.isUpdatingPeerCount, let ipfs = self.ipfs, ipfs.isStarted() {
                var peerCount: Int = 0
                do {
                    let res = try ipfs.newRequest("/swarm/peers").sendToDict()
                    let peerList = res["Peers"] as? NSArray
                    peerCount = peerList?.count ?? 0
                    //print(peerList.debugDescription)
                } catch let error {
                    print(error)
                }
                DispatchQueue.main.async {
                    peerCountUpdated(peerCount)
                    self.updatePeerCount(5.0)
                }
            }
        })
    }
    
    private func pin(cidItem: SharedCIDItem) {
        print("PIN \(cidItem.cid)")
        //        if let ipfs = ipfs {
        DispatchQueue.global(qos: .background).async {
            let peerId = self.peerID ?? ""
            let addr = "/p2p/\(peerId)"
            let addr2 = "/p2p-circuit/p2p/\(peerId)"
            var origins = [addr,addr2]
            if let ipfs = ipfs {
                
                setPinStatus(cidItem: cidItem, status: .Initializing)

//                                print("PUBLISH NAME...")
//                                do {
//                                    let res = try ipfs.newRequest("name/publish")
//                                        .with(argument: "/ipfs/\(cidItem.cid)")
//                                        .with(option: "resolve", value: RequestOption.bool(false))
//                                        .with(option: "allow-offline", value: RequestOption.bool(true))
//                                        .sendToDict()
//                                    print("NAME PUBLISH: \(res)")
//                                }
//                                catch let error {
//                                    print("NAME PUBLISH ERROR: \(error)")
//                                }
                
                do {
                    let res = try ipfs.newRequest("id").sendToDict()
                    if let addresses = res["Addresses"] as? [String] {
                        origins = addresses
                        origins = origins.filter { a in
                            return !a.starts(with: "/ble/") && !a.starts(with: "/ip4/192.") && !a.starts(with: "/ip4/127.") && !a.starts(with: "/ip4/10.") && !a.starts(with: "/ip6/::1")
                        }
                        print("ORIGINS")
                        print(origins)
                    }
                }
                catch let error {
                    print("IDS ERROR: \(error)")
                }
                if origins.count == 0 {
                    //setPinStatus(cidItem: cidItem, status: .Failed)
                    print("No origins!!!")
                    origins =  [addr,addr2]
                }
                

            }
            
            let json: [String: Any] = ["cid": cidItem.cid, "origins": origins]
            let jsonData = try? JSONSerialization.data(withJSONObject: json)
            
            // create post request
            let url = URL(string: getPinningUrl())!
            var request = URLRequest(url: url)
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
            request.httpMethod = "POST"
            setPinningAuthHeader(request: &request)
            
            // insert json data to the request
            request.httpBody = jsonData
            
            let task = URLSession.shared.dataTask(with: request) { data, response, error in
                guard let data = data, error == nil else {
                    print(error?.localizedDescription ?? "No data")
                    return
                }
                let responseJSON = try? JSONSerialization.jsonObject(with: data, options: [])
                print("RESULT FROM PINNING CALL", responseJSON ?? "")
                if let responseJSON = responseJSON as? [String: Any] {
                    cidItem.pinRequestId = responseJSON["requestid"] as? String
                    if let status = responseJSON["status"] as? String {
                        self.setPinStatus(cidItem: cidItem, status: PinStatus.init(rawValue: status) ?? .NotPinned)
                    } else {
                        self.setPinStatus(cidItem: cidItem, status: .Unknown)
                    }
                    updatePinStatuses()
                }
            }
            
            task.resume()
        }
    }

    func getPinningUrl() -> String {
        return "https://test.gpfs.link/pins"
    }
    
    func setPinningAuthHeader(request: inout URLRequest) {
        // Set auth header if needed, like:
        //request.setValue("Bearer <token here>", forHTTPHeaderField: "Authorization")
    }
    
    func listCloudPins() {
        DispatchQueue.global(qos: .background).async {
        do {
            let url = URL(string: "\(getPinningUrl())?status=queued,pinned,pinning,failed")
            if let url = url {
                var request = URLRequest(url: url)
                request.httpMethod = "GET"
                setPinningAuthHeader(request: &request)
                let (data, _, error) = URLSession.shared.synchronousDataTask(urlrequest: request)
                if error == nil, let data = data, let jsonResult = try JSONSerialization.jsonObject(with: data, options: []) as? [String:Any] {
                    print("PINS LISTED: \(jsonResult)")
                    if let results = jsonResult["results"] as? [[String:Any]] {
                        results.forEach { result in
                            if result["status"] as? String == "failed", let requestId = result["requestid"] as? String, let urlDelete = URL(string: "\(getPinningUrl())/\(requestId)") {
                                print("Failed request \(requestId)")
                                var request = URLRequest(url: urlDelete)
                                request.httpMethod = "DELETE"
                                setPinningAuthHeader(request: &request)
                                let (data, _, error) = URLSession.shared.synchronousDataTask(urlrequest: request)
                                print(data ?? "no data")
                                print(error ?? "no error")
                            }
                        }
                    }
                }
            }
        }
        catch let error {
            print(error)
        }
        }
    }
    
    func updatePinStatuses() {
        DispatchQueue.global(qos: .background).async {
            guard !isPinPolling else { return }
            var continuePolling = false
            self.cidItems.items.forEach { cidItem in
                
                if cidItem.pinStatus == .Unknown || cidItem.pinStatus == .Queued || cidItem.pinStatus == .Pinning {
                    do {
                        var url: URL?
                        if let requestId = cidItem.pinRequestId {
                            url = URL(string: "\(getPinningUrl())/\(requestId)")
                        } else {
                            url = URL(string: "\(getPinningUrl())?cid=\(cidItem.cid)&status=queued,pinned,pinning,failed")
                        }
                        if let url = url {
                            var request = URLRequest(url: url)
                            request.httpMethod = "GET"
                            setPinningAuthHeader(request: &request)
                            let (data, _, error) = URLSession.shared.synchronousDataTask(urlrequest: request)
                            if error == nil, let data = data, let jsonResult = try JSONSerialization.jsonObject(with: data, options: []) as? [String:Any] {
                                print("PINSTATUS \(jsonResult)")
                                var reply:[String:Any]
                                if jsonResult["count"] as? Int == 1, let results = jsonResult["results"] as? [[String:Any]] {
                                    reply = results[0]
                                } else {
                                    reply = jsonResult
                                }
                                
                                if let status = reply["status"] as? String {
                                    print("PIN STATUS: \(status)")
                                    self.setPinStatus(cidItem: cidItem, status: PinStatus.init(rawValue: status) ?? .NotPinned)
                                    if cidItem.pinStatus == .Pinning || cidItem.pinStatus == .Queued {
                                      let delegates = ["/dns/test-swarm.gpfs.link/tcp/4001/p2p/12D3KooWCqfsmnxXFBPbScLd2RAxYeRRCnJ1EDP4Q3wdhpjp73bS"]
                                      self.addPeers(peerMultiAddrs: delegates, andPublish: cidItem.cid)
                                      continuePolling = true
                                    }
                                } else {
                                    self.setPinStatus(cidItem: cidItem, status: .NotPinned)
                                }
                            }
                            else {
                                print("Error: \(error?.localizedDescription ?? "<unknown>")")
                            }
                            
                        }
                    }
                    catch let error {
                        print(error)
                    }
                }
            }
            if continuePolling {
                self.isPinPolling = true
                DispatchQueue.global(qos: .background).asyncAfter(deadline: .now() + 5.0, execute: {
                    self.isPinPolling = false
                    self.updatePinStatuses()
                })
            } else {
                isPinPolling = false
            }
        }
    }
    
    func setPinStatus(cidItem: SharedCIDItem, status: PinStatus) {
        cidItem.pinStatus = status
        DispatchQueue.main.async {
            self.cidItems.objectWillChange.send()
        }
    }
    
    func addPeers(peerMultiAddrs: [String], andPublish cid: String?) {
        guard let ipfs = self.ipfs else { return }
        //        DispatchQueue.global(qos: .background).async {
        var addedThisTime:[String] = []
        peerMultiAddrs.forEach { peerMultiAddr in
            if !self.addedPeers.contains(peerMultiAddr) {
                self.addedPeers.append(peerMultiAddr)
                addedThisTime.append(peerMultiAddr)
                do {
                    let res = try ipfs.newRequest("swarm/peering/add")
                        .with(argument: peerMultiAddr)
                        .sendToDict()
                    print("ADD PEER TO SWARM: \(res)")
                }
                catch let error {
                    print(error)
                }
            }
        }
        
        addedThisTime.forEach { peerMultiAddr in
            // Also connect
            do {
                let res = try ipfs.newRequest("swarm/connect")
                    .with(argument: peerMultiAddr)
                    .sendToDict()
                print("PEER CONNECT: \(res)")
            }
            catch let error {
                print(error)
            }
        }
        
        //        if let cid = cid { //}, addedThisTime.count > 0 {
        //            print("PUBLISH NAME...")
        //            do {
        //                let res = try ipfs.newRequest("name/publish")
        //                    .with(argument: cid)
        //                    .sendToDict()
        //                print("NAME PUBLISH: \(res)")
        //            }
        //            catch let error {
        //                print("NAME PUBLISH ERROR: \(error)")
        //            }
        //        }
    }
}

struct ShareIPFSView_Previews: PreviewProvider {
    static var previews: some View {
        ShareIPFSView(onDone: {
            print("done")
        }, items: [])
    }
}

extension URLSession {
    func synchronousDataTask(urlrequest: URLRequest) -> (data: Data?, response: URLResponse?, error: Error?) {
        var data: Data?
        var response: URLResponse?
        var error: Error?
        
        let semaphore = DispatchSemaphore(value: 0)
        
        let dataTask = self.dataTask(with: urlrequest) {
            data = $0
            response = $1
            error = $2
            
            semaphore.signal()
        }
        dataTask.resume()
        
        _ = semaphore.wait(timeout: .distantFuture)
        
        return (data, response, error)
    }
}
