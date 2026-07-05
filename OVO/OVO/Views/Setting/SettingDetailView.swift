import SwiftUI

struct SettingDetailContainer<Content: View>: View {
    let title: LocalizedStringKey
    @ViewBuilder let content: Content
    var onBack: () -> Void

    var body: some View {
        VStack(spacing: 24) {
            ZStack {
                Text(title)
                    .font(.title)

                HStack {
                    Button {
                        onBack()
                    } label: {
                        Image(systemName: "chevron.left")
                    }
                    .buttonStyle(.bordered)
                    .clipShape(Circle())

                    Spacer()
                }
            }

            ScrollView {
                content
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .toolbar(.hidden, for: .navigationBar)
    }
}

#Preview(windowStyle: .automatic) {
    SettingDetailContainer(title: "오픈소스 라이선스") {
        Text("나중에 내용을 여기에 추가합니다.")
            .font(.title3)
            .foregroundStyle(.secondary)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.top, 24)
    } onBack: {}
    .padding(30)
    .frame(width: 520, height: 620)
}
