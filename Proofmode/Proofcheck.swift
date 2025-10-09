//
//  Proofcheck.swift
//  Proofmode
//
//  Created by N-Pex on 2025-09-25.
//



import SwiftUI
import WebKit

struct ProofcheckWebView: UIViewRepresentable {
    static let schemeProofcheckApp = "proofcheckapp"
    static let schemeProofcheckData = "proofcheckdata"
    
    static let urlProofCheck = schemeProofcheckApp + "://check.proofmode.org/#" + schemeProofcheckData + "://data"
    
    @State var dataURL: URL?
    
    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }
    func makeUIView(context: Context) -> WKWebView  {
        let config = WKWebViewConfiguration()
        config.setURLSchemeHandler(context.coordinator, forURLScheme: Self.schemeProofcheckApp)
        config.setURLSchemeHandler(context.coordinator, forURLScheme: Self.schemeProofcheckData)
        
        let wkwebView = WKWebView(frame: CGRect.zero, configuration: config)
        
        let cssString = ".MuiContainer-root > .MuiGrid-root:first-child > .MuiGrid-root:last-child { display: none; }"
        let jsString = "var style = document.createElement('style'); style.innerHTML = '\(cssString)'; document.head.appendChild(style);"
        wkwebView.configuration.userContentController.addUserScript(WKUserScript(source: jsString, injectionTime: .atDocumentEnd, forMainFrameOnly: true))

        // Uncomment the following to get console output
        //        let source = "function captureLog(msg) { window.webkit.messageHandlers.logHandler.postMessage(msg); } window.console.log = captureLog;"
        //        let script = WKUserScript(source: source, injectionTime: .atDocumentEnd, forMainFrameOnly: false)
        //        wkwebView.configuration.userContentController.addUserScript(script)
        //        // register the bridge script that listens for the output
        //        wkwebView.configuration.userContentController.add(context.coordinator, name: "logHandler")
        
        wkwebView.navigationDelegate = context.coordinator
        if
            dataURL != nil,
            let u = URL(string: Self.urlProofCheck) {
            wkwebView.load(URLRequest(url: u))
        }
        return wkwebView
    }
    func updateUIView(_ uiView: WKWebView, context: Context) {
    }
    
    class Coordinator: NSObject, WKNavigationDelegate, WKURLSchemeHandler, WKScriptMessageHandler {
        
        let appName = Bundle.main.object(forInfoDictionaryKey: "CFBundleDisplayName") as? String ?? "ProofMode"
        
        func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) {
            if message.name == "logHandler" {
                print("LOG: \(message.body)")
            }
        }
        
        var parent: ProofcheckWebView
        init(_ parent: ProofcheckWebView) {
            self.parent = parent
        }
        
        func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: any Error) {
            print("Error loading Proofcheck", error)
        }
        func webView(_ webView: WKWebView, didStartProvisionalNavigation navigation: WKNavigation!) {
            print("Start loading Proofcheck")
        }
        func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
            print("End loading Proofcheck")
        }
        
        func webView(_ webView: WKWebView, start urlSchemeTask: any WKURLSchemeTask) {
            if urlSchemeTask.request.url?.scheme == ProofcheckWebView.schemeProofcheckApp {
                let requestURL = URL(string: urlSchemeTask.request.url!.absoluteString.replacingOccurrences(of: ProofcheckWebView.schemeProofcheckApp, with: "https"))
                
                let request = URLRequest(url: requestURL!)
                let requestTask = URLSession.shared.dataTask(with: request) {
                    (data: Data?, response: URLResponse?, error: Error?) in
                    
                    if error != nil {
                        print("Error: \(error.debugDescription)")
                    }
                    
                    if error == nil, let response = response, let data = data
                    {
                        urlSchemeTask.didReceive(response)
                        urlSchemeTask.didReceive(data)
                        urlSchemeTask.didFinish()
                    } else {
                        urlSchemeTask.didFailWithError(NSError(domain: self.appName, code: 404, userInfo: nil))
                    }
                }
                requestTask.resume()
                
            } else if urlSchemeTask.request.url?.scheme == ProofcheckWebView.schemeProofcheckData {
                let requestURL = urlSchemeTask.request.url!
                print("Intercepted URL: \(requestURL)")
                if let url = parent.dataURL, let data = try? Data(contentsOf: url) {
                    let mimeType = "application/zip"
                    let response = HTTPURLResponse(url: requestURL, statusCode: 200, httpVersion: "1.1", headerFields: [
                        "Content-Length": "\(data.count)",
                        "Content-Type": mimeType,
                        "Access-Control-Allow-Origin": "*"
                    ]
                    )!
                    urlSchemeTask.didReceive(response)
                    urlSchemeTask.didReceive(data)
                    urlSchemeTask.didFinish()
                } else {
                    // Handle file not found
                    urlSchemeTask.didFailWithError(NSError(domain: appName, code: 404, userInfo: nil))
                }
            } else {
                urlSchemeTask.didFailWithError(NSError(domain: appName, code: 404, userInfo: nil))
            }
        }
        
        func webView(_ webView: WKWebView, stop urlSchemeTask: any WKURLSchemeTask) {
        }
    
    }
}
