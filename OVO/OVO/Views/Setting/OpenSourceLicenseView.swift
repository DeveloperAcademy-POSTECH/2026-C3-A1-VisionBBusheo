import SwiftUI

struct OpenSourceLicenseView: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        SettingDetailContainer(title: "오픈소스 라이선스") {
            Text("나중에 오픈소스 라이선스 내용을 여기에 추가합니다.")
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
    OpenSourceLicenseView()
        .padding(30)
        .frame(width: 520, height: 620)
}
