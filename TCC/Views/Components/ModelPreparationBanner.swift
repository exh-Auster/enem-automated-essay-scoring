//
//  ModelPreparationBanner.swift
//  TCC
//
//  Created by Felipe Ribeiro on 09/12/26.
//

import SwiftUI

/// Shows the models' download progress, or that they're being compiled, while an essay waits to be scored.
struct ModelPreparationBanner: View {
    let phase: CompetencyModelStore.Phase

    var body: some View {
        switch phase {
        case .downloading(let fractionCompleted):
            VStack(alignment: .leading, spacing: 8) {
                Text("Baixando os modelos de avaliação...")
                    .font(.subheadline.weight(.semibold))

                ProgressView(value: fractionCompleted)

                Text("Isso só acontece uma vez. Você pode continuar usando o app enquanto isso.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .bannerStyle()
        case .compiling:
            HStack(spacing: 12) {
                ProgressView()

                Text("Preparando os modelos de avaliação...")
                    .font(.subheadline.weight(.semibold))
            }
            .bannerStyle()
        case .unknown, .notDownloaded, .ready:
            EmptyView()
        }
    }
}

private extension View {
    func bannerStyle() -> some View {
        self
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding()
            .glassEffect(in: .rect(cornerRadius: 20))
            .padding()
            .transition(.move(edge: .bottom).combined(with: .opacity))
    }
}

#Preview(arguments: [
    CompetencyModelStore.Phase.downloading(fractionCompleted: 0.42),
    .compiling,
]) { phase in
    ModelPreparationBanner(phase: phase)
}
