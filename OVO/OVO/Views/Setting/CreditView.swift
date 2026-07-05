import SwiftUI

struct CreditView: View {
    @Environment(\.dismiss) private var dismiss

    var onBack: (() -> Void)?

    var body: some View {
        VStack(spacing: 0) {
            ZStack {
                Text("크래딧")
                    .font(.title)

                HStack {
                    Button {
                        if let onBack {
                            onBack()
                        } else {
                            dismiss()
                        }
                    } label: {
                        Image(systemName: "chevron.left")
                            .font(.title)
                    }
                    .buttonStyle(.bordered)
                    .clipShape(Circle())

                    Spacer()
                }
            }

            Spacer()

            Image("Logo")
                .resizable()
                .scaledToFit()
                .frame(width: 140, height: 50)
                .padding(.bottom, 12)

            VStack(spacing: 16) {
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

            Spacer()

            Text("© 2026 visionBBusheo. All Rights Reserved.")
                .font(.caption)
                .foregroundStyle(.secondary)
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
        .frame(width: 600, height: 600)
}
