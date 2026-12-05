//
//  EssayIteration.swift
//  TCC
//
//  Created by Felipe Ribeiro on 27/07/25.
//

import Foundation
import SwiftData

@Model
class EssayIteration {
    var essay: Essay?
    var creationDate: Date = Date.now
    var submissionDate: Date?
    var paragraphs: [String] = []
    
    var numericID: Int = 0
    
    /// The results for competencies 1 to 5, or empty until the iteration is scored.
    var competencyScores: [CompetencyScore] = []
    
    /// The points for competencies 1 to 5, or `nil` until the iteration is scored.
    var scores: [Int]? {
        competencyScores.isEmpty ? nil : competencyScores.map(\.points)
    }
    
    var totalScore: Int? {
        guard let scores else { return nil }
        
        return scores.reduce(0, +)
    }
    
    init(essay: Essay? = nil, date: Date, paragraphs: [String] = []) {
        self.essay = essay
        self.creationDate = date
        self.paragraphs = paragraphs
        
        if let essay {
            numericID = essay.maxIterations
            essay.maxIterations += 1
        } else {
            numericID = 0
        }
    }
}

extension EssayIteration {
    var isCompleted: Bool {
        submissionDate != nil
    }
    
    var fullText: String {
        get {
            paragraphs.joined(separator: "\n\n")
        }
        
        set {
            paragraphs = newValue.components(separatedBy: .newlines).filter({ !$0.isEmpty })
        }
    }
    
    var wordCount: Int {
        fullText
            .components(separatedBy: .whitespacesAndNewlines)
            .filter { !$0.isEmpty }
            .count
    }
    
    var paragraphCount: Int {
        paragraphs.count
    }
    
    /// Stores the scorer's results for all five competencies.
    func record(_ scores: EssayScores) {
        competencyScores = [scores.c1, scores.c2, scores.c3, scores.c4, scores.c5]
    }
    
    func getWordCountForParagraph(at index: Int) -> Int? {
        guard index < paragraphs.count else { return nil }
        
        return paragraphs[index].components(separatedBy: .whitespacesAndNewlines).filter { !$0.isEmpty }.count
    }
}

extension EssayIteration {
    static var sampleData = [
        EssayIteration(
            essay: Essay(topic: Topic.all.first!),
            date: Date.now,
            paragraphs: [
                "Lorem ipsum dolor sit amet, consectetuer adipiscing elit. Aenean commodo ligula eget dolor. Aenean massa. Cum sociis natoque penatibus et magnis dis parturient montes, nascetur ridiculus mus. Donec quam felis, ultricies nec, pellentesque eu, pretium quis, sem. Nulla consequat massa quis enim. Donec pede justo, fringilla vel, aliquet nec, vulputate eget, arcu. In enim justo, rhoncus ut, imperdiet a, venenatis vitae, justo.",
                "Nullam dictum felis eu pede mollis pretium. Integer tincidunt. Cras dapibus. Vivamus elementum semper nisi. Aenean vulputate eleifend tellus. Aenean leo ligula, porttitor eu, consequat vitae, eleifend ac, enim. Aliquam lorem ante, dapibus in, viverra quis, feugiat a, tellus. Phasellus viverra nulla ut metus varius laoreet. Quisque rutrum. Aenean imperdiet. Etiam ultricies nisi vel augue. Curabitur ullamcorper ultricies nisi.",
                "Donec sodales sagittis magna. Sed consequat, leo eget bibendum sodales, augue velit cursus nunc, quis gravida magna mi a libero. Fusce vulputate eleifend sapien. Vestibulum purus quam, scelerisque ut, mollis sed, nonummy id, metus. Nullam accumsan lorem in dui. Cras ultricies mi eu turpis hendrerit fringilla. Vestibulum ante ipsum primis in faucibus orci luctus et ultrices posuere cubilia Curae; In ac dui quis mi consectetuer lacinia. Nam pretium turpis et arcu. Duis arcu tortor, suscipit eget, imperdiet nec, imperdiet iaculis, ipsum. Sed aliquam ultrices mauris. Integer ante arcu, accumsan a, consectetuer eget, posuere ut, mauris. Praesent adipiscing. Phasellus ullamcorper ipsum rutrum nunc. Nunc nonummy metus. Vestibulum volutpat pretium libero. Cras id dui.",
                "Nam eget dui. Etiam rhoncus. Maecenas tempus, tellus eget condimentum rhoncus, sem quam semper libero, sit amet adipiscing sem neque sed ipsum. Nam quam nunc, blandit vel, luctus pulvinar, hendrerit id, lorem. Maecenas nec odio et ante tincidunt tempus. Donec vitae sapien ut libero venenatis faucibus. Nullam quis ante. Etiam sit amet orci eget eros faucibus tincidunt. Duis leo. Sed fringilla mauris sit amet nibh."
            ]
        )
    ]
}
