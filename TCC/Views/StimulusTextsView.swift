//
//  StimulusTextsView.swift
//  TCC
//
//  Created by Felipe Ribeiro on 31/10/25.
//

import SwiftUI

struct StimulusTextsView: View {
    let stimulusTexts: [StimulusText]
    
    @Environment(\.dismiss) var dismiss
    
    var body: some View {
        NavigationStack {
            StimulusTextList(stimulusTexts: stimulusTexts)
                .navigationTitle("Textos de Apoio")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    Button(role: .close) {
                        dismiss()
                    }
                }
        }
    }
}

/// The texts themselves, for the sheet and for the pane beside the editor.
struct StimulusTextList: View {
    let stimulusTexts: [StimulusText]
    
    var body: some View {
        List {
            ForEach(stimulusTexts, id: \.self) { stimulusText in
                Section {
                    Text(stimulusText.body)
                        .fontDesign(stimulusText.body.contains("|-") ? .monospaced : .serif)
                } header: {
                    Text(stimulusText.title)
                } footer: {
                    Text(stimulusText.source)
                }
                .sectionIndexLabel({
                    let title = stimulusText.title
                    if let match = title.range(of: #"TEXTO\s+([IVXLCDM]+)"#, options: .regularExpression) {
                        return String(title[match])
                            .replacingOccurrences(of: "TEXTO ", with: "")
                            .trimmingCharacters(in: .whitespacesAndNewlines)
                    } else {
                        return ""
                    }
                }())
            }
            .listSectionSpacing(10)
        }
    }
}

#Preview {
    Text("StimulusTextsView preview")
        .sheet(isPresented: .constant(true)) {
            StimulusTextsView(stimulusTexts: Topic.all.first!.stimulusTexts)
        }
}
