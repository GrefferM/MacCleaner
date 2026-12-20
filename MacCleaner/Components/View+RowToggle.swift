import Core
import SwiftUI

extension View {
    func rowToggle(_ row: FindingTableRow, action: @escaping (FindingTableRow) -> Void) -> some View {
        frame(maxHeight: .infinity)
            .contentShape(.rect)
            .onTapGesture {
                guard row.isToggleable else { return }

                action(row)
            }
            .accessibilityAddTraits(row.isToggleable ? .isButton : [])
    }
}
