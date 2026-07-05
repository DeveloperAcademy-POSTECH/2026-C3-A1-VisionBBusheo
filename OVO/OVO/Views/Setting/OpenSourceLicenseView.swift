import SwiftUI

struct OpenSourceLicenseView: View {
    @Environment(\.dismiss) private var dismiss
    
    private let apacheLicenseURL = URL(
        string: "https://www.apache.org/licenses/LICENSE-2.0"
    )

    private let lottieRepositoryURL = URL(
        string: "https://github.com/airbnb/lottie-spm"
    )

    var body: some View {
        SettingDetailContainer(title: "오픈소스 라이선스") {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    Text("OVO는 다음 오픈소스 소프트웨어를 사용합니다.")
                        .font(.body)
                        .foregroundStyle(.secondary)
                    
                    licenseSection(
                        title: "Lottie",
                        description: "Lottie는 Airbnb, Inc.에서 제공하는 오픈소스 애니메이션 라이브러리입니다. OVO는 튜토리얼 애니메이션을 표시하기 위해 Lottie를 사용합니다.",
                        copyright: "Copyright 2018 Airbnb, Inc.",
                        license: "Licensed under the Apache License, Version 2.0."
                    )
                    
                    VStack(alignment: .leading, spacing: 12) {
                        if let lottieRepositoryURL {
                            Link(destination: lottieRepositoryURL) {
                                Label("Lottie 저장소 열기", systemImage: "link")
                            }
                            .buttonStyle(.bordered)
                        }
                        
                        if let apacheLicenseURL {
                            Link(destination: apacheLicenseURL) {
                                Label("Apache License 2.0 전문 보기", systemImage: "doc.text")
                            }
                            .buttonStyle(.bordered)
                        }
                    }
                                        
                    Text("Unless required by applicable law or agreed to in writing, software distributed under the License is distributed on an \"AS IS\" BASIS, WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
        } onBack: {
            dismiss()
        }
    }
    
    private func licenseSection(
        title: LocalizedStringKey,
        description: LocalizedStringKey,
        copyright: String,
        license: LocalizedStringKey
    ) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(title)
                .font(.headline)

            Text(description)
                .font(.body)
                .foregroundStyle(.secondary)

            VStack(alignment: .leading) {
                Text(copyright)
                    .font(.footnote)
                    .foregroundStyle(.secondary)

                Text(license)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
    }
}

#Preview(windowStyle: .automatic) {
    OpenSourceLicenseView()
        .padding(30)
        .frame(width: 520, height: 620)
}
