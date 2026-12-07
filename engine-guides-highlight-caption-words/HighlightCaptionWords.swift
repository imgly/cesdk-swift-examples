import Foundation
import IMGLYEngine

struct HighlightCaptionWordsGuideResult {
  let importedTimings: [TextTiming]
  let karaokeSelectors: [String]
  let mergedTextIndex: Int
  let correctedWord: TextTiming?
  let overlapErrorCode: EngineErrorCode?
  let timingCountAfterError: Int
  let presetSelectors: [[String]]
  let popWritingStyle: String
  let popFollowsTextTimings: Bool
}

@MainActor
func highlightCaptionWords(engine: Engine) async throws -> HighlightCaptionWordsGuideResult {
  // Demo scaffolding: a 15 second video page with a caption track, as in the Add Captions guide.
  let scene = try engine.scene.create()
  try engine.block.setEnum(scene, property: "scene/mode", value: "Video")
  let page = try engine.block.create(.page)
  try engine.block.appendChild(to: scene, child: page)
  try engine.block.setWidth(page, value: 1920)
  try engine.block.setHeight(page, value: 1080)
  try engine.block.setDuration(page, duration: 15)
  let captionTrack = try engine.block.create(.captionTrack)
  try engine.block.appendChild(to: page, child: captionTrack)

  // highlight-highlightCaptionWords-importWebVTT
  let webVTT = """
  WEBVTT

  00:00:00.000 --> 00:00:03.000
  Every <00:00:00.500>word <00:00:01.000>lights <00:00:01.600>up

  00:00:03.000 --> 00:00:06.000
  Spoken <00:00:03.600>words <00:00:04.300>fill <00:00:05.000>in

  00:00:06.000 --> 00:00:09.000
  The <00:00:06.400>spoken <00:00:07.000>word <00:00:07.600>grows

  00:00:09.000 --> 00:00:12.000
  Words <00:00:09.500>appear <00:00:10.200>as <00:00:10.600>spoken
  """
  let webVTTURL = FileManager.default.temporaryDirectory.appendingPathComponent("word-times.vtt")
  try webVTT.write(to: webVTTURL, atomically: true, encoding: .utf8)

  let imported = try await engine.block.createCaptionsFromURI(webVTTURL)
  for caption in imported {
    try engine.block.appendChild(to: captionTrack, child: caption)
  }
  // highlight-highlightCaptionWords-importWebVTT

  // highlight-highlightCaptionWords-readTimings
  // The word times count from the start of each caption
  let spokenText = try Array(engine.block.getString(imported[1], property: "caption/text"))
  let importedTimings = try engine.block.getTextTimings(imported[1])
  for timing in importedTimings {
    print(String(spokenText[timing.from ..< timing.to]), timing.start)
  }
  // Spoken 0.0, words 0.6, fill 1.3, in 2.0
  // highlight-highlightCaptionWords-readTimings

  // highlight-highlightCaptionWords-transcript
  // A transcript gives each word its time in the media, in seconds
  let transcript: [(word: String, time: Double)] = [
    ("The", 12), ("spotlight", 12.25), ("follows", 13), ("the", 13.5), ("speach", 13.75),
  ]
  let transcriptCaption = try engine.block.create(.caption)
  try engine.block.setTimeOffset(transcriptCaption, offset: 12)
  try engine.block.setDuration(transcriptCaption, duration: 3)
  let text = transcript.map(\.word).joined(separator: " ")
  try engine.block.setString(transcriptCaption, property: "caption/text", value: text)

  let offset = try engine.block.getTimeOffset(transcriptCaption)
  var timings: [TextTiming] = []
  var from = 0
  for entry in transcript {
    let to = from + entry.word.count
    timings.append(TextTiming(from: from, to: to, start: entry.time - offset))
    from = to + 1 // the space after the word
  }
  try engine.block.setTextTimings(transcriptCaption, timings: timings)
  try engine.block.appendChild(to: captionTrack, child: transcriptCaption)
  // highlight-highlightCaptionWords-transcript

  // highlight-highlightCaptionWords-karaokeTrack
  let captions = imported + [transcriptCaption]
  let firstCaption = captions[0]
  let yellow = Color.rgba(r: 1, g: 0.83, b: 0, a: 1)

  // Karaoke: the spoken word and the words before it turn yellow, on every caption of the track
  for caption in captions {
    try addCaptionWordHighlight(engine, to: caption, state: "Past", fillColor: yellow)
    try addCaptionWordHighlight(engine, to: caption, state: "Current", fillColor: yellow)
  }

  let karaokeSelectors = try engine.block.getTextAnimators(firstCaption).map { animator in
    try engine.block.getEnum(animator, property: "text_animator/selectorTiming")
  }
  print(karaokeSelectors) // ["Past", "Current"], on every caption of the track
  // highlight-highlightCaptionWords-karaokeTrack

  // highlight-highlightCaptionWords-removeHighlight
  // An empty list removes the text animators of every caption on the track
  try await engine.asset.defaultApplyAssetToBlock(
    assetResult: AssetResult(
      id: "no-highlight",
      payload: AssetPayload(
        stylePreset: #"{ "blockType": "//ly.img.ubq/caption", "mode": "merge", "textAnimators": [] }"#,
      ),
      context: AssetContext(sourceID: "my.caption.highlights"),
    ),
    block: firstCaption,
  )
  // highlight-highlightCaptionWords-removeHighlight

  // Every caption is on the track before the highlights below are added, because a caption that is appended
  // later copies the highlight of a caption that is already there.

  // highlight-highlightCaptionWords-color
  try addCaptionWordHighlight(engine, to: captions[0], state: "Current", fillColor: yellow)
  // highlight-highlightCaptionWords-color

  // highlight-highlightCaptionWords-karaoke
  try addCaptionWordHighlight(engine, to: captions[1], state: "Past", fillColor: yellow)
  try addCaptionWordHighlight(engine, to: captions[1], state: "Current", fillColor: yellow)
  // highlight-highlightCaptionWords-karaoke

  // highlight-highlightCaptionWords-pop
  try addCaptionWordHighlight(engine, to: captions[2], state: "Current", fillColor: yellow, scale: 1.25)

  // Each word pops in when it is spoken
  let pop = try engine.block.createAnimation(.pop)
  try engine.block.setInAnimation(captions[2], animation: pop)
  try engine.block.setDuration(pop, duration: 0.2)
  try engine.block.setEnum(pop, property: "textAnimationWritingStyle", value: "Word")
  try engine.block.setFloat(pop, property: "textAnimationOverlap", value: 0.35)
  // True by default: each word starts at its word time. False spreads the words evenly over the duration.
  try engine.block.setBool(pop, property: "textAnimationFollowTextTimings", value: true)
  // highlight-highlightCaptionWords-pop
  let popWritingStyle = try engine.block.getEnum(pop, property: "textAnimationWritingStyle")
  let popFollowsTextTimings = try engine.block.getBool(pop, property: "textAnimationFollowTextTimings")

  // highlight-highlightCaptionWords-reveal
  try addCaptionWordHighlight(engine, to: captions[3], state: "Future", opacity: 0)
  // highlight-highlightCaptionWords-reveal

  // highlight-highlightCaptionWords-spotlight
  try addCaptionWordHighlight(engine, to: transcriptCaption, state: "Past", opacity: 0.35)
  try addCaptionWordHighlight(engine, to: transcriptCaption, state: "Future", opacity: 0.35)
  // highlight-highlightCaptionWords-spotlight

  // highlight-highlightCaptionWords-box
  // A yellow box behind the spoken word, with dark text on it
  let dark = Color.rgba(r: 0.1, g: 0.1, b: 0.1, a: 1)
  try addCaptionWordHighlight(engine, to: transcriptCaption, state: "Current", fillColor: dark, boxColor: yellow)
  // highlight-highlightCaptionWords-box

  // highlight-highlightCaptionWords-correctWord
  // A word replaced by one other word keeps its time
  try engine.block.setString(transcriptCaption, property: "caption/text", value: "The spotlight follows the speech")
  let correctedWord = try engine.block.getTextTimings(transcriptCaption).last
  if let correctedWord {
    print(correctedWord.from, correctedWord.to, correctedWord.start) // 26 32 1.75
  }
  // highlight-highlightCaptionWords-correctWord

  // highlight-highlightCaptionWords-retimeRewrite
  // A corrected transcript rewrites the whole text of the second caption
  let correctedWords: [(word: String, start: Double)] = [
    ("Spoken", 0), ("words", 0.6), ("light", 1.3), ("up", 1.7), ("the", 2.1), ("screen", 2.4),
  ]
  let rewritten = captions[1]
  let rewrittenText = correctedWords.map(\.word).joined(separator: " ")
  try engine.block.setString(rewritten, property: "caption/text", value: rewrittenText)

  // The engine does not time new words, so set the times of all words again
  var correctedStart = 0
  let correctedTimings = correctedWords.map { word, start in
    defer { correctedStart += word.count + 1 }
    return TextTiming(from: correctedStart, to: correctedStart + word.count, start: start)
  }
  try engine.block.setTextTimings(rewritten, timings: correctedTimings)
  print(try engine.block.getTextTimings(rewritten).count) // 6
  // highlight-highlightCaptionWords-retimeRewrite

  // highlight-highlightCaptionWords-trimStart
  // Trim half a second from the start of the fourth caption. The words keep their times on the timeline.
  let trimmed = captions[3]
  try engine.block.setCaptionStart(trimmed, timeOffset: engine.block.getTimeOffset(trimmed) + 0.5)
  // highlight-highlightCaptionWords-trimStart

  // highlight-highlightCaptionWords-errors
  var overlapErrorCode: EngineErrorCode?
  do {
    // "The spotlight" and "spotlight follows" share "spotlight"
    try engine.block.setTextTimings(transcriptCaption, timings: [
      TextTiming(from: 0, to: 13, start: 0),
      TextTiming(from: 4, to: 21, start: 0.25),
    ])
  } catch let error as EngineError {
    overlapErrorCode = error.catalogCode
    print(overlapErrorCode == .blockTextTimingsOverlap) // true
  }
  // A rejected call keeps the word times
  let timingCountAfterError = try engine.block.getTextTimings(transcriptCaption).count
  print(timingCountAfterError) // 5
  // highlight-highlightCaptionWords-errors

  // highlight-highlightCaptionWords-stylePreset
  let karaokePreset = """
  {
    "blockType": "//ly.img.ubq/caption",
    "mode": "merge",
    "textAnimators": [
      {
        "properties": {
          "text_animator/selectorTiming": "Past",
          "text_animator/fillColorEnabled": true,
          "text_animator/fillColor": { "r": 1, "g": 0.83, "b": 0, "a": 1 },
          "text_animator/selectorStart": 2,
          "text_animator/selectorEnd": 2
        }
      },
      {
        "properties": {
          "text_animator/selectorTiming": "Current",
          "text_animator/fillColorEnabled": true,
          "text_animator/fillColor": { "r": 1, "g": 0.83, "b": 0, "a": 1 },
          "text_animator/selectorStart": 2,
          "text_animator/selectorEnd": 2
        }
      }
    ]
  }
  """
  // highlight-highlightCaptionWords-stylePreset

  // highlight-highlightCaptionWords-applyPreset
  try await engine.asset.defaultApplyAssetToBlock(
    assetResult: AssetResult(
      id: "karaoke-highlight",
      payload: AssetPayload(stylePreset: karaokePreset),
      context: AssetContext(sourceID: "my.caption.highlights"),
    ),
    block: firstCaption,
  )

  let presetSelectors = try captions.map { caption in
    try engine.block.getTextAnimators(caption).map { animator in
      try engine.block.getEnum(animator, property: "text_animator/selectorTiming")
    }
  }
  print(presetSelectors) // ["Past", "Current"] for each of the five captions
  // highlight-highlightCaptionWords-applyPreset

  // highlight-highlightCaptionWords-splitCaption
  // "The spoken word grows": the second part starts with "spoken"
  let secondPart = try engine.block.splitCaption(captions[2], textIndex: 4)
  print(try engine.block.getString(secondPart, property: "caption/text")) // spoken word grows
  // highlight-highlightCaptionWords-splitCaption

  // highlight-highlightCaptionWords-mergeCaption
  let merge = try engine.block.mergeCaptionWithPrevious(secondPart)
  print(merge.caption == captions[2], merge.textIndex) // true 4
  // highlight-highlightCaptionWords-mergeCaption

  // highlight-highlightCaptionWords-splitAtTime
  // "word" starts 1 second after the caption, so the text is cut before it
  let lastPart = try engine.block.splitCaptionAtTime(captions[2], atTime: 1)
  print(try engine.block.getString(lastPart, property: "caption/text")) // word grows
  _ = try engine.block.mergeCaptionWithPrevious(lastPart)
  // highlight-highlightCaptionWords-splitAtTime

  // highlight-highlightCaptionWords-styleWords
  // Make "lights" in the first caption bigger, orange and bold
  let firstText = try engine.block.getString(firstCaption, property: "caption/text")
  let keyword = firstText.range(of: "lights")!
  try engine.block.setTextFontSize(firstCaption, fontSize: 28, in: keyword)
  try engine.block.setTextColor(firstCaption, color: .rgba(r: 1, g: 0.45, b: 0, a: 1), in: keyword)
  let robotoBold = Typeface(name: "Roboto", fonts: [
    Font(
      uri: URL(string: "https://cdn.img.ly/assets/v2/ly.img.typeface/fonts/Roboto/Roboto-Bold.ttf")!,
      subFamily: "Bold",
      weight: .bold,
      style: .normal,
    ),
  ])
  try engine.block.setTypeface(firstCaption, typeface: robotoBold, in: keyword)

  // An outline is a stroke, and it applies to every caption of the track
  try engine.block.setStrokeEnabled(firstCaption, enabled: true)
  try engine.block.setStrokeWidth(firstCaption, width: 2)
  try engine.block.setStrokeColor(firstCaption, color: .rgba(r: 0, g: 0, b: 0, a: 1))
  // highlight-highlightCaptionWords-styleWords

  // Show the first caption while "lights" is spoken
  try engine.block.setPlaybackTime(page, time: 1.2)

  return HighlightCaptionWordsGuideResult(
    importedTimings: importedTimings,
    karaokeSelectors: karaokeSelectors,
    mergedTextIndex: merge.textIndex,
    correctedWord: correctedWord,
    overlapErrorCode: overlapErrorCode,
    timingCountAfterError: timingCountAfterError,
    presetSelectors: presetSelectors,
    popWritingStyle: popWritingStyle,
    popFollowsTextTimings: popFollowsTextTimings,
  )
}

