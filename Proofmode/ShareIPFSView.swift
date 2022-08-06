//
//  ShareIPFSView.swift
//  Proofmode
//
//  Created by N-Pex on 02.08.2022.
//

import SwiftUI
import Core

struct sharedCIDItem {
    var cid: String
    var qrCode: UIImage
}

struct ShareIPFSView: View {
    let onDone: () -> Void
    let items: [Any]
    var qrCodeImage = QrCodeImage()
    
    @Environment(\.isPreview) var isPreview
    
    @State var ipfs: IPFS?
    @State var peerID : String?
    @State var isUpdatingPeerCount : Bool = false
    @State var statusText: String = ""
    @State var peersText: String = ""
    @State var cidItems: [sharedCIDItem] = []
    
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
                    
                    ForEach(self.cidItems, id: \.cid) { cidItem in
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
                            Image(uiImage: cidItem.qrCode)
                                .resizable()
                                .scaledToFit()
                                .frame(width: 100, height: 100)
                            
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
                    self.onDone()
                }
            }) {
                Image(systemName: "xmark")
                    .imageScale(.large)
            }
            
        }
        )
        
    }
    
    private func initIPFS() {
        if isPreview {
            self.statusText = "IPFS Connected"
            self.peersText = "Peers found: 1"
            self.cidItems.append(sharedCIDItem(cid: "1234", qrCode: qrCodeImage.generateQRCode(from: "1234")))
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
//                            "API": "/ip4/127.0.0.1/tcp/4001",
//                            "Swarm": ["/ip4/0.0.0.0/tcp/4002","/ip6/::/tcp/4002"],
//                            "Gateway": "/ip4/127.0.0.1/tcp/9090"
//                        ]);
                    try ipfs.setConfigKey("Swarm", ["DisableNatPortMap": true]);
                    try ipfs.setConfigKeyArray("Bootstrap", []);
                    try ipfs.setConfigKey("Discovery", ["MDNS": ["Enabled": true]]);
                    try ipfs.start()
                    let config = try ipfs.getConfig()
                    print(config)
                    
                    var res = try ipfs.newRequest("id").sendToDict()
                    self.peerID = (res["ID"] as! String)
                    
                    // Make sure our pinning service is added
                    var foundService = false
                    res = try ipfs.newRequest("pin/remote/service/ls")
                        .sendToDict()
                    if let remoteServices = res["RemoteServices"] as? [[String:Any]] {
                        remoteServices.forEach { service in
                            if let svcName = service["Service"] as? String, svcName == "gptest" {
                                foundService = true
                            }
                        }
                    }
                    print("Found the service: \(foundService)")
                    if !foundService {
                        let res2 = try ipfs.newRequest("pin/remote/service/add")
                            .with(argument: "gptest")
                            .with(argument: "https://gpipfs.redaranj.com")
                            .with(argument: "")
                            .send()
                        print(res2)
                    }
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
    
    private func onIPFSError(_ error: String) {
        self.statusText = "IPFS Error: \(error)"
    }
    
    private func onIPFSIntialized() {
        guard let ipfs = ipfs else { return }
        self.statusText = "IPFS Connected"
        startPeerCountUpdater()
        for item in self.items {
            if let item = item as? URL {
                if let data = NSData(contentsOf: item) as? Data {
                    do {
                        var bodyData = Data()
                        let boundary = UUID().uuidString
                        bodyData.append("--\(boundary)\n".data(using: .utf8)!)
                        bodyData.append("Content-Disposition: form-data; name=\"\(item.lastPathComponent)\"\n".data(using: .utf8)!)
                        bodyData.append("Content-Type: application/octet-stream\n\n".data(using: .utf8)!)
                        bodyData.append(data)
                        bodyData.append("\n--\(boundary)--".data(using: .utf8)!)
                        
                        let body = RequestBody.bytes(bodyData)
                        
                        let res = try ipfs.newRequest("add")
                            .with(header: "Content-Type", value: "multipart/form-data; boundary=\(boundary)")
                            .with(body: body)
                            .sendToDict()
                        
                        let cid = (res["Hash"] as! String)
                        print("cid=\(cid)")
                        self.cidItems.append(sharedCIDItem(cid: cid, qrCode: qrCodeImage.generateQRCode(from: cid)))
                    } catch let error {
                        print("Error: can't fetch xkcd info: \(error)")
                    }
                }
            }
        }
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
                    print(peerList.debugDescription)
                } catch let error {
                    print(error)
                }
                DispatchQueue.main.async {
                    peerCountUpdated(peerCount)
                    self.updatePeerCount(1.0)
                }
            }
        })
    }
}

struct ShareIPFSView_Previews: PreviewProvider {
    static var previews: some View {
        ShareIPFSView(onDone: {
            print("done")
        }, items: [])
    }
}

