//
//  ExpenseCategoryIcon.swift
//  merlot_tracking_app
//

import SwiftUI
import Domain

struct ExpenseCategoryIcon: View {
    let category: ExpenseCategoryKind

    var body: some View {
        asset.swiftUIImage
            .resizable()
            .scaledToFit()
            .frame(width: 44, height: 44)
            .padding(8)
            
    }

    private var asset: MerlotTrackingAppImages {
        switch category {
        case .food: MerlotTrackingAppAsset.icCategoryFood
        case .transportation: MerlotTrackingAppAsset.icCategoryBike
        case .entertainment: MerlotTrackingAppAsset.icCategoryCinema
        case .utilities: MerlotTrackingAppAsset.icCategoryBill
        case .shopping: MerlotTrackingAppAsset.icCategoryShopping
        case .other: MerlotTrackingAppAsset.icCategoryPrice
        }
    }
}
