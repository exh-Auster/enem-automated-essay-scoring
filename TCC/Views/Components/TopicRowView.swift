//
//  SwiftUIView.swift
//  TCC
//
//  Created by Felipe Ribeiro on 27/07/25.
//

import SwiftUI

struct TopicRowView: View {
    let topic: Topic
    
    var body: some View {
        VStack(alignment: .leading) {
            Text(topic.source)
                .textScale(.secondary) // TODO: confirm
                .fontWeight(.semibold)
                .fontWidth(.condensed)
            
            Text(topic.title)
        }
    }
}

#Preview("Single row") {
    let topic = Topic.all.first!
    
    List {
        TopicRowView(topic: topic)
    }
}

#Preview("Multiple rows") {
    List(Topic.all) { topic in
        TopicRowView(topic: topic)
    }
}