// highlight-highlightCaptionWords-createHighlight
/// Adds a text animator that styles the words of `caption` in one timing state: `Past`, `Current` or `Future`.
@MainActor
private func addCaptionWordHighlight(
  _ engine: Engine,
  to caption: DesignBlockID,
  state: String,
  fillColor: Color? = nil,
  scale: Float? = nil,
  opacity: Float? = nil,
  boxColor: Color? = nil,
) throws {
  let animator = try engine.block.createTextAnimator()
  try engine.block.setEnum(animator, property: "text_animator/selectorTiming", value: state)
  // Engines before 1.87 read only the range, and a range after the text keeps them from highlighting all of it
  try engine.block.setFloat(animator, property: "text_animator/selectorStart", value: 2)
  try engine.block.setFloat(animator, property: "text_animator/selectorEnd", value: 2)
  if let fillColor {
    try engine.block.setBool(animator, property: "text_animator/fillColorEnabled", value: true)
    try engine.block.setColor(animator, property: "text_animator/fillColor", color: fillColor)
  }
  if let scale {
    try engine.block.setFloat(animator, property: "text_animator/scaleX", value: scale)
    try engine.block.setFloat(animator, property: "text_animator/scaleY", value: scale)
  }
  if let opacity {
    try engine.block.setBool(animator, property: "text_animator/opacityEnabled", value: true)
    try engine.block.setFloat(animator, property: "text_animator/opacity", value: opacity)
  }
  if let boxColor {
    try engine.block.setBool(animator, property: "text_animator/backgroundColorEnabled", value: true)
    try engine.block.setColor(animator, property: "text_animator/backgroundColor", color: boxColor)
  }
  try engine.block.appendTextAnimator(caption, animatorID: animator)
}

// highlight-highlightCaptionWords-createHighlight
