import SwiftUI
@_exported import Perception

// Stand-ins for SwiftUI features that arrived after iOS 16.

extension View {
    func onChangeCompat<V: Equatable>(of value: V, initial: Bool = false, _ action: @escaping (V, V) -> Void) -> some View {
        modifier(ChangeObserver(value: value, initial: initial, action: action))
    }

    func onChangeCompat<V: Equatable>(of value: V, initial: Bool = false, _ action: @escaping () -> Void) -> some View {
        modifier(ChangeObserver(value: value, initial: initial, action: { _, _ in action() }))
    }

    @ViewBuilder func symbolReplaceTransition() -> some View {
        if #available(iOS 17, *) { contentTransition(.symbolEffect(.replace)) } else { self }
    }

    @ViewBuilder func unclippedScroll() -> some View {
        if #available(iOS 17, *) { scrollClipDisabled() } else { self }
    }

    @ViewBuilder func snapTargetLayout() -> some View {
        if #available(iOS 17, *) { scrollTargetLayout() } else { self }
    }

    @ViewBuilder func snapToViews() -> some View {
        if #available(iOS 17, *) { scrollTargetBehavior(.viewAligned) } else { self }
    }

    @ViewBuilder func scrollBottomMargin(_ length: CGFloat) -> some View {
        if #available(iOS 17, *) {
            contentMargins(.bottom, length, for: .scrollContent)
        } else {
            safeAreaInset(edge: .bottom, spacing: 0) { Color.clear.frame(height: length) }
        }
    }

    @ViewBuilder func startAtBottom() -> some View {
        if #available(iOS 17, *) { defaultScrollAnchor(.bottom) } else { self }
    }

    @ViewBuilder func bounceOnlyWhenNeeded() -> some View {
        if #available(iOS 16.4, *) { scrollBounceBehavior(.basedOnSize) } else { self }
    }

    @ViewBuilder func sheetFill(_ color: Color) -> some View {
        if #available(iOS 16.4, *) { presentationBackground(color) } else { background(color.ignoresSafeArea()) }
    }

    @ViewBuilder func sheetRadius(_ radius: CGFloat) -> some View {
        if #available(iOS 16.4, *) { presentationCornerRadius(radius) } else { self }
    }
}

private struct ChangeObserver<V: Equatable>: ViewModifier {
    let value: V
    let initial: Bool
    let action: (V, V) -> Void
    @State private var started = false

    func body(content: Content) -> some View {
        content
            .onChange(of: value) { [value] new in action(value, new) }
            .onAppear {
                guard initial, !started else { return }
                started = true
                action(value, value)
            }
    }
}

/// Grows a header as the scroll view is pulled down, for systems without `visualEffect`.
struct PullScale: ViewModifier {
    let factor: (CGFloat, CGFloat) -> CGFloat
    @State private var rest: CGFloat?
    @State private var scale: CGFloat = 1

    func body(content: Content) -> some View {
        content
            .scaleEffect(scale, anchor: .bottom)
            .background(GeometryReader { proxy in
                Color.clear
                    .onAppear { rest = proxy.frame(in: .global).minY }
                    .onChange(of: proxy.frame(in: .global).minY) { minY in
                        let start = rest ?? minY
                        scale = factor(max(minY - start, 0), proxy.size.height)
                    }
            })
    }
}
