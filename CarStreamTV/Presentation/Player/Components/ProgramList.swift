import SwiftUI

/// The channel's schedule, starting with what's on now.
struct ProgramList: View {
    let programs: [EPGProgram]

    var body: some View {
        if !programs.isEmpty {
            VStack(alignment: .leading, spacing: AppDimensions.spaceM) {
                AppSectionHeader(title: "On this channel")
                ForEach(programs) { program in
                    VStack(alignment: .leading, spacing: 2) {
                        AppText(
                            verbatim: program.timeRangeText,
                            font: AppFonts.timecode,
                            color: program.isNowPlaying ? AppColors.accent : AppColors.textSecondary
                        )
                        AppText(verbatim: program.title, font: AppFonts.rowTitle)
                        if !program.description.isEmpty {
                            AppText(verbatim: program.description, font: AppFonts.caption, color: AppColors.textSecondary).lineLimit(2)
                        }
                        if program.isNowPlaying { AppProgressBar(value: program.progress).padding(.top, AppDimensions.spaceXS) }
                    }
                    .padding(.horizontal, AppDimensions.spaceL)
                }
            }
        }
    }
}
