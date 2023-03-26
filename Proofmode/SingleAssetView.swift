//
//  SingleAssetView.swift
//  Proofmode
//
//  Created by N-Pex on 2023-03-20.
//

import SwiftUI
import Photos


struct SingleAssetView_Previews: PreviewProvider {
    static var previews: some View {
        SingleAssetView(allAssets: Activities.shared.getAllCapturedItems(), selectedIndex: 1)
        .previewLayout(.sizeThatFits)
    }
}

struct SingleAssetView: View {
    @Environment(\.isPreview) var isPreview
    
    @State var allAssets: [CameraItem] = []
    @State var selectedIndex: Int = 0
    
    /**
     If set, this is the item we are animating to. When animation ends, set to this.
     */
    @State var nextIndex: Int = 0

    @State private var dragOffset: CGFloat = 0
        
    var selectedAsset: CameraItem? {
        get {
            if selectedIndex >= 0 && selectedIndex < allAssets.count {
                return allAssets[selectedIndex]
            }
            return nil
        }
    }
    
//    func itemView(index: Int, idxSelected: Int, geo: GeometryProxy) -> some View {
////        let delta = idxSelected - index
////        let idxThis = selectedIndex - delta
////        if idxThis >= 0 && idxThis < allAssets.count {
////            let item = allAssets[idxThis]
////            return AssetView(asset: item, corners: [])
////                .frame(width: itemWidth,height: min(geo.size.width, geo.size.height))
////                .id(item.uniqueIdentifier)
////        } else {
////            // An empty placeholder to avoid special offset calculations etc
////            //
////            return Color.clear
////                .frame(width: itemWidth,height: min(geo.size.width, geo.size.height))
////        }
//    }
    
    var body: some View {
        GeometryReader { geo in
            VStack() {
                Spacer()
                ZStack(alignment: .center) {
                    
                    let itemWidth = 0.7 * min(geo.size.width, geo.size.height)
                    let numItems: Int = 5
                    let idxSelected = Int((numItems - 1) / 2)
                    let items = Array(0..<numItems).map { e in
                        return (e, e + selectedIndex - idxSelected)
                    }

                    ScrollViewReader { reader in
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(alignment: .top, spacing: 20) {
                                ForEach(items, id: \.1) { tuple in
                                    let delta = idxSelected - tuple.0
                                    let idxThis = selectedIndex - delta
                                    if idxThis >= 0 && idxThis < allAssets.count {
                                        let item = allAssets[idxThis]
                                        AssetView(asset: item, corners: [])
//                                            .animation(.easeInOut)
//                                            .transition(.opacity)
                                            .frame(width: itemWidth,height: min(geo.size.width, geo.size.height))
                                            .id(item.uniqueIdentifier)
                                    } else {
                                        // An empty placeholder to avoid special offset calculations etc
                                        //
                                        Color.clear
                                            .frame(width: itemWidth,height: min(geo.size.width, geo.size.height))
                                    }                                }
                            }
                            .offset(x: dragOffset - 20 - itemWidth + (geo.size.width - itemWidth) / 2)
                        }
                        .frame(width: min(geo.size.width, geo.size.height),height: min(geo.size.width, geo.size.height))
                    }
                    .highPriorityGesture(
                        DragGesture(minimumDistance: 0)
                            .onChanged { val in
                                if nextIndex != selectedIndex {
                                    selectedIndex = nextIndex
                                }
                                dragOffset = max(min(selectedIndex == 0 ? 20 : CGFloat.infinity,  val.location.x - val.startLocation.x), selectedIndex >= (allAssets.count - 1) ? -20 : -CGFloat.infinity)
                            }
                            .onEnded { _ in
                                withAnimation(.spring()) {
                                    if dragOffset > 50 && nextIndex > 0 {
                                        nextIndex = nextIndex - 1
                                        dragOffset = itemWidth + 20
                                    } else if dragOffset < -50 && nextIndex < (allAssets.count + 1) {
                                        nextIndex = nextIndex + 1
                                        dragOffset = -itemWidth - 20
                                    } else {
                                        dragOffset = 0
                                    }
                                }
                            }
                    )
                    .onAnimationCompleted(for: dragOffset) {
                        selectedIndex = nextIndex
                        dragOffset = 0
                    }
                }
                Spacer()
                
                ScrollViewReader { scrollView in
                    ScrollView(.horizontal, showsIndicators: false) {
                        LazyHStack(spacing: 0) {
                            ForEach(Array(allAssets.enumerated()), id: \.element.uniqueIdentifier) { index, item in
                                if index == nextIndex {
                                    Color.white.frame(width: 8)
                                }
                                AssetView(asset: item, corners: [])
                                    .frame(width: 40, height: 64)
                                    .id(item.uniqueIdentifier)
//                                    .padding(EdgeInsets(top: 0, leading: index == nextIndex ? 20 : 0, bottom: 0, trailing: index == nextIndex ? 20 : 0))
                                if index == nextIndex {
                                    Color.white.frame(width: 8)
                                }
                            }
                        }
                    }
                    .frame(height: 64)
                    .onChange(of: nextIndex) { newValue in
                        // Scroll to current (=next) item
                        if newValue >= 0 && newValue < allAssets.count {
                            scrollView.scrollTo(allAssets[newValue].uniqueIdentifier, anchor: .center)
                        }
                    }
                }
                
                Text("Toolbar Here")
            }
            .frame(width: geo.size.width, height: geo.size.height)
        }
        .navigationTitle(selectedAsset?.asset?.creationDate?.formatted(.dateTime.day().month().year()) ?? "")
        .onAppear {
            nextIndex = selectedIndex
        }
        .onChange(of: selectedIndex) { newValue in
            nextIndex = newValue
        }
    }
}

//
// From https://www.avanderlee.com/swiftui/withanimation-completion-callback/
//

/// An animatable modifier that is used for observing animations for a given animatable value.
struct AnimationCompletionObserverModifier<Value>: AnimatableModifier where Value: VectorArithmetic {

    /// While animating, SwiftUI changes the old input value to the new target value using this property. This value is set to the old value until the animation completes.
    var animatableData: Value {
        didSet {
            notifyCompletionIfFinished()
        }
    }

    /// The target value for which we're observing. This value is directly set once the animation starts. During animation, `animatableData` will hold the oldValue and is only updated to the target value once the animation completes.
    private var targetValue: Value

    /// The completion callback which is called once the animation completes.
    private var completion: () -> Void

    init(observedValue: Value, completion: @escaping () -> Void) {
        self.completion = completion
        self.animatableData = observedValue
        targetValue = observedValue
    }

    /// Verifies whether the current animation is finished and calls the completion callback if true.
    private func notifyCompletionIfFinished() {
        guard animatableData == targetValue else { return }

        print("Completed")
        
        /// Dispatching is needed to take the next runloop for the completion callback.
        /// This prevents errors like "Modifying state during view update, this will cause undefined behavior."
        DispatchQueue.main.async {
            self.completion()
        }
    }

    func body(content: Content) -> some View {
        /// We're not really modifying the view so we can directly return the original input value.
        return content
    }
}

extension View {

    /// Calls the completion handler whenever an animation on the given value completes.
    /// - Parameters:
    ///   - value: The value to observe for animations.
    ///   - completion: The completion callback to call once the animation completes.
    /// - Returns: A modified `View` instance with the observer attached.
    func onAnimationCompleted<Value: VectorArithmetic>(for value: Value, completion: @escaping () -> Void) -> ModifiedContent<Self, AnimationCompletionObserverModifier<Value>> {
        return modifier(AnimationCompletionObserverModifier(observedValue: value, completion: completion))
    }
}
