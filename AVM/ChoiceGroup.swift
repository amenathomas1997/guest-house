// ChoiceGroup.swift
// Guest House — accessible virtual machines
//
// Choices as pop-up buttons (2026-10-27, user feedback). A VoiceOver user
// reaching a radio group heard its name with one option already chosen
// and nothing saying it was a choice to make. SwiftUI's radio groups on
// macOS can't carry that: neither accessibilityHint nor help reaches the
// AXRadioGroup, and Tab skips them (MEASURED with the accessibility
// audit). A pop-up button says "pop-up button", takes Tab, and its hint
// says what to choose, so every choice in Guest House is one.

import SwiftUI

extension View {
    /// A Picker as a pop-up button whose hint says what the choice is for.
    func choicePopUp(_ hint: String) -> some View {
        pickerStyle(.menu)
            .labelsHidden()
            .fixedSize()
            .accessibilityHint(hint)
            // 2026-12-09, WCAG audit F4 (3.3.2): the same words as its help
            // tag, for people who don't use VoiceOver.
            .help(hint)
    }

    /// The same, with its name shown above it (2026-12-09, WCAG audit F5,
    /// 3.3.2 and 2.4.6): on screen a pop-up showed only its chosen value,
    /// "Both ears" say, with nothing saying what it chose. Pass the
    /// Picker's own title: VoiceOver has the name from the Picker, so the
    /// shown words are hidden from it and not read twice.
    func choicePopUp(_ hint: String, shows label: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(label)
                .accessibilityHidden(true)
            choicePopUp(hint)
        }
    }
}
