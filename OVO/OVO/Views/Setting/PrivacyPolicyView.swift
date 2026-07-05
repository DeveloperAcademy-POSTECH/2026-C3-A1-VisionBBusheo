import SwiftUI

struct PrivacyPolicyView: View {
    @Environment(\.dismiss) private var dismiss
    
    private let privacyPolicyURL = URL(
            string: "https://visionbbusheo-ovo.notion.site/privacy-policy"
        )
    
    var body: some View {
        SettingDetailContainer(title: "개인정보 처리방침") {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    Text("OVO는 사용자의 개인정보를 수집, 저장 또는 외부로 전송하지 않습니다.")
                        .font(.body)
                        .foregroundStyle(.secondary)

                    policySection(
                        title: "1. 수집하는 개인정보",
                        body: "OVO는 이름, 이메일 주소, 연락처, 위치정보 등 사용자를 식별할 수 있는 개인정보를 수집하지 않습니다."
                    )

                    policySection(
                        title: "2. 권한 사용 목적",
                        body: "OVO는 Apple Vision Pro의 손 추적 및 공간 인식 기능을 사용합니다. 손 추적 권한은 사용자의 손동작을 인식해 오보와 상호작용하기 위해 사용되며, 공간 인식 권한은 오보와 공중섬이 주변 공간에 자연스럽게 배치될 수 있도록 사용됩니다. 이 정보는 기기 내에서만 사용되며 개발자 또는 외부 서버로 전송되지 않습니다."
                    )

                    policySection(
                        title: "3. 개인정보의 제3자 제공",
                        body: "OVO는 사용자의 개인정보를 수집하지 않으므로 제3자에게 제공하는 개인정보가 없습니다."
                    )

                    policySection(
                        title: "4. 개인정보의 보관 및 파기",
                        body: "OVO는 사용자의 개인정보를 수집하거나 저장하지 않으므로 별도의 보관 및 파기 대상이 없습니다."
                    )

                    policySection(
                        title: "5. 문의",
                        body: "개인정보 처리방침에 관한 문의는 개발팀에 연락해 주세요."
                    )

                    policySection(
                        title: "6. 시행일",
                        body: "본 개인정보 처리방침은 2026년 7월 5일부터 적용됩니다."
                    )

                    if let privacyPolicyURL {
                        Link(destination: privacyPolicyURL) {
                            HStack(spacing: 8) {
                                Image(systemName: "safari")
                                Text("개인정보 처리방침 웹페이지 열기")
                                Image(systemName: "arrow.up.right")
                                    .font(.footnote)
                            }
                            .font(.body)
                        }
                        .buttonStyle(.bordered)
                    }

                    Text("웹페이지에서는 한국어와 영어 버전의 개인정보 처리방침을 확인할 수 있습니다.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
        } onBack: {
            dismiss()
        }
    }

    private func policySection(
        title: LocalizedStringKey,
        body: LocalizedStringKey
    ) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.headline)

            Text(body)
                .font(.body)
                .foregroundStyle(.secondary)
        }
    }
}

#Preview(windowStyle: .automatic) {
    PrivacyPolicyView()
        .padding(30)
        .frame(width: 520, height: 620)
}
