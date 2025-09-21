//
//  DataLegendView.swift
//  Proofmode
//
//  Created by N-Pex on 2020-07-17.
//

import SwiftUI

struct DataLegendView: View {
    
    let url = Bundle.main.url(forResource: "datalegend", withExtension: "html")
    let bodySize = UIFont.preferredFont(forTextStyle: UIFont.TextStyle.body).pointSize
    
    var body: some View {
        VStack {
            WebView(url: URL(string: "?size=\(bodySize)", relativeTo: url))
        }
        .navigationBarTitle("Data Legend", displayMode: .inline)
    }
}

struct DataLegendView_Previews: PreviewProvider {
    static var previews: some View {
        DataLegendView()
    }
}
