import SwiftUI

struct ShopView: View {
    private enum Tab: String, CaseIterable {
        case skins, auras, bundles, gems
    }

    @ObservedObject var model: GameModel
    @State private var tab = Tab.skins

    init(model: GameModel) { self.model = model }

    var body: some View {
        Sheet(isTall: true) {
            SheetHeader(title: "shop") { model.goBack() }
            MoneyRow(profile: model.profile)
            HStack(spacing: 6) {
                ForEach(Tab.allCases, id: \.self) { one in
                    Button(L10n.text("tab.\(one.rawValue)")) {
                        tab = one
                        model.clearNote()
                    }
                    .buttonStyle(StoneButton(look: tab == one ? .chosen : .plain))
                    .accessibilityAddTraits(tab == one ? .isSelected : [])
                }
            }
            .lineLimit(1)
            .minimumScaleFactor(0.6)
            if !note.isEmpty {
                Text(note).font(.forest(15)).foregroundStyle(Color(uiColor: Theme.main)).multilineTextAlignment(.center)
            }
            ScrollView { VStack(spacing: 0) { list } }
        }
    }

    private var isStore: Bool { tab == .bundles || tab == .gems }

    private var note: String {
        if !model.note.isEmpty { return model.note }
        return isStore && ShopProduct.all.allSatisfy { model.shop.price($0) == nil } ? L10n.text("store.offline") : ""
    }

    @ViewBuilder
    private var list: some View {
        switch tab {
        case .skins:
            ForEach(Skin.all) { look(.skin, $0.id, $0.price, picture: "spirit-\($0.id)-air") }
            small("looks.only")
        case .auras:
            ForEach(Aura.all) { look(.aura, $0.id, $0.price, picture: "aura-\($0.id)") }
            small("looks.only")
        case .bundles, .gems:
            ForEach(ShopProduct.all.filter { $0.isConsumable == (tab == .gems) }) { product($0) }
            Button(L10n.text("restore")) { model.restorePurchases() }.buttonStyle(StoneButton()).padding(.vertical, 12)
            if model.shop.isPretend { small("store.test") }
        }
    }

    private func small(_ key: String) -> some View {
        Text(L10n.text(key)).font(.forest(15)).foregroundStyle(Color.softText).multilineTextAlignment(.center).padding(.vertical, 10)
    }

    // MARK: Rows

    private func look(_ slot: Profile.Slot, _ id: String, _ price: Price, picture: String) -> some View {
        let isWorn = model.profile.worn(slot) == id, isOwned = model.profile.has(slot, id)
        let name = L10n.text("\(slot.rawValue).\(id)"), label = isWorn ? L10n.text("worn") : isOwned ? L10n.text("wear") : words(price)
        return row {
            Image(picture).resizable().scaledToFit().frame(width: 48, height: 48).accessibilityHidden(true)
            Text(name).frame(maxWidth: .infinity, alignment: .leading)
            Button { model.take(slot, id) } label: { Text(label).frame(minWidth: 72) }
                .buttonStyle(StoneButton(look: isOwned ? .plain : color(price), isWide: false))
                .disabled(isWorn)
                .accessibilityLabel("\(name), \(label)")
        }
    }

    private func words(_ price: Price) -> String {
        switch price {
        case .free: L10n.text("wear")
        case .essence(let amount): "\(amount.formatted())\n\(L10n.text("essence"))"
        case .gems(let amount): "\(amount.formatted())\n\(L10n.text("gems"))"
        }
    }

    private func color(_ price: Price) -> StoneButton.Look {
        if case .gems = price { return .gems }
        return .essence
    }

    private func product(_ item: ShopProduct) -> some View {
        let isOwned = model.profile.owned.contains(item.id) || (item.kind == .removeAds && model.profile.hasNoAds)
        let price = model.shop.price(item)
        let name = item.isConsumable ? L10n.text("gems.pack", item.gems) : L10n.text("product.\(item.id)")
        let label = isOwned ? L10n.text("owned") : price ?? "–"
        return row {
            VStack(alignment: .leading, spacing: 2) {
                Text(name)
                if !item.isConsumable {
                    Text(L10n.text("product.\(item.id).how")).font(.forest(15)).foregroundStyle(Color.softText)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            Button { model.buy(item) } label: { Text(label).frame(minWidth: 72) }
                .buttonStyle(StoneButton(look: .gems, isWide: false))
                .disabled(isOwned || price == nil)
                .accessibilityLabel("\(name), \(price == nil && !isOwned ? L10n.text("store.offline") : label)")
        }
    }

    private func row(@ViewBuilder _ content: () -> some View) -> some View {
        VStack(spacing: 0) {
            HStack(spacing: 12) { content() }.padding(.vertical, 8)
            Divider()
        }
    }
}
