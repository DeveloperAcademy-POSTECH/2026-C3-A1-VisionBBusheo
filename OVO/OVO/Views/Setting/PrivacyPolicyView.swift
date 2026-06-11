import SwiftUI

struct PrivacyPolicyView: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        SettingDetailContainer(title: "개인정보 처리방침") {
            Text("나중에 개인정보 처리방침 내용을 여기에 추가합니다.")
                .font(.title3)
                .foregroundStyle(.secondary)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.top, 24)
        } onBack: {
            dismiss()
        }
    }
}

#Preview(windowStyle: .automatic) {
    PrivacyPolicyView()
        .padding(30)
        .frame(width: 520, height: 620)
}
