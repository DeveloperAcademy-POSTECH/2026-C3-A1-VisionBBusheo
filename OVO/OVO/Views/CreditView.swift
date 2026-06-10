import SwiftUI

struct CreditView: View {
    @Environment(\.dismiss) private var dismiss

    var onBack: (() -> Void)?

    var body: some View {
        VStack(spacing: 0) {
            ZStack {
                Text("Credit")
                    .font(.largeTitle)
                    .fontWeight(.semibold)

                HStack {
                    Button {
                        if let onBack {
                            onBack()
                        } else {
                            dismiss()
                        }
                    } label: {
                        Image(systemName: "chevron.left")
                            .font(.title3)
                    }
                    .buttonStyle(.bordered)
                    .clipShape(Circle())

                    Spacer()
                }
            }
            .padding(.vertical, 20)

            Spacer(minLength: 36)

            Image("Logo")
                .resizable()
                .scaledToFit()
                .frame(width: 120, height: 60)
                .padding(.bottom, 20)

            VStack(spacing: 22) {
                CreditRoleGroup(
                    role: "visionOS Developer",
                    names: [
                        "Saerom Kim",
                        "Hanseul Kim",
                        "Minjae Kwon"
                    ]
                )

                CreditRoleGroup(
                    role: "3D Technical Artist",
                    names: ["Gyubi Park"]
                )

                CreditRoleGroup(
                    role: "UI/UX Design",
                    names: ["Yeogyung Byun"]
                )
            }

            Spacer(minLength: 36)

            Text("© 2026 visionBBusheo. All Rights Reserved.")
                .font(.caption)
                .foregroundStyle(.secondary)
                .padding(.bottom, 8)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .toolbar(.hidden, for: .navigationBar)
    }
}

private struct CreditRoleGroup: View {
    let role: String
    let names: [String]

    var body: some View {
        VStack(spacing: 3) {
            Text(role)
                .font(.subheadline)
                .fontWeight(.semibold)
                .foregroundStyle(.secondary)

            ForEach(names, id: \.self) { name in
                Text(name)
                    .font(.headline)
                    .fontWeight(.bold)
                    .foregroundStyle(.primary)
            }
        }
    }
}

#Preview(windowStyle: .automatic) {
    CreditView()
        .padding(30)
        .frame(width: 520, height: 620)
}
